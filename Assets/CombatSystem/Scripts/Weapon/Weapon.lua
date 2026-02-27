--伤害
---@var Damage:float
--攻击CD
---@var AttackCD:float
--伤害
---@var SlashAnimation:UnityEngine.AnimationClip
--伤害
---@varSync GenerateID:int
---@end

--是否正在挥刀中
local isAttacking=false
--音效播放器
local audioSource

function Awake()
    audioSource=self:GetComponent(typeof(UnityEngine.AudioSource))
end

function Start()
    if _G["_CombatManager"]==nil then
        logError("场景中缺少CombatManager预制件")
    end
end

--初始化
function Init(generateID)
    GenerateID:SetValue(generateID)
end

--挥砍
function Slash()
    local actor=DouyinActorService.GetLocalActor()
    if actor then
        if AttackCD>0 then
            _G["_CombatManager"].EnterCD(AttackCD,-1)
        end
        self:SendMessageToAll("PlaySlash",actor.actorID)
        -- if not self:HasOwnership() then
        --     self:RequestOwnership(function(isSuccess)
        --         if isSuccess then
        --             PlaySlashAnimation(actor.actorID)
        --         end
        --     end)
        -- else
        --     PlaySlashAnimation(actor.actorID)
        -- end
    end
end

-- --同步挥刀动画
-- function PlaySlashAnimation(actorID)
--     self:SendMessageToAll("PlaySlash",actorID)
-- end

--播放挥刀动画
function PlaySlash(actorID)
    local actor=DouyinActorService.GetActorById(actorID)
    if actor then
        audioSource:Play()
        if actor.isLocal then actor:Immobilize(true) end
        isAttacking=true
        actor:PlayAnimation(SlashAnimation)
        local delayTime=math.floor(SlashAnimation.length*1000)-100
        setTimeout(function() 
            actor=DouyinActorService.GetActorById(actorID)
            if actor==nil then return end
            if actor.isLocal then actor:Immobilize(false) end 
            actor:StopAnimation()
            isAttacking=false
        end,delayTime)
    end
end

function OnPickup(actor, handType, pickUpPoint)
    if actor.isLocal then
        _G["_CombatManager"].OpenAttackCD(self.gameObject.name)
    end
    self:GetComponent(typeof(UnityEngine.Collider)).isTrigger=true
end

function OnDrop(actor, handType)
    if actor.isLocal then
        _G["_CombatManager"].CloseAttackCD("nil")
    end 
    if self:HasOwnership() then
        DouyinObjectService.NetDestroy(self.gameObject)
    end
end

function OnActorTriggerEnter(actor)
    local owner=self:GetOwner()
    if owner==nil then return end
    local attackActor=owner:GetActor()
    if attackActor==nil then return end
    local attackActorID=attackActor.actorID
    if isAttacking and _G["_CombatManager"].CanAttack(attackActorID,actor.actorID) then
        if  not self:HasOwnership() then
            isAttacking=false
            _G["_CombatManager"].Hit(Damage)
        end
    end
end

function OnInteractorButtonClick()
    local localActor=DouyinActorService.GetLocalActor()
    if localActor then
        local pickupObj=localActor:GetPickupInHand()
        if pickupObj then
            localActor:Drop(pickupObj)
        end
    end
end

function OnNetDestroy()
    DouyinObjectService.GetDouyinObject(GenerateID:GetValue()).gameObject:GetDouyinScript("WeaponGenerate").script.GenerateWeapon()
end

