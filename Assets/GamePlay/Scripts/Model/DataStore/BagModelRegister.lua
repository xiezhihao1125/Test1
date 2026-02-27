--[[
背包数据模型注册器：BagModelRegister
用途：管理 BagModel 实例的生命周期，负责将模型注册到 IOC 容器，并提供注销和资源清理机制
]]

local bagModel = nil

local function TryLoad()
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    if not localPlayer then
        return
    end

    local dataStoreSystem = GetSys("DataStoreSystem")
    if not dataStoreSystem then
        return
    end

    dataStoreSystem:LoadData("sim_game", "bag_" .. localPlayer.playerOpenID, "bag_data", function(value, loadSuccess)
        if not loadSuccess then
            -- 加载失败，重新加载
            TryLoad()
            return
        end

        -- 加载成功（包括新号的情况 value 可能为 nil）
        if bagModel ~= nil then
            return
        end

        bagModel = BagModel.New(value)
        IOCContainer:RegisterModel("BagModel", bagModel)

        local uiSystem = GetSys("UISystem")
        if uiSystem ~= nil then
            uiSystem:OpenUI("Currency", 10)
            uiSystem:OpenUI("Trophy", 10)
        end
    end)
end

-- 在本地 Actor 操作变化时创建并初始化 BagModel
function OnActorOperationChanged(actor)
    if actor == nil or not actor.isLocal then
        return
    end
    if bagModel ~= nil then
        return
    end

    TryLoad()
end

function OnDestroy()
    if bagModel ~= nil then
        IOCContainer:RemoveModel("BagModel")
        bagModel:Delete()
        bagModel = nil
    end
end


