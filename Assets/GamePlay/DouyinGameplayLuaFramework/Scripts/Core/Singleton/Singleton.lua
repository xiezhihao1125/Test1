--[[
单例基类：Singleton
用途：为需要全局唯一实例的类提供统一接口。

使用说明：
1. 定义：MyMgr = BaseClass:DefineClass("MyMgr", Singleton)
2. 获取：local mgr = MyMgr:GetInstance(...)
3. 使用：mgr:DoSomething()
4. 销毁：MyMgr:DestroyInstance()
   - 注意：单例实例内部仍然遵循 BaseClass 的 __init/__delete 约定。
]]

local _singletonInstances = {}

-- 作为普通类由 BaseClass 创建（不将 BaseClass 作为父类）
Singleton = BaseClass:DefineClass("Singleton")

local function isSubclassOfSingleton(cls)
    while cls do
        if cls == Singleton then return true end
        cls = cls.super
    end
    return false
end

function Singleton:GetInstance(...)
    local classType = self
    assert(classType and classType.__ctype == ClassType.class, "Singleton:GetInstance 仅能由类调用")
    assert(isSubclassOfSingleton(classType), "必须继承自 Singleton 才能获取单例")

    if not _singletonInstances[classType] then
        _singletonInstances[classType] = classType.New(...)
    end
    return _singletonInstances[classType]
end

function Singleton:DestroyInstance()
    local classType = self
    local instance = _singletonInstances[classType]
    if instance then
        instance:Delete()
        _singletonInstances[classType] = nil
    end
end

function Singleton:__init()
end

function Singleton:__delete()
end