---@class Buff_Fly:Buff_Base
Buff_Fly = BaseClass:DefineClass("Buff_Fly", Buff_Base)

--- 构造函数
function Buff_Fly:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_Fly:OnAdd()
    print("Buff_Fly.OnAdd")
    Buff_Base.OnAdd(self)

end

--- 当删除Buff调用
function Buff_Fly:OnRemove()
    print("Buff_Fly.OnRemove")
    Buff_Base.OnRemove(self)
  
end
function Buff_Fly:OnUpdate()
end
