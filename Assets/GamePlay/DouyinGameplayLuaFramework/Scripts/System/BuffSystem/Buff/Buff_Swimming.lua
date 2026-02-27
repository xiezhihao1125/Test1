---@class Buff_Swimming:Buff_Base
Buff_Swimming = BaseClass:DefineClass("Buff_Swimming", Buff_Base)

--- 构造函数
function Buff_Swimming:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_Swimming:OnAdd()
    print("Buff_Swimming.OnAdd")
    Buff_Base.OnAdd(self)

end

--- 当删除Buff调用
function Buff_Swimming:OnRemove()
    print("Buff_Swimming.OnRemove")
    Buff_Base.OnRemove(self)
  
end
function Buff_Swimming:OnUpdate()
end
