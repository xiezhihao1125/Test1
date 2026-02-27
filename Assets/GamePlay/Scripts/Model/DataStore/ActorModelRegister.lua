--[[
玩家数据模型注册器：ActorModelRegister
用途：管理 ActorModel 实例的生命周期，负责将模型注册到 IOC 容器，并提供注销和资源清理机制
]]

local actorModel = nil

local function TryLoad()
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    if not localPlayer then
        return
    end

    local dataStoreSystem = GetSys("DataStoreSystem")
    if not dataStoreSystem then
        return
    end

    dataStoreSystem:LoadData("sim_game", "player_" .. localPlayer.playerOpenID, "player_data", function(value, loadSuccess)
        if not loadSuccess then
            -- 加载失败，重新加载
            TryLoad()
            return
        end

        -- 加载成功（包括新号的情况 value 可能为 nil）
        if actorModel ~= nil then
            return
        end

        actorModel = ActorModel.New(value)
        IOCContainer:RegisterModel("ActorModel", actorModel)

        -- ActorModel 加载完成后，打开主界面常驻 UI（Panel_Main）
        local uiSystem = GetSys("UISystem")
        if uiSystem ~= nil then
            uiSystem:OpenUI("Panel_Main", 1)
        end

        -- ActorModel 依赖倍率的装备数据已就绪，通知 GameLogicSystem 刷新倍率
        local gameLogicSystem = GetSys("GameLogicSystem")
        if gameLogicSystem then
            gameLogicSystem:RefreshMultipliers()
        end

        -- ActorModel 加载完成后，通知 TutorialSystem 刷新特效
        local eventSystem = GetSys("EvtMsgSystem")
        if eventSystem then
            eventSystem:Emit("ActorModel_Loaded")
        end
    end)
end

-- 在本地 Actor 操作变化时创建并初始化 ActorModel
function OnActorOperationChanged(actor)
    if actor == nil or not actor.isLocal then
        return
    end
    if actorModel ~= nil then
        return
    end

    TryLoad()
end

function OnDestroy()
    if actorModel ~= nil then
        IOCContainer:RemoveModel("ActorModel")
        actorModel:Delete()
        actorModel = nil
    end
end


