--子弹数量
---@var BulletCount:int
--子弹速度
---@var BulletSpeed:float
--子弹伤害
---@var BulletDamage:float
--装弹时间
---@var AttackCD:float
--子弹生成位置
---@var ShootPoint:UnityEngine.Transform
--武器生成器ID
---@varSync GenerateID:int
---@end

--当前剩余子弹数量
local bulletCount
--音效播放器
local audioSource

function Awake()
    audioSource=self:GetComponent(typeof(UnityEngine.AudioSource))
    bulletCount=BulletCount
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

--射击
function Shoot()
    local actor=DouyinActorService.GetLocalActor()
    if actor then
        if bulletCount>0 then
            local bullet = DouyinObjectService.NetSpawn("Bullet",ShootPoint.position)
            bullet.transform:GetDouyinScript("Bullet").script.Init(actor.actorID,actor.gameObject.transform.forward,BulletDamage,BulletSpeed)
            SetBulletCount(bulletCount-1)
            self:SendMessageToAll("ShowMuzzleEffect")
            if bulletCount<=0 then
                if AttackCD>0 then
                    _G["_CombatManager"].UpdateBulletCount("装弹中")
                    _G["_CombatManager"].EnterCD(AttackCD)
                else
                    ResetBulletCount()
                end
            end
        else
            if AttackCD>0 then
                _G["_CombatManager"].UpdateBulletCount("装弹中")
                _G["_CombatManager"].EnterCD(AttackCD)
            else
                ResetBulletCount()
            end
        end
    end
end

--显示射击特效
function ShowMuzzleEffect()
    audioSource:Play()
    if not ShootPoint:GetChild(0).gameObject.activeSelf then
        ShootPoint:GetChild(0).gameObject:SetActive(true)
        setTimeout(function()
            if ShootPoint==nil or ShootPoint:IsNull() then return end
            ShootPoint:GetChild(0).gameObject:SetActive(false)
        end,200)
    end
end

--重置子弹数量
function ResetBulletCount()
    SetBulletCount(BulletCount)
end

--设置当前子弹数量
function SetBulletCount(new_count)
    bulletCount=new_count
    _G["_CombatManager"].UpdateBulletCount(bulletCount.."/"..BulletCount)
end

function OnPickup(actor, handType, pickUpPoint)
    if actor.isLocal then
        _G["_CombatManager"].OpenAttackCD("Gun")
        _G["_CombatManager"].OpenBulletCount()
        ResetBulletCount()
    end
    self.transform:GetComponent(typeof(UnityEngine.Collider)).isTrigger=true
end

function OnDrop(actor, handType)
    if self:HasOwnership() then
        DouyinObjectService.NetDestroy(self.gameObject)
    end
    if actor.isLocal then
        _G["_CombatManager"].CloseAttackCD("nil")
        _G["_CombatManager"].CloseBulletCount()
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