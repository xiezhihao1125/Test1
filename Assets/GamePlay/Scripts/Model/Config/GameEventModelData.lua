--[[
游戏事件配置数据：GameEventModelData
用途：管理游戏事件配置数据，继承自 BaseModelData

特性：
- 继承自 BaseModelData，复用配置数据管理功能
- 不挂载到场景，由 ConfigSystem 统一管理
- 提供游戏事件配置数据的查询等功能
]]

-- 使用 BaseClass 定义类，继承自 BaseModelData
GameEventModelData = BaseClass:DefineClass("GameEventModelData", BaseModelData)

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选，默认为 "pk"）
function GameEventModelData:__init(config, key)
    -- 调用父类构造函数
    BaseModelData.__init(self, config, key or "pk")
    
    -- 设置模型名称
    self._modelName = "GameEventModelData"
    
    -- 事件名称
    self.event_name = {
        ToConfig = "ToConfig"
    }
    
    -- 如果有配置数据，处理它
    if config then
        self:ProcessGameEventData()
    end
end

--- 处理游戏事件数据：类型转换
function GameEventModelData:ProcessGameEventData()
    
    -- 处理 EventConfig（需要依赖 BuffModelData，延迟处理）
    local buffModelData = configSystem and configSystem:GetConfigData("BuffModelData") or nil
    if not buffModelData then
        print("GameEventModelData:ProcessGameEventData: 依赖的 BuffModelData 未加载完成")
        return
    end
    
    for key, value in pairs(self._data) do
        if type(value) == "table" then
            value.duration = tonumber(value.duration)
            value.odds = tonumber(value.odds)
            value.buffCategory = tonumber(value.buffCategory)
            value.buffValue = tonumber(value.buffValue)
            
            if value.buffValue == nil or value.buffValue == 0 or value.buffValue == "" then
                local buffData = buffModelData:Get(value.buffPK)
                if buffData then
                    value.buffValue = buffData.value
                end
            end
            if value.buffCategory == nil or value.buffCategory == "" or value.buffCategory == 0 then
                local buffData = buffModelData:Get(value.buffPK)
                if buffData then
                    value.buffCategory = buffData.category
                end
            end
        end
    end
    
    print(string.format("[%s] ProcessGameEventData: 处理了游戏事件配置数据", self:GetModelName()))
    
    -- 触发配置加载完成事件（兼容旧的事件名）
    self:EmitEvent(self.event_name.ToConfig, self._data)
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem then
        eventSystem:Emit("GameEventModel_ToConfig", self._data)
    end
end

_G["GameEventModelData"]=GameEventModelData