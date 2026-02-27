--[[
游戏配置数据：GameModelData
用途：管理游戏常量配置数据，继承自 BaseModelData

特性：
- 继承自 BaseModelData，复用配置数据管理功能
- 不挂载到场景，由 ConfigSystem 统一管理
- 提供游戏配置数据的查询等功能
]]

-- 使用 BaseClass 定义类，继承自 BaseModelData
GameModelData = BaseClass:DefineClass("GameModelData", BaseModelData)

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选）
function GameModelData:__init(config, key)
    -- 调用父类构造函数
    BaseModelData.__init(self, config, key)
    
    -- 设置模型名称
    self._modelName = "GameModelData"
    
    -- 事件名称
    self.event_name = {
        ToConfig = "ToConfig"
    }
    
    -- 如果有配置数据，处理它
    if config then
        self:ProcessGameData()
    end
end

--- 处理游戏数据：类型转换
function GameModelData:ProcessGameData()
    -- GameModel 的数据是单个配置对象（不是数组）
    -- 从 _data 中获取第一个元素（如果是数组）或直接使用 _data（如果是对象）
    local configData = nil
    if type(self._data) == "table" then
        if #self._data > 0 then
            -- 数组格式，取第一个元素
            configData = self._data[1]
        else
            -- 字典格式，直接使用
            configData = self._data
        end
    end
    
    if not configData or type(configData) ~= "table" then
        print(string.format("[%s] ProcessGameData: 配置数据格式错误", self:GetModelName()))
        self._data = {}
        return
    end
    
    -- 类型转换
    configData.minCoinQuantity = tonumber(configData.minCoinQuantity)
    configData.maxCoinQuantity = tonumber(configData.maxCoinQuantity)
    configData.gapDistance = tonumber(configData.gapDistance)
    configData.shareCoin = tonumber(configData.shareCoin)
    configData.cPoolOdds = tonumber(configData.cPoolOdds)
    configData.ucPoolOdds = tonumber(configData.ucPoolOdds)
    configData.rPoolOdds = tonumber(configData.rPoolOdds)
    configData.srPoolOdds = tonumber(configData.srPoolOdds)
    configData.ssrPoolOdds = tonumber(configData.ssrPoolOdds)
    configData.userEventCondition = tonumber(configData.userEventCondition)
    configData.giveUpSpeed = tonumber(configData.giveUpSpeed)
    configData.defaultSpeed = tonumber(configData.defaultSpeed)
    
    -- 将处理后的数据存储到 _data（作为单个对象）
    self._data = configData
    
    print(string.format("[%s] ProcessGameData: 处理了游戏配置数据", self:GetModelName()))
    
    -- 触发配置加载完成事件（兼容旧的事件名）
    self:EmitEvent(self.event_name.ToConfig, self._data)
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem then
        eventSystem:Emit("GameModel_ToConfig", self._data)
    end
end

--- 读取数值配置
--- @param key string
--- @param default number
--- @return number
function GameModelData:GetNumber(key, default)
    local rawValue = self:Get(key)
    if rawValue == nil then
        return default
    end
    local numberValue = tonumber(rawValue)
    if numberValue == nil then
        return default
    end
    return numberValue
end

_G["GameModelData"]=GameModelData