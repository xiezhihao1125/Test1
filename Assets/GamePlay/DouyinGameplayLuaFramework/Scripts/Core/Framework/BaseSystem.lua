---@class BaseSystem
---@field name string|nil 系统名称
---
---所有游戏系统的基类，定义了系统的基础契约和生命周期方法
---所有自定义系统必须继承此类，以确保统一的生命周期管理和接口规范
BaseSystem = BaseClass:DefineClass("BaseSystem")

---系统初始化方法
---在系统实例创建时调用，用于初始化系统的内部状态和资源
function BaseSystem:__init()
end

---系统销毁方法
---在系统实例被销毁时调用，用于释放系统占用的资源
function BaseSystem:__delete()
end

---系统更新方法
---每一帧调用，用于处理系统的周期性逻辑
function BaseSystem:OnUpdate()
end

---角色生成回调
---当角色被生成时调用，用于处理角色相关的系统逻辑
---@param actor table 生成的角色对象
function BaseSystem:OnActorSpawned(actor)
end

---角色销毁回调
---当角色被销毁时调用，用于清理角色相关的系统资源
---@param actor table 销毁的角色对象
function BaseSystem:OnActorDespawned(actor)
end