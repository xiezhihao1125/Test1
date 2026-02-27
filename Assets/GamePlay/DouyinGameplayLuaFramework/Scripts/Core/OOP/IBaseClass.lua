--[[
接口：IBaseClass
用途：为 OOP 系统定义基础能力契约，由 BaseClass 进行实现与覆盖。

使用说明：
1. 外部不直接调用 IBaseClass 的方法，这里仅提供签名与默认的未实现错误。
2. BaseClass 初始化时会拷贝这些方法名，并提供真正实现。
3. 判断其类型可用 __ctype == ClassType.interface。
]]

-- 定义IBaseClass接口结构
IBaseClass = {
    __cname = "IBaseClass",       -- 接口名称，用于日志与校验
    __ctype = ClassType.interface -- 标记当前为接口类型
}

-- 接口方法：创建类（核心契约）
-- 参数：classname（类名，非空字符串）、super（父类，可选，需为BaseClass创建的类）
-- 返回：构建完成的类类型（带New方法、继承逻辑）
function IBaseClass:DefineClass(classname, super)
    error("IBaseClass:DefineClass 未实现！必须在BaseClass中覆盖该接口")
end

-- 接口方法：创建实例（核心契约，由类类型调用）
-- 参数：...（实例初始化参数，会传递给__init）
-- 返回：实例对象（带Delete方法、所属类关联）
function IBaseClass:New(...)
    error("IBaseClass:New 未实现！必须在BaseClass中覆盖该接口")
end

-- 接口方法：实例初始化（核心契约，由类的初始化流程调用）
-- 参数：obj（待初始化的实例）、...（初始化参数）
-- 作用：完成实例的属性赋值、资源加载等初始化操作
function IBaseClass:__init(obj, ...)
    error("IBaseClass:__init 未实现！必须在BaseClass中覆盖该接口")
end

-- 接口方法：实例销毁（核心契约，由Delete方法调用）
-- 参数：obj（待销毁的实例）
-- 作用：完成实例的资源清理（如置空数据、解绑事件）
function IBaseClass:__delete(obj)
    error("IBaseClass:__delete 未实现！必须在BaseClass中覆盖该接口")
end

-- 接口方法：实例删除（核心契约，由实例直接调用）
-- 参数：self（实例自身）
-- 作用：触发从子类到父类的递归销毁流程
function IBaseClass:Delete(self)
    error("IBaseClass:Delete 未实现！必须在BaseClass中覆盖该接口")
end