---@class Buff_Inoperable:Buff_Base
Buff_Inoperable = BaseClass:DefineClass("Buff_Inoperable", Buff_Base)

--- 构造函数
function Buff_Inoperable:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_Inoperable:OnAdd()
    print("Buff_Inoperable:OnAdd")
    local actor = DouyinActorService.GetActorById(self.actorID)
    if actor == nil then
        self:RemoveBuff();
        return
    end
    if actor.isBindMode then
        actor:Immobilize(true)
    end
end

--- 当删除Buff调用
function Buff_Inoperable:OnRemove()
    print("Buff_Inoperable:OnRemove")
    local actor = DouyinActorService.GetActorById(self.actorID)
    if actor == nil then
        return
    end
    if actor.isBindMode then
        actor:Immobilize(false)
    end
end
--- 当更新Buff调用
function Buff_Inoperable:OnUpdate()
    
end