---@var Model:UnityEngine.GameObject
--攻击者ID
---@varSync ActorID:int
--子弹伤害
---@varSync BulletDamage:float
---@end

--飞行方向
local flyDirection
--飞行速度
local flySpeed
--销毁时间
local destroyTime=5

local selfTrans=self.transform
local Time=UnityEngine.Time

function Start()
    if _G["_CombatManager"]==nil then
        logError("场景中缺少CombatManager预制件")
    end
end

--初始化
function Init(actor_id,direction,damage,speed)
    ActorID:SetValue(actor_id)
    flyDirection=direction
    
    BulletDamage:SetValue(damage)
    flySpeed=speed
end

function Update()
    if not DouyinNetService.isNetworkSettled then return end

    if flyDirection and self:HasOwnership() then
        selfTrans.position=selfTrans.position+(flyDirection*Time.deltaTime*flySpeed)
    end
    if destroyTime>0 then
        destroyTime=destroyTime-Time.deltaTime
        if destroyTime<=0 then
            if self:HasOwnership() then
                DouyinObjectService.NetDestroy(self.gameObject)
            else
                Model:SetActive(false)
            end
        end
    end
end

function OnActorTriggerEnter(actor)
    if _G["_CombatManager"].CanAttack(ActorID:GetValue(),actor.actorID) and Model.activeSelf then
        _G["_CombatManager"].Hit(BulletDamage:GetValue())
        self:RequestOwnership(function(isSuccess)
            if isSuccess and self~=nil and not self:IsNull() then
                DouyinObjectService.NetDestroy(self.gameObject)
            end
        end)
    end
    if actor.actorID~=ActorID:GetValue() then
        Model:SetActive(false)
    end
end

