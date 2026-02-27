--[[
社交数据模型注册器：SocialModelRegister
用途：管理 SocialModel 实例的生命周期，负责将模型注册到 IOC 容器，并提供注销和资源清理机制
]]

local socialModel = nil

local function TryLoad()
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    if not localPlayer then
        return
    end

    local dataStoreSystem = GetSys("DataStoreSystem")
    if not dataStoreSystem then
        return
    end

    dataStoreSystem:LoadData("sim", "social_" .. localPlayer.playerOpenID, "social_data", function(value, loadSuccess)
        if not loadSuccess then
            -- 加载失败，重新加载
            TryLoad()
            return
        end

        -- 加载成功（包括新号的情况 value 可能为 nil）
        if socialModel ~= nil then
            return
        end

        socialModel = SocialModel.New(value)
        IOCContainer:RegisterModel("SocialModel", socialModel)
        
        -- SocialModel 加载完成后，发送事件通知刷新分享按钮状态
        local eventSystem = GetSys("EvtMsgSystem")
        if eventSystem and socialModel then
            eventSystem:Emit("SocialModel_ShareDataChange", socialModel:GetShareData())
        end
    end)
end

-- 在本地 Actor 操作变化时创建并初始化 SocialModel
function OnActorOperationChanged(actor)
    if actor == nil or not actor.isLocal then
        return
    end
    if socialModel ~= nil then
        return
    end

    TryLoad()
end

function OnDestroy()
    if socialModel ~= nil then
        IOCContainer:RemoveModel("SocialModel")
        socialModel:Delete()
        socialModel = nil
    end
end
