---@class Buff_PersonInteraction:Buff_Base
Buff_PersonInteraction = BaseClass:DefineClass("Buff_PersonInteraction", Buff_Base)

--- 构造函数
function Buff_PersonInteraction:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_PersonInteraction:OnAdd()
    print("Buff_PersonInteraction.OnAdd")
    Buff_Base.OnAdd(self)

end

--- 当删除Buff调用
function Buff_PersonInteraction:OnRemove()
    print("Buff_PersonInteraction.OnRemove")
    Buff_Base.OnRemove(self)
  
end
function Buff_PersonInteraction:OnUpdate()
end
