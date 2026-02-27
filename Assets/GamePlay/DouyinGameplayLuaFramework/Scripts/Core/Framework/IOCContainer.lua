--[[
IOC 容器：IOCContainer
用途：依赖注入容器，统一管理系统实例和 Model 实例的生命周期

使用说明：
1. 注册系统：RegisterSystem(systemName, systemInstance)
2. 注册 Model：RegisterModel(modelName, modelInstance)
3. 获取系统：GetSystem(systemName) 或 Get(systemName)
4. 获取 Model：GetModel(modelName)
6. 释放所有系统：DestroyAllSystems()

特性：
- 普通 Lua 对象，无生命周期函数
- 同时支持 System 和 Model 实例
- 支持接口的自动初始化/释放
]]

IOCContainer = {}

-- 系统实例字典：key=系统名(string), value=系统实例
local _systems = {}

-- Model 实例字典：key=Model名(string), value=Model实例
local _models = {}

-- 注册系统实例（实现 BaseSystem 接口）
-- @param systemName: 系统名称（字符串）
-- @param systemInstance: 系统实例对象
function IOCContainer:RegisterSystem(systemName, systemInstance)
    if not systemName or type(systemName) ~= "string" or systemName == "" then
        error("[IOCContainer] RegisterSystem 失败：systemName 必须是非空字符串")
        return false
    end
    
    if not systemInstance then
        error("[IOCContainer] RegisterSystem 失败：systemInstance 不能为空")
        return false
    end
    
    -- 检查是否已存在
    if _systems[systemName] then
        print(string.format("[IOCContainer] 警告：系统 %s 已存在，将被覆盖", systemName))
    end
    
    _systems[systemName] = systemInstance
    print(string.format("[IOCContainer] 注册系统成功：%s", systemName))
    return true
end

-- 注册系统（兼容旧接口）
function IOCContainer:Register(systemName, systemInstance)
    return self:RegisterSystem(systemName, systemInstance)
end

-- 注册 Model 实例
-- @param modelName: Model 名称（字符串）
-- @param modelInstance: Model 实例对象
function IOCContainer:RegisterModel(modelName, modelInstance)
    if not modelName or type(modelName) ~= "string" or modelName == "" then
        error("[IOCContainer] RegisterModel 失败：modelName 必须是非空字符串")
        return false
    end
    
    if not modelInstance then
        error("[IOCContainer] RegisterModel 失败：modelInstance 不能为空")
        return false
    end
    
    -- 检查是否已存在
    if _models[modelName] then
        print(string.format("[IOCContainer] 警告：Model %s 已存在，将被覆盖", modelName))
    end
    
    -- 如果 Model 实现了 Init 方法，自动调用初始化
    if modelInstance and type(modelInstance.Init) == "function" then
        modelInstance:Init()
    end
    
    _models[modelName] = modelInstance
    print(string.format("[IOCContainer] 注册 Model 成功：%s", modelName))
    return true
end

-- 获取系统实例（带阻塞等待）
-- @param systemName: 系统名称（字符串）
-- @return: 系统实例对象，如果不存在返回 nil
function IOCContainer:GetSystem(systemName)
    if not systemName or type(systemName) ~= "string" or systemName == "" then
        error("[IOCContainer] GetSystem 失败：systemName 必须是非空字符串")
        return nil
    end
    
    local system = _systems[systemName]
    if system then
        return system
    else
        print(string.format("[IOCContainer] 警告：未找到系统 %s", systemName))
        return nil
    end
end

-- 获取 Model 实例
-- @param modelName: Model 名称（字符串）
-- @return: Model 实例对象，如果不存在返回 nil
function IOCContainer:GetModel(modelName)
    if not modelName or type(modelName) ~= "string" or modelName == "" then
        error("[IOCContainer] GetModel 失败：modelName 必须是非空字符串")
        return nil
    end
    
    return _models[modelName]
