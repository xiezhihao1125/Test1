--管理器预制体
---@var HPBarManager : DouyinScript
--离开战斗区域重新进入是否重置血条
---@var IsResetHP:bool
---@end

local combatActorTable={}

function Start()
    if _G["_UIBackpack"]==nil then
        logError("场景中缺少CombatManager预制件")
    else
        _G["_CombatManager"].SetCombatArea(self)
    end
end

--是否可以攻击该玩家
function CanAttack(actor_id)
    return combatActorTable[actor_id]~=nil
end

function OnActorTriggerEnter(actor)
    if combatActorTable[actor.actorID]==nil then
        combatActorTable[actor.actorID]=""
        HPBarManager.script.AddHPBar(actor.actorID)
    end
end

function OnActorTriggerExit(actor)
    if combatActorTable[actor.actorID]~=nil then
        if self:HasOwnership() and IsResetHP then
            actor:SetActorTag("HP","100")
        end
        combatActorTable[actor.actorID]=nil
        HPBarManager.script.RemoveHPBar(actor.actorID)
    end
    if actor.isLocal then
        local pickupObj=actor:GetPickupInHand()
        if pickupObj~=nil then
            actor:Drop(pickupObj)
        end
    end
end

function OnActorDespawned(actor)
    if combatActorTable[actor.actorID]~=nil then
        combatActorTable[actor.actorID]=nil
        HPBarManager.script.RemoveHPBar(actor.actorID)
    end
end