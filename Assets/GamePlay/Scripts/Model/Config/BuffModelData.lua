--[[
Buff 配置数据：BuffModelData
用途：管理 Buff 配置数据，继承自 BaseModelData

特性：
- 继承自 BaseModelData，复用配置数据管理功能
- 不挂载到场景，由 ConfigSystem 统一管理
- 提供 Buff 配置数据的查询等功能
]]

-- 使用 BaseClass 定义类，继承自 BaseModelData
BuffModelData = BaseClass:DefineClass("BuffModelData", BaseModelData)

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选，默认为 "pk"）
function BuffModelData:__init(config, key)
    -- 调用父类构造函数
    BaseModelData.__init(self, config, key or "pk")
    
    -- 设置模型名称
    self._modelName = "BuffModelData"
    
    -- 事件名称
    self.event_name = {
        ToConfig = "ToConfig"
    }
    
    -- 如果有配置数据，处理它
    if config then
        self:ProcessBuffData()
    end
end

--- 处理 Buff 数据：类型转换
function BuffModelData:ProcessBuffData()
    -- 类型转换
    for key, value in pairs(self._data) do
        if type(value) == "table" then
            value.category = tonumber(value.category)
            value.value = tonumber(value.value)
        end
    end
    
    print(string.format("[%s] ProcessBuffData: 处理了 %d 条 Buff 配置数据", self:GetModelName(), self:Count()))
    
    -- 触发配置加载完成事件（兼容旧的事件名）
    self:EmitEvent(self.event_name.ToConfig, self._data)
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem then
        eventSystem:Emit("BuffModel_ToConfig", self._data)
    end
end

_G["BuffModelData"]=BuffModelData