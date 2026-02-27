--[[
主界面面板：MainPanel（挂在 Panel_Main 上）
职责：
- 展示主界面上的倍率与速度/金币收益展示
- 管理主界面按钮交互（分享、引导、关卡选择）
- 通过事件响应游戏内逻辑（GameLogicSystem / 其他系统）
]]

---@var Btn_Share:UnityEngine.UI.Button
---@var shareBtnSprites:UnityEngine.Sprite[]   -- 分享按钮使用的 Sprite 数组（从原 SocialSystemRegister 挪到这里）
---@var Btn_Guide:UnityEngine.UI.Button
---@var Btn_Level:UnityEngine.UI.Button
---@var LevelGuideFx:UnityEngine.GameObject   -- Btn_Level 下的引导特效节点（在 Inspector 中拖拽）
---@var levelBtnEffect:UnityEngine.GameObject -- 关卡按钮特效（奖杯数量>=10且第二关未解锁时显示）
---@var coinMultiplierText:UnityEngine.UI.Text -- 当前金币倍率 UI
---@var speedMultiplierText:UnityEngine.UI.Text -- 当前速度倍率 UI
---@var speedAndCoinViewGo:UnityEngine.GameObject -- 速度+金币展示区域根节点
---@var CheckInCongratulation:UnityEngine.GameObject    -- 一亿里上榜祝贺 UI
---@var empBtns:UnityEngine.GameObject    -- 主界面常驻按钮
---@end

local EventSystem = nil

-- ==================== 工具函数 ====================

--- 格式化倍率显示（1000用k，10000用w，保留一位小数）
--- @param value number 要格式化的数值
--- @return string 格式化后的字符串
local function FormatMultiplierText(value)
    if not value or value <= 0 then
        return "x0.0"
    end
    
    if value >= 10000 then
        -- 10000及以上用w（万）
        local wValue = value / 10000
        return string.format("x%.1fw", wValue)
    elseif value >= 1000 then
        -- 1000及以上用k（千）
        local kValue = value / 1000
        return string.format("x%.1fk", kValue)
    else
        -- 1000及以下保留一位小数
        return string.format("x%.1f", value)
    end
end


local function OnGuideClicked()
    local uiSystem = GetSys("UISystem")
    if uiSystem then
        uiSystem:OpenUI("Panel_Guide", 100)
    end
end

local function SetLevelGuideEffectVisible(visible)
    if LevelGuideFx then
        LevelGuideFx:SetActive(visible and true or false)
    end
end

local function OnLevelClicked()
    local uiSystem = GetSys("UISystem")
    if uiSystem then
        uiSystem:OpenUI("Panel_LevelChoice", 100)
    end
    SetLevelGuideEffectVisible(false)
    if EventSystem then
        EventSystem:Emit("MainPanel_LevelGuideEffectVisible", false)
    end
end

local function OnShareClicked()
    local socialSystem = GetSys("SocialSystem")
    if socialSystem then
        socialSystem:OnShareButtonClick()
    end
end

--- 获取今天日期字符串
local function GetTodayString()
        local now = CS.System.DateTime.Now
        return string.format("%04d-%02d-%02d", now.Year, now.Month, now.Day)
end

--- 刷新分享按钮图标
local function RefreshShareButtonVisual()
    if not Btn_Share or not shareBtnSprites then return end
    
    local image = Btn_Share:GetComponent(typeof(CS.UnityEngine.UI.Image))
    if not image then return end
    
    local hasSharedToday = false
    local socialModel = GetMol("SocialModel")
    if socialModel then
        local data = socialModel:GetShareData()
        if data then
            local lastDate = data.lastShareDate or ""
            local todayStr = GetTodayString()
            if lastDate ~= nil and lastDate ~= "" and lastDate == todayStr then
                hasSharedToday = true
            end
        end
    end
    
    local spriteIndex = hasSharedToday and 1 or 0
    local sprite = nil
    if shareBtnSprites.Length then
        if spriteIndex >= 0 and spriteIndex < shareBtnSprites.Length then
            sprite = shareBtnSprites[spriteIndex]
        end
    else
        sprite = shareBtnSprites[spriteIndex + 1]
    end
    
    if sprite then
        image.sprite = sprite
        if image.SetNativeSize then
            image:SetNativeSize()
        end
    end
end

