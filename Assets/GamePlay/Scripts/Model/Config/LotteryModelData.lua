--[[
抽奖配置数据：LotteryModelData
用途：管理抽奖配置数据，继承自 BaseModelData

特性：
- 继承自 BaseModelData，复用配置数据管理功能
- 不挂载到场景，由 ConfigSystem 统一管理
- 提供抽奖配置数据的查询、排序等功能
]]

-- 使用 BaseClass 定义类，继承自 BaseModelData
LotteryModelData = BaseClass:DefineClass("LotteryModelData", BaseModelData)

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选）
function LotteryModelData:__init(config, key)
    -- 调用父类构造函数
    BaseModelData.__init(self, config, key)
    
    -- 设置模型名称
    self._modelName = "LotteryModelData"
    
    -- 事件名称
    self.event_name = {
        ToConfig = "ToConfig"
    }
    
    -- 如果有配置数据，处理它
    if config then
        self:ProcessLotteryData()
    end
end

--- 处理抽奖数据：类型转换和排序
function LotteryModelData:ProcessLotteryData()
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
    for index, value in ipairs(dataArray) do
        if type(value) == "table" then
            value.value = tonumber(value.value)
            value.price1 = tonumber(value.price1)
            value.desc = string.gsub(value.desc, "，", "\n")
        end
    end
    
    self._sortData = dataArray
    
    -- 重新构建字典格式（以 pk 为键）
    self._data = {}
    for index, value in ipairs(self._sortData) do
        if value.pk then
            self._data[value.pk] = value
        end
    end
    
    print(string.format("[%s] ProcessLotteryData: 处理了 %d 条抽奖配置数据", self:GetModelName(), #self._sortData))
    
    -- 触发配置加载完成事件（兼容旧的事件名）
    self:EmitEvent(self.event_name.ToConfig, self._sortData)
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem then
        eventSystem:Emit("LotteryModel_ToConfig", self._sortData)
    end
end

--- 获取抽奖数据（字典格式，以 pk 为键）
--- @return table 抽奖数据字典
function LotteryModelData:GetLotteryData()
    return self:GetData()
end

--- 获取排序后的抽奖数据（数组格式）
--- @return table 抽奖数据数组
function LotteryModelData:GetSortLotteryData()
    return self:GetSortData()
end

--- 获取物品数量
--- @return number 物品数量
function LotteryModelData:GetGoodsNum()
    return self:GetSortDataCount()
end

_G["LotteryModelData"]=LotteryModelData
