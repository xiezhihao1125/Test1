---@class Buff_SpeedUp:Buff_Base
Buff_SpeedUp = BaseClass:DefineClass("Buff_SpeedUp", Buff_Base)

--- 构造函数
function Buff_SpeedUp:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_SpeedUp:OnAdd()
    Buff_Base.OnAdd(self)
    print("Buff_SpeedUp.OnAdd")

    -- TODO: 修改Actor的速度
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil then
        self:RemoveBuff()
        return
    end
    -- 同步状态
    if self:HasOwnership() then
        -- 记录原始速度并计算加速后的速度
        actor:SetSpeed(actor.speed * self.configData.Data.speedBoost, self.configData.Data.speedAnimBoost)
    end
end

--- 当删除Buff调用
function Buff_SpeedUp:OnRemove()
    Buff_Base.OnRemove(self)
    print("Buff_SpeedUp.OnRemove")
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil then
        return
    end
    -- 重置Actor的速度
    if self:HasOwnership() then
        actor:SetSpeed(actor.speed / self.configData.Data.speedBoost, 1)
    end
end
