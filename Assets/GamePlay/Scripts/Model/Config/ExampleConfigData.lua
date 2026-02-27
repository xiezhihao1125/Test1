ExampleConfigData = BaseClass:DefineClass("ExampleConfigData", BaseModelData)

function ExampleConfigData:__init(config, key)
    BaseModelData.__init(self, config, key or "id")
    self._modelName = "ExampleConfigData"
    if self._data then
        self:ProcessConfigData()
    end
end

function ExampleConfigData:ProcessConfigData()
    -- 把数组转成以 id 为 key 的字典，做类型转换等
    local dict = {}
    for _, item in ipairs(self._data) do
        local id = tonumber(item.id)
        if id then
            dict[id] = {
                id = id,
                name = item.name,
                value = tonumber(item.value),
            }
        end
    end
    self._data = dict
end


_G["ExampleConfigData"] = ExampleConfigData