end

-- 检查是否存在指定系统
-- @param systemName: 系统名称（字符串）
-- @return: 是否存在
function IOCContainer:HasSystem(systemName)
    if not systemName or type(systemName) ~= "string" or systemName == "" then
        return false
    end
    
    return _systems[systemName] ~= nil
end

-- 检查是否存在指定 Model
-- @param modelName: Model 名称（字符串）
-- @return: 是否存在
function IOCContainer:HasModel(modelName)
    if not modelName or type(modelName) ~= "string" or modelName == "" then
        return false
    end
    
    return _models[modelName] ~= nil
end

-- 移除系统实例
-- @param systemName: 系统名称（字符串）
-- @return: 是否移除成功
function IOCContainer:RemoveSystem(systemName)
    if not systemName or type(systemName) ~= "string" or systemName == "" then
        return false
    end
    
    if _systems[systemName] then
        _systems[systemName] = nil
        print(string.format("[IOCContainer] 移除系统成功：%s", systemName))
        return true
    end
    
    return false
end

-- 移除 Model 实例
-- @param modelName: Model 名称（字符串）
-- @return: 是否移除成功
function IOCContainer:RemoveModel(modelName)
    if not modelName or type(modelName) ~= "string" or modelName == "" then
        return false
    end
    
    if _models[modelName] then
        local model = _models[modelName]
        -- 如果 Model 实现了 Release 方法，自动调用释放
        if model and type(model.Release) == "function" then
            model:Release()
        end
        _models[modelName] = nil
        print(string.format("[IOCContainer] 移除 Model 成功：%s", modelName))
        return true
    end
    
    return false
end

-- 释放所有系统
-- 要求系统实现 BaseSystem 接口
function IOCContainer:DestroyAllSystems()
    print("[IOCContainer] 开始销毁所有系统...")
    
    for systemName, system in pairs(_systems) do
        -- 检查是否实现了 BaseSystem 接口
        if system and type(system.Release) == "function" then
            print(string.format("[IOCContainer] 释放系统：%s", systemName))
            system:Release()
            
            -- 自动清除初始化状态（由容器管理）
            system.isInitialized = false
        end
    end
    
    -- 清空所有系统
    _systems = {}
    print("[IOCContainer] 所有系统销毁完成")
end

-- 释放所有 Model
function IOCContainer:DestroyAllModels()
    print("[IOCContainer] 开始销毁所有 Model...")
    
    for modelName, model in pairs(_models) do
        -- 如果 Model 实现了 Release 方法，自动调用释放
        if model and type(model.Release) == "function" then
            print(string.format("[IOCContainer] 释放 Model：%s", modelName))
            model:Release()
        end
    end
    
    -- 清空所有 Model
    _models = {}
    print("[IOCContainer] 所有 Model 销毁完成")
end

-- 获取所有已注册的系统名
-- @return: 系统名数组
function IOCContainer:GetAllSystemNames()
    local result = {}
    for systemName, _ in pairs(_systems) do
        table.insert(result, systemName)
    end
    return result
end

-- 打印所有注册的系统信息（调试用）
function IOCContainer:PrintAllSystems()
    print("[IOCContainer] 当前注册的系统：")
    for systemName, system in pairs(_systems) do
        print(string.format("  - %s: %s", systemName, tostring(system)))
    end
end

-- 获取系统数量
-- @return: 注册的系统数量
function IOCContainer:GetSystemCount()
    local count = 0
    for _, _ in pairs(_systems) do
        count = count + 1
    end
    return count
end

-- 注册到全局表，便于外部访问
_G.IOCContainer = IOCContainer
-- 定义全局 GetSys 函数
_G.GetSys = function(systemName)
    return _G.IOCContainer:GetSystem(systemName)
end
-- 定义全局 GetMol 函数
_G.GetMol = function(modelName)
    return _G.IOCContainer:GetModel(modelName)
end