--[[
排行榜数据模型注册器：RankingModelRegister
用途：管理 RankingModel 实例的生命周期，负责将模型注册到 IOC 容器，并提供注销和资源清理机制
]]

local rankingModel = nil

local function TryLoad()
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    if not localPlayer then
        return
    end

    local dataStoreSystem = GetSys("DataStoreSystem")
    if not dataStoreSystem then
        return
    end

    dataStoreSystem:LoadData("sim_game", "ranking_" .. localPlayer.playerOpenID, "ranking_data", function(value, loadSuccess)
        if not loadSuccess then
            -- 加载失败，重新加载
            TryLoad()
            return
        end

        -- 加载成功（包括新号的情况 value 可能为 nil）
        if rankingModel ~= nil then
            return
        end

        rankingModel = RankingModel.New(value)
        IOCContainer:RegisterModel("RankingModel", rankingModel)
    end)
end

-- 在本地 Actor 操作变化时创建并初始化 RankingModel
function OnActorOperationChanged(actor)
    if actor == nil or not actor.isLocal then
        return
    end
    if rankingModel ~= nil then
        return
    end

    TryLoad()
end

function OnDestroy()
    if rankingModel ~= nil then
        IOCContainer:RemoveModel("RankingModel")
        rankingModel:Delete()
        rankingModel = nil
    end
end


