--[[
配置数据基类：BaseModelData
用途：专门用于管理从配置表读取的数据，采用面向对象的方式

特性：
1. 使用 BaseClass 实现面向对象
2. 专门用于配置数据管理（从 Config 读取数据）
3. 不挂载到场景，由 ConfigSystem 统一管理
4. 提供配置数据的加载、查询、排序等功能
5. 支持从 Lua 表和 JSON 字符串两种格式加载数据
6. 同时维护字典和数组两种数据结构，方便快速查询和顺序遍历
]]

---@class BaseModelData
---@field _data table 存储配置数据的字典，键为配置ID或其他索引
---@field _modelName string 模型名称，用于日志和事件标识
---@field _sortData table 排序后的数据数组，方便按顺序遍历
BaseModelData = BaseClass:DefineClass("BaseModelData")

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选）
function BaseModelData:__init(config, key)
    self._modelName = "BaseModelData"  -- 设置默认模型名称
    self._data = {}  -- 初始化数据字典
    self._sortData = {}  -- 初始化排序数据数组
    
    -- 如果提供了配置数据，则立即加载
    if config then
        self:InitData(config, key)
    end
end

--- 析构函数
--- 清理所有数据引用，释放内存
function BaseModelData:__delete()
    self._data = nil
    self._modelName = nil
    self._sortData = nil
end

--- 获取 Model 名称
--- @return string 模型名称
function BaseModelData:GetModelName()
    return self._modelName or "UnknownModelData"
end

--- 初始化配置数据（子类可重写以实现自定义逻辑）
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选）
function BaseModelData:InitData(config, key)
    if type(config) == "string" then
        -- 如果是字符串，尝试从 JSON 加载
        self:LoadFromJSON(config, key)
    elseif type(config) == "table" then
        -- 如果是表，直接加载
        self:LoadFromConfig(config, key)
    else
        -- 参数类型错误，输出日志
        print(string.format("[%s] InitData: config 必须是 table 或 string", self:GetModelName()))
    end
end

--- 获取数据数量
--- @return number 配置数据项数量
function BaseModelData:Count()
    if not self._data then return 0 end
    local count = 0
    for _ in pairs(self._data) do
        count = count + 1
    end
    return count
end

--- 获取指定键的数据（通用方法，支持默认值）
--- @param key string|number 数据键
--- @param defaultValue any 默认值（可选，键不存在时返回）
--- @return any 数据项或默认值
function BaseModelData:Get(key, defaultValue)
    if not key or not self._data then return defaultValue end
    -- 确保键为字符串类型，避免类型不匹配
    local value = self._data[tostring(key)]
    return value ~= nil and value or defaultValue
end

--- 获取所有数据（字典格式）
--- @return table 返回所有的配置数据
function BaseModelData:GetData()
    return self._data or {}
end

--- 获取排序后的数据（数组格式）
--- @return table 排序后的配置数据数组
function BaseModelData:GetSortData()
    return self._sortData or {}
end

--- 获取排序数据的数量
--- @return number 排序后的数据项数量
function BaseModelData:GetSortDataCount()
    if not self._sortData then return 0 end
    return #self._sortData
end

--- 从配置表加载数据
--- @param config table 配置表，可以是数组格式 {data1, data2, ...} 或字典格式 {id1 = data1, id2 = data2, ...}
--- @param key string|nil 用于索引的键名（可选，仅对数组格式配置有效）
function BaseModelData:LoadFromConfig(config, key)
    if type(config) ~= "table" then
        print(string.format("[%s] LoadFromConfig: config 必须是 table", self:GetModelName()))
        return
    end
    
    self._data = {}  -- 清空原有数据
    self._sortData = {}  -- 清空排序数据数组
    
    if #config > 0 then
        -- 数组格式配置：{data1, data2, ...}
        for _, data in ipairs(config) do
            if key and data[key] then
                self._data[data[key]] = data
            else
                self._data[#self._data + 1] = data
            end
        end
    else
        -- 字典格式配置：{id1 = data1, id2 = data2, ...}
        for k, v in pairs(config) do
            self._data[k] = v
        end
    end
    
    print(string.format("[%s] LoadFromConfig: 加载了 %d 条配置数据", self:GetModelName(), self:Count()))
end

--- 从 JSON 字符串加载数据
--- @param jsonString string JSON 格式的配置数据字符串
--- @param key string|nil 用于索引的键名（可选）
function BaseModelData:LoadFromJSON(jsonString, key)
    if not jsonString or type(jsonString) ~= "string" then
        print(string.format("[%s] LoadFromJSON: jsonString 必须是非空字符串", self:GetModelName()))
        return
    end
    
    -- 获取 JSON 工具类
    local json = GetUtil("Json")
    if not json then
        print(string.format("[%s] LoadFromJSON: Json 工具未加载", self:GetModelName()))
        return
    end
    
    -- 解析 JSON 字符串为 Lua 表
    local config = json.Decode(jsonString)
    if config and type(config) == "table" then
        -- 调用 LoadFromConfig 方法加载数据
        self:LoadFromConfig(config, key)
    else
        print(string.format("[%s] LoadFromJSON: JSON 解析失败", self:GetModelName()))
    end
end

--- 触发自定义事件（用于配置数据变化通知）
--- @param eventName string 事件名
--- @param ... any 事件参数（可变参数）
--- @note 事件名称会自动添加模型名称前缀，格式为 "ModelName_EventName"
function BaseModelData:EmitEvent(eventName, ...)
    -- 获取事件系统
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem then
        local modelName = self:GetModelName()
        -- 构造完整事件名称
        local fullEventName = string.format("%s_%s", modelName, eventName)
        -- 触发事件
        eventSystem:Emit(fullEventName, ...)
    end
end