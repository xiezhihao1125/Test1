---@class Buff_HandInHand:Buff_Base
Buff_HandInHand = BaseClass:DefineClass("Buff_HandInHand", Buff_Base)

--- 构造函数
function Buff_HandInHand:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_HandInHand:OnAdd()
    print("Buff_HandInHand.OnAdd")
    Buff_Base.OnAdd(self)

end

--- 当删除Buff调用
function Buff_HandInHand:OnRemove()
    print("Buff_HandInHand.OnRemove")
    Buff_Base.OnRemove(self)
  
end
function Buff_HandInHand:OnUpdate()
end
