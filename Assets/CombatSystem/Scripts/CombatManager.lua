--攻击按钮信息
---@var AttackInfo:UnityEngine.Transform
--死亡特效
---@var DeathEffect:UnityEngine.GameObject
--每个阵营玩家比例
---@var CampPlayerCount:Dictionary<string,int>
--每个阵营玩家血条颜色
---@var CampColor:Dictionary<string,string>
--每个阵营玩家重生点
---@var CampRespawnPoint:Dictionary<string,UnityEngine.Transform>
---@varSync DeadActorID:int
---@end

--所有阵营和阵营玩家ID
local allCamp={}
--战斗区域
local combatArea
--是否已经加入阵营
local isJoinCamp=false
--此次攻击总CD
local attackCD=0
--此次攻击剩余CD
local currentCD=0
--攻击按钮
local mainButton
--攻击CD显示Image
local attackCDImage
--剩余子弹显示Text
local bulletCountText
--武器名字
local weaponName

local Time=UnityEngine.Time
local Vector3 = UnityEngine.Vector3

function Awake()
    _G["_CombatManager"] = self.script
    CampPlayerCount:ForEach(function(value,key)
        if CampColor:ContainsKey(key) and value>0 then
            allCamp[key]=value
            isJoinCamp=true
        end
    end)
    attackCDImage=AttackInfo:GetChild(0):GetComponent(typeof(UnityEngine.UI.Image))
    bulletCountText=AttackInfo:GetChild(1):GetComponent(typeof(UnityEngine.UI.Text))
    attackCDImage.gameObject:SetActive(false)
    bulletCountText.gameObject:SetActive(false)
    DeadActorID:OnValueChange(function(id)
        if id>0 then
            Death(id)
        end
    end)
end

function Start()
    if AttackInfo~=nil then
        mainButton=CS.DouyinUIService.GetInteractionButton(CS.HandType.Right, CS.UIType.Main)
        AttackInfo.parent = mainButton.transform
        AttackInfo.localPosition=Vector3.zero
    end
end

function Update()
    if currentCD>0 then
        currentCD=currentCD-Time.deltaTime
        attackCDImage.fillAmount=currentCD/attackCD
        if currentCD<=0 then
            CloseAttackCD(weaponName)
        end
    end
end

--进入攻击cd
function EnterCD(cd)
    attackCD=cd
    currentCD=cd
    OpenAttackCD(weaponName)
    mainButton.enabled=false
end

--打开攻击CDUI
function OpenAttackCD(wepaon_name)
    if currentCD>0 then
        attackCDImage.gameObject:SetActive(true)
    end
    local actor =DouyinActorService.GetLocalActor()
    if actor then
        actor:SetActorTag("WeaponName",wepaon_name)
        weaponName=wepaon_name
    end
end

--关闭攻击CDUI
function CloseAttackCD(weapon_name)
    currentCD=0
    mainButton.enabled=true
    attackCDImage.gameObject:SetActive(false)
    local actor =DouyinActorService.GetLocalActor()
    if actor then
        actor:SetActorTag("WeaponName",weapon_name)
        if weapon_name=="Gun" then
            local pickupObj=actor:GetPickupInHand()
            if pickupObj then
                local gun = pickupObj:GetDouyinScript("Gun")
                if gun then
                    gun.script.ResetBulletCount()
                    OpenBulletCount()
                end
            end
        end
    end
end

--打开子弹显示UI
function OpenBulletCount()
    bulletCountText.gameObject:SetActive(true)
end

--关闭子弹显示UI
function CloseBulletCount()
    bulletCountText.gameObject:SetActive(false)
end

--更新子弹数量
function UpdateBulletCount(text)
    bulletCountText.text=text
end

--设置攻击区域
function SetCombatArea(combat_area)
    combatArea=combat_area.script
end

