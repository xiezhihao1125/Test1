--[[
关卡配置数据：LevelModelData
用途：管理关卡配置数据，继承自 BaseModelData

特性：
- 继承自 BaseModelData，复用配置数据管理功能
- 不挂载到场景，由 ConfigSystem 统一管理
- 提供关卡数据的查询、排序等功能
]]

-- 使用 BaseClass 定义类，继承自 BaseModelData
LevelModelData = BaseClass:DefineClass("LevelModelData", BaseModelData)

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选，默认为 "levelPk"）
function LevelModelData:__init(config, key)
    -- 调用父类构造函数
    BaseModelData.__init(self, config, key or "levelPk")
    
    -- 设置模型名称
    self._modelName = "LevelModelData"
    
    -- 事件名称
    self.event_name = {
        ToConfig = "ToConfig"
    }
    
    -- 如果有配置数据，处理它
    if config then
        self:ProcessLevelData()
    end
end

--- 处理关卡数据：类型转换和排序
function LevelModelData:ProcessLevelData()
    -- 转换为数组格式
    local dataArray = {}
    if #self._data > 0 then
        -- 数组格式，直接使用
        dataArray = self._data
    else
        -- 字典格式，转换为数组
        for _, value in pairs(self._data) do
            table.insert(dataArray, value)
        end
    end
    
    -- 类型转换
    for _, value in ipairs(dataArray) do
        if type(value) == "table" then
            value.levelOrder = tonumber(value.levelOrder) or 0
            value.difficulty = tonumber(value.difficulty)
            -- 起点坐标（X、Y、Z）
            value.startSpawnPositionX = tonumber(value.startSpawnPositionX) or 0
            value.startSpawnPositionY = tonumber(value.startSpawnPositionY) or 0
            value.startSpawnPositionZ = tonumber(value.startSpawnPositionZ) or 0
            -- 终点坐标（X、Y、Z）
            value.clearSpawnPositionX = tonumber(value.clearSpawnPositionX) or 0
            value.clearSpawnPositionY = tonumber(value.clearSpawnPositionY) or 0
            value.clearSpawnPositionZ = tonumber(value.clearSpawnPositionZ) or 0
            value.unlockCondition = tonumber(value.unlockCondition)
            value.speedDecay = tonumber(value.speedDecay)
            value.coinQuantity = tonumber(value.coinQuantity)
            value.rewardQuantity1 = tonumber(value.rewardQuantity1)
            value.rewardQuantity2 = tonumber(value.rewardQuantity2)
        end
    end
    
    -- 按 levelOrder 排序
    table.sort(dataArray, function(a, b)
        local orderA = tonumber(a.levelOrder) or 0
        local orderB = tonumber(b.levelOrder) or 0
        return orderA < orderB
    end)
    
    self._sortData = dataArray
    
    -- 重新构建字典格式（以 levelPk 为键）
    self._data = {}
    for _, value in ipairs(self._sortData) do
        if value.levelPk then
            self._data[value.levelPk] = value
        end
    end
    
    print(string.format("[%s] ProcessLevelData: 处理了 %d 条关卡配置数据", self:GetModelName(), #self._sortData))
    
    -- 触发配置加载完成事件（兼容旧的事件名）
    self:EmitEvent(self.event_name.ToConfig, self._data)
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem then
        eventSystem:Emit("ActorModel_LevelChange", self._data)
    end
end

--- 获取排序后的关卡数据（数组格式）
--- @return table 关卡数据数组
function LevelModelData:GetSortLevelsData()
    return self:GetSortData()
end

--- 获取第N个关卡的PK
--- @param index number 关卡索引（从1开始）
--- @return string|nil 关卡PK
function LevelModelData:GetNthLevelPk(index)
    local data = self:GetSortLevelsData()
    if data and data[index] and data[index].levelPk then
        return data[index].levelPk
    end
    return nil
end

--- 根据关卡PK获取关卡数据
--- @param levelPk string 关卡PK
--- @return table|nil 关卡数据
function LevelModelData:GetLevelDataByPk(levelPk)
    if not levelPk then return nil end
    -- 优先从自身数据字典中获取
    local data = self:Get(levelPk)
    if data then return 
        data 
    end

    -- 再从原始数据表中查找
    local dict = self:GetData()
    if dict and dict[levelPk] then 
        return dict[levelPk] 
    end

    -- 最后从排序数组中查找
    local list = self:GetSortLevelsData()
    if list then
        for _, value in ipairs(list) do
            if value.levelPk == levelPk then return value end
        end
    end
    return nil
end

_G["LevelModelData"]=LevelModelData