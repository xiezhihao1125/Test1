---@class ExampleModel : BaseModelData
ExampleModel = BaseClass:DefineClass("ExampleModel", BaseModelData)

function ExampleModel:__init(data)
    BaseModelData.__init(self, nil, nil)
    self._data = data or { count = 0 }
end

function ExampleModel:GetCount()
    return self._data.count or 0
end



function ExampleModel:AddCount()
    self._data.count = (self._data.count or 0) + 1
    
    local dataStoreSystem = GetSys("DataStoreSystem")
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    if dataStoreSystem and localPlayer then
        dataStoreSystem:SaveDataAsync(
            "sim_game",
            "example_" .. localPlayer.playerOpenID,
            "data",
            self._data
        )
    end
end
