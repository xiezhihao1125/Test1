local exampleModel = nil

local function TryLoad()
    print("ExampleModelRegister: TryLoad called")
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    local dataStoreSystem = GetSys("DataStoreSystem")
    if not localPlayer or not dataStoreSystem then return end
    dataStoreSystem:LoadData(
        "sim_game",
        "example_" .. localPlayer.playerOpenID,
        "data",
        function(value, loadSuccess)
            if not loadSuccess then
                TryLoad()
                return
            end
            if exampleModel ~= nil then return end
            
            exampleModel = ExampleModel.New(value)
            IOCContainer:RegisterModel("ExampleModel", exampleModel)
        end
    )
end

function OnActorOperationChanged(actor)
    if actor and actor.isLocal and exampleModel == nil then
        TryLoad()
    end
end

function OnDestroy()
    if exampleModel ~= nil then
        IOCContainer:RemoveModel("ExampleModel")
        exampleModel:Delete()
        exampleModel = nil
    end
end
