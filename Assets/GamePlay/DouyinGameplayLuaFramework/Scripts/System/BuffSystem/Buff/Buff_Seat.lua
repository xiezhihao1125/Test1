---@class Buff_Seat:Buff_Base
Buff_Seat = BaseClass:DefineClass("Buff_Seat", Buff_Base)

--- 构造函数
function Buff_Seat:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_Seat:OnAdd()
    print("Buff_Seat.OnAdd")
    Buff_Base.OnAdd(self)

end

--- 当删除Buff调用
function Buff_Seat:OnRemove()
    print("Buff_Seat.OnRemove")
    Buff_Base.OnRemove(self)
  
end
function Buff_Seat:OnUpdate()
end
