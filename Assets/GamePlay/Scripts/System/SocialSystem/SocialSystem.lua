--[[
社交系统：SocialSystem
用途：管理“每日分享”按钮的逻辑与 UI 刷新（使用 SocialModel 独立存储）

职责（已简化）：
1. 处理分享按钮点击逻辑（调用 Douyin 分享、发放金币）
2. 根据 SocialModel 中的分享数据刷新按钮图标（未分享 / 已分享）
]]

---@class SocialSystem: BaseSystem
SocialSystem = BaseClass:DefineClass("SocialSystem", BaseSystem)

-- ==================== 工具函数 ====================
local function GetTodayString()
    local now = CS.System.DateTime.Now
    return string.format("%04d-%02d-%02d", now.Year, now.Month, now.Day)
end

-- ==================== BaseSystem 接口 ====================
function SocialSystem:__init()
    self.isProcessingShare = false -- 是否正在处理分享（防止重复点击）
end

function SocialSystem:__delete()
    self:UnregisterShareDataListener()
end

-- ==================== 分享主逻辑（基于 SocialModel + SyncSave） ====================
function SocialSystem:OnShareButtonClick()
    if self.isProcessingShare then return end

    local socialModel = GetMol("SocialModel") or nil
    if not socialModel then return end
    local data = socialModel:GetShareData()
    local lastDate = data and data.lastShareDate or ""
    local todayStr = GetTodayString()

    -- 已经分享过今天，则只触发一次分享，不再给奖励
    if lastDate ~= nil and lastDate ~= "" and lastDate == tostring(todayStr) then
        DouyinSocialService:ShareWorld()
        return
    end

    -- 使用 SocialModel 记录分享时间并同步存储（内部调用 SyncSave）
    socialModel:SetShareData(todayStr)
    self.isProcessingShare = true

    -- 触发抖音分享
    DouyinSocialService:ShareWorld()
    -- 5 秒后刷新按钮为"已分享"、发放奖励（如有）并重置处理状态
    setTimeout(function() 
        self:ShareReward()
    end, 5000)
end

function SocialSystem:ShareReward()
    self.isProcessingShare = false

    -- 获取奖励配置
    local configSystem  = GetSys("ConfigSystem")
    if not configSystem then return end

    local gameModelData = configSystem:GetConfigData("GameModelData")
    if not gameModelData then return end

    local rewardCoin = gameModelData:GetNumber("shareCoin", 0) or 0
    if rewardCoin <= 0 then return end

    local bagModel = GetMol("BagModel")
    if not bagModel then return end

    bagModel:AddCurrency(rewardCoin, function(success)
        if success then
            EventTrackingManager:GetInstance():MoneyFlow("get", rewardCoin, "share_reward")
        end
        DouyinUtility.Toast(string.format("分享成功，获得 %d 金币", rewardCoin))
    end)
end