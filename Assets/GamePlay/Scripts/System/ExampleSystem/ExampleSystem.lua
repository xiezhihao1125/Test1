--[[
    ExampleSystem.lua
    示例系统脚本
--]]

ExampleSystem = BaseClass:DefineClass("ExampleSystem", BaseSystem)

--- 系统初始化
function ExampleSystem:__init()
    self.__cname = "ExampleSystem"
    print("[" .. self.__cname .. "] 初始化完成")
end

--- 系统销毁
function ExampleSystem:__delete()
    print("[" .. self.__cname .. "] 销毁完成")
end

--- 自定义方法
function ExampleSystem:DoSomething()
    print("[" .. self.__cname .. "] 执行操作")
end