--加入阵营
function JoinCamp(actor)
    local campPlayerCount={}
    local allActor=DouyinActorService.GetActors()
    if allActor==nil or allActor.Length<=0 then return end
    for i=0,allActor.Length-1 do
        if allActor[i]~=actor then
            local camp= allActor[i]:GetActorTag("Camp")
            if campPlayerCount[camp]==nil then
                campPlayerCount[camp]=1
            else
                campPlayerCount[camp]=campPlayerCount[camp]+1
            end
        end
    end
    local camp={}
    for key, value in pairs(allCamp) do
        if campPlayerCount[key]==nil then
            camp["Name"]=key
            break
        else
            if camp["Name"]==nil then
                camp["Name"]=key
                camp["round"]=math.floor(campPlayerCount[key]/value)
            else
                local round=math.floor(campPlayerCount[key]/value)
                if round<camp["round"] then
                    camp["Name"]=key
                    camp["round"]=round
                end
            end
        end
    end
    actor:SetActorTag("Camp",camp["Name"])
    actor:SetActorTag("Color",CampColor:GetValue(camp["Name"]))
end

--是否可以攻击
function CanAttack(attack_id,hit_id)
    local attackActor=DouyinActorService.GetActorById(attack_id)
    local hitActor=DouyinActorService.GetActorById(hit_id)
    if attackActor==nil or hitActor==nil or hitActor.isLocal==false or attackActor:GetActorTag("Camp")==hitActor:GetActorTag("Camp") then
        return false
    end
    return combatArea.CanAttack(hit_id)
end

--受击
function Hit(damage)
    local actor=DouyinActorService.GetLocalActor()
    if actor==nil or damage<=0 or actor:GetActorTag("IsDeath")=="true" then
        return
    end
    local currentHP=tonumber(actor:GetActorTag("HP"))
    currentHP=  currentHP-damage<0 and 0 or currentHP-damage
    actor:SetActorTag("HP",tostring(currentHP))
    if currentHP<=0 then
        local actorID=actor.actorID
        if self:HasOwnership() then
            DeadActorID:SetValue(actorID)
        else
            self:RequestOwnership(function(isSuccess)
                if isSuccess then
                    DeadActorID:SetValue(actorID)
                else
                    print("RequestOwnershipFailure")
                end
            end)
        end
        actor:SetActorTag("IsDeath","true")
    end
end

--死亡
function Death(actor_id)
    local actor=DouyinActorService.GetActorById(actor_id)
    if actor==nil then
        return
    end
    actor:SetVisible(false)
    actor:ShowNameplate(false)
    actor:Immobilize(true)
    local go = UnityEngine.GameObject.Instantiate(DeathEffect, actor.position+ Vector3(0,0.3,0),UnityEngine.Quaternion.identity)
    setTimeout(function()
        if go~=nil and not go:IsNull() then
            UnityEngine.GameObject.Destroy(go)
        end
        actor=DouyinActorService.GetActorById(actor_id)
        if actor==nil or not actor.isLocal then return end
        local camp=actor:GetActorTag("Camp")
        if CampRespawnPoint:ContainsKey(camp) then
            actor.position=CampRespawnPoint:GetValue(camp).position
        else
            actor:Respawn()
        end
    end,1000)

    setTimeout(function()
        actor = DouyinActorService.GetActorById(actor_id)
        if actor == nil then
            return
        end
        if actor.isLocal then
            actor:SetActorTag("HP","100")
            actor:SetActorTag("IsDeath","false")

            if DeadActorID:GetValue()==actor.actorID then--OnValueChange不会处理相同的值的修改，为了保证两次死亡都是同一个Actor时，也能正常运行，提前将DeadActorID设为0
                if self:HasOwnership() then
                    DeadActorID:SetValue(0)
                else
                    self:RequestOwnership(function(isSuccess)
                        if isSuccess then
                            DeadActorID:SetValue(0)
                        else
                            print("RequestOwnershipFailure")
                        end
                    end)
                end
            end
        end
        actor:SetVisible(true)
        actor:ShowNameplate(true)
        actor:Immobilize(false)
    end,1500)
end

function OnActorSpawned(actor)
    if actor.isLocal then
        actor:SetActorTag("HP","100")
        actor:SetActorTag("IsDeath","false")
        actor:SetActorTag("WeaponName","nil")--此次攻击总CD
    end
    if self:HasOwnership() and isJoinCamp then
        JoinCamp(actor)
    end
end


function OnActorOperationChanged(actor)
    if actor==nil then return end
    if actor.isLocal then
        weaponName=actor:GetActorTag("WeaponName")
        CloseAttackCD(weaponName)
    end
end