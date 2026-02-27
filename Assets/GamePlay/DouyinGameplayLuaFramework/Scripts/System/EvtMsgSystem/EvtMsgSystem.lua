--[[
事件消息系统：EvtMsgSystem
用途：统一的事件发布/订阅机制

详细文档：参见 EvtMsgSystem_README.md

使用方式：
1. 通过 GetSys("EvtMsgSystem") 访问

特性：
- 实现 BaseSystem 接口，接入 IOC 容器
- 类型安全的事件发布/订阅
- 支持事件优先级和一次性订阅
- 自动清理失效的监听器
]]

EvtMsgSystem = BaseClass:DefineClass("EvtMsgSystem", BaseSystem)

-- 事件监听器
local EventListener = {}
function EventListener:New(listener, priority, once)
    local obj = {
        listener = listener,
        priority = priority or 0,
        once = once or false,
        active = true
    }
    setmetatable(obj, { __index = self })
    return obj
end

-- 实现 BaseSystem 接口
function EvtMsgSystem:__init()
    self._listeners = {}
    print("[EvtMsgSystem] 初始化完成")
end

function EvtMsgSystem:__delete()
    self._listeners = {}
    print("[EvtMsgSystem] 系统释放")
end

-- 订阅事件
-- @param eventName: 事件名称（字符串）
-- @param listener: 监听函数 function(eventName, ...)
-- @param priority: 优先级，数字越大越先执行（可选，默认0）
-- @param once: 是否只触发一次（可选，默认false）
function EvtMsgSystem:On(eventName, listener, priority, once)
    if not eventName or type(eventName) ~= "string" or eventName == "" then
        error("[EvtMsgSystem] On 失败：eventName 必须是非空字符串")
        return false
    end
    
    if not listener or type(listener) ~= "function" then
        error("[EvtMsgSystem] On 失败：listener 必须是函数")
        return false
    end
    
    -- 初始化事件列表
    if not self._listeners[eventName] then
        self._listeners[eventName] = {}
    end
    
    -- 检查是否已存在
    for _, item in ipairs(self._listeners[eventName]) do
        if item.listener == listener then
            print(string.format("[EvtMsgSystem] 警告：事件 %s 的监听器已存在", eventName))
            return false
        end
    end
    
    -- 添加到列表
    local eventListener = EventListener:New(listener, priority, once)
    table.insert(self._listeners[eventName], eventListener)
    
    -- 按优先级排序（高优先级在前）
    table.sort(self._listeners[eventName], function(a, b)
        return a.priority > b.priority
    end)
    
    return true
end

-- 取消订阅事件
-- @param eventName: 事件名称（字符串）
-- @param listener: 监听函数（可选，不传则移除该事件所有监听器）
function EvtMsgSystem:Off(eventName, listener)
    if not eventName or type(eventName) ~= "string" then
        error("[EvtMsgSystem] Off 失败：eventName 必须是非空字符串")
        return false
    end
    
    if not self._listeners[eventName] then
        return false
    end
    
    if listener then
        -- 移除指定监听器
        for i, item in ipairs(self._listeners[eventName]) do
            if item.listener == listener then
                table.remove(self._listeners[eventName], i)
                return true
            end
        end
        return false
    else
        -- 移除该事件所有监听器
        self._listeners[eventName] = nil
        return true
    end
end

-- 发布事件
-- @param eventName: 事件名称（字符串）
-- @param ...: 事件参数
function EvtMsgSystem:Emit(eventName, ...)
    if not eventName or type(eventName) ~= "string" then
        error("[EvtMsgSystem] Emit 失败：eventName 必须是非空字符串")
        return
    end
    if not self._listeners[eventName] or #self._listeners[eventName] == 0 then
        return
    end
    
    -- 创建副本，避免遍历时修改列表
    local listeners = {}
    for _, item in ipairs(self._listeners[eventName]) do
        if item.active then
            table.insert(listeners, item)
        end
    end
    
    -- 触发监听器
    for _, item in ipairs(listeners) do
        local success, err = pcall(item.listener, eventName, ...)
        if not success then
            print(string.format("[EvtMsgSystem] 事件 %s 监听器执行失败：%s", eventName, err))
        end
        
        -- 一次性事件，执行后标记为失效
        if item.once then
            item.active = false
        end
    end
end

-- 一次性订阅（订阅后只触发一次）
function EvtMsgSystem:Once(eventName, listener, priority)
    return self:On(eventName, listener, priority, true)
end

-- 检查事件是否有监听器
function EvtMsgSystem:HasListener(eventName)
    return self._listeners[eventName] ~= nil and #self._listeners[eventName] > 0
end

-- 获取事件监听器数量
function EvtMsgSystem:ListenerCount(eventName)
    if not self._listeners[eventName] then
        return 0
    end
    return #self._listeners[eventName]
end

-- 清理所有事件
function EvtMsgSystem:Clear()
    self._listeners = {}
    print("[EvtMsgSystem] 已清理所有事件")
end

-- 清理指定事件
function EvtMsgSystem:ClearEvent(eventName)
    if self._listeners[eventName] then
        self._listeners[eventName] = nil
        return true
    end
    return false
end