--- 更新关卡按钮特效的显示状态（奖杯数量>=10且第二关未解锁时显示）
local function UpdateLevelButtonEffectVisibility()
    if not levelBtnEffect then return end
    
    local configSystem = GetSys("ConfigSystem")
    if not configSystem then return end
    local levelModelData = configSystem:GetConfigData("LevelModelData")
    if not levelModelData then return end
    
    local secondLevelPk = levelModelData:GetNthLevelPk(2)
    if not secondLevelPk then
        levelBtnEffect:SetActive(false)
        return
    end
    
    local actorModel = GetMol("ActorModel")
    local isUnlocked = false
    if actorModel then
        local info = actorModel:GetLevelUnLockInfo()
        if info then
            local state = info[secondLevelPk] or info[tostring(secondLevelPk)]
            isUnlocked = (state == true or state == 1 or state == "1" or state == "true")
        end
    end
    
    local bagModel = GetMol("BagModel")
    local trophyCount = 0
    if bagModel then
        local trophyData = bagModel:GetGoods("trophy")
        if trophyData and trophyData.number then
            trophyCount = tonumber(trophyData.number) or 0
        end
    end
    
    levelBtnEffect:SetActive((trophyCount >= 10) and not isUnlocked)
end

--- 处理倍率展示更新
local function OnUpdateMultiplierTexts(coinMultiplier, speedMultiplier)
    if coinMultiplierText then
        coinMultiplierText.text = FormatMultiplierText(coinMultiplier or 1)
    end
    if speedMultiplierText then
        speedMultiplierText.text = FormatMultiplierText(speedMultiplier or 1)
    end
end

local function OnSetSpeedAndCoinViewVisible(visible)
    if speedAndCoinViewGo then
        speedAndCoinViewGo:SetActive(visible)
    end
end

local function OnCheckInCongratulationVisible(visible)
    if CheckInCongratulation then
        CheckInCongratulation:SetActive(visible)
    end
end

local function OnMainPanelButtonsVisible(visible)
    if empBtns then
        empBtns:SetActive(visible)
    end
end

-- ==================== 生命周期 ====================

function Awake()
    EventSystem = GetSys("EvtMsgSystem")

    -- 按钮事件绑定
    if Btn_Guide then
        Btn_Guide.onClick:AddListener(OnGuideClicked)
    end
    if Btn_Level then
        Btn_Level.onClick:AddListener(OnLevelClicked)
    end
    if Btn_Share then
        Btn_Share.onClick:AddListener(OnShareClicked)
    end

    -- 订阅来自 GameLogicSystem / 其他系统的事件
    if EventSystem then
        -- 来自 GameLogicSystem 的倍率与速度面板事件
        EventSystem:On("GameLogicSystem_UpdateMultiplierTexts", function(_, coinMul, speedMul)
            OnUpdateMultiplierTexts(coinMul, speedMul)
        end)

        EventSystem:On("GameLogicSystem_SetSpeedAndCoinViewVisible", function(_, visible)
            OnSetSpeedAndCoinViewVisible(visible)
        end)

        -- 其他模块可通过事件控制引导特效与一亿提示
        EventSystem:On("MainPanel_LevelGuideEffectVisible", function(_, visible)
            SetLevelGuideEffectVisible(visible)
        end)

        EventSystem:On("MainPanel_CheckInCongratulationVisible", function(_, visible)
            OnCheckInCongratulationVisible(visible)
        end)

        -- 监听游戏状态变化，控制主界面常驻按钮显隐
        EventSystem:On("MainPanel_ButtonsVisible", function(_, visible)
            OnMainPanelButtonsVisible(visible)
        end)
        
        -- 监听 SocialModel 数据变化，确保分享按钮状态及时刷新
        EventSystem:On("SocialModel_ShareDataChange", function()
            RefreshShareButtonVisual()
        end)

        -- 监听关卡解锁和奖杯变化，更新关卡按钮特效
        EventSystem:On("ActorModel_LevelChange", function()
            UpdateLevelButtonEffectVisibility()
        end)
        EventSystem:On("BagModel_BagChange", function()
            UpdateLevelButtonEffectVisibility()
        end)
        
        -- 监听过1亿事件，显示祝贺UI
        EventSystem:On("RankingModel_OverOneHundredMillion", function()
            OnCheckInCongratulationVisible(true)
            -- 4秒后自动隐藏
            setTimeout(function()
                OnCheckInCongratulationVisible(false)
            end, 4000)
        end)
    end

    -- 主界面初始化时，主动从 GameLogicSystem 拉取一次当前倍率，避免依赖事件时序
    local gameLogicSystem = GetSys("GameLogicSystem")
    if gameLogicSystem then
        local coinMul, speedMul = gameLogicSystem:GetCurrentMultipliers()
        if coinMul or speedMul then
            OnUpdateMultiplierTexts(coinMul or 1, speedMul or 1)
        end
    end

    -- 初始化时默认显示主界面常驻按钮（大厅状态）
    OnMainPanelButtonsVisible(true)

    -- 初始化时更新关卡按钮特效状态
    UpdateLevelButtonEffectVisibility()
    
    -- 初始化时刷新分享按钮状态
    RefreshShareButtonVisual()
end

function OnDestroy()
    -- UI 销毁时关闭所有特效与面板
    SetLevelGuideEffectVisible(false)
    OnSetSpeedAndCoinViewVisible(false)
    OnCheckInCongratulationVisible(false)
end

