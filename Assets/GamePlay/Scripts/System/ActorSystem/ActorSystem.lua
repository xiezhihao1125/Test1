--外部配置
---@var aircraftBindActorGo:UnityEngine.GameObject
---@var flyingPartnerGo:UnityEngine.GameObject
---@var idleAnimationClip:UnityEngine.AnimationClip
---@var useItemBindActor:bool
---@var aircraftEffectPrefab:UnityEngine.GameObject
---end

ActorSystem = BaseClass:DefineClass("ActorSystem", BaseSystem)

local aircraftEffectGo = nil

function ActorSystem:SetAircraftEffectGo(effectGo)
    aircraftEffectGo = effectGo
end

function ActorSystem:ClearAircraftEffectGo()
    aircraftEffectGo = nil
end

-- 生成飞行器拖尾特效到飞行器下边作为子物体
function ActorSystem:CreateAircraftEffect()
    if aircraftEffectGo then self:DestroyAircraftEffect() end
    if not self.aircraftEffectPrefab then return false end
    
    local actor = DouyinActorService.GetLocalActor()
    if not actor or not actor.gameObject or not actor.gameObject.transform then return false end
    
    -- 从Actor的子对象中找到飞行器实例（通过名称匹配）
    local aircraftInstance = nil
    for i = 0, actor.gameObject.transform.childCount - 1 do
        local child = actor.gameObject.transform:GetChild(i)
        if child and child.gameObject and child.gameObject.name then
            local name = child.gameObject.name
            if string.find(name, "Aircraft") or string.find(name, "aircraft") or string.find(name, "飞行器") then
                aircraftInstance = child.gameObject
                break
            end
        end
    end
    if not aircraftInstance then return false end
    
    local effectInstance = CS.UnityEngine.GameObject.Instantiate(self.aircraftEffectPrefab)
    if not effectInstance then return false end
    
    if not aircraftInstance.activeSelf then aircraftInstance:SetActive(true) end
    effectInstance.transform:SetParent(aircraftInstance.transform)
    effectInstance.transform.localPosition = CS.UnityEngine.Vector3(0, -0.1, -0.2)
    effectInstance.transform.localRotation = CS.UnityEngine.Quaternion.identity
    effectInstance.transform.localScale = CS.UnityEngine.Vector3.one
    aircraftEffectGo = effectInstance
    effectInstance:SetActive(true)
    return true
end

function ActorSystem:DestroyAircraftEffect()
    if aircraftEffectGo and not aircraftEffectGo:IsNull() then
        CS.UnityEngine.Object.Destroy(aircraftEffectGo)
    end
    aircraftEffectGo = nil
end

-- 更新飞行器拖尾特效的显示/隐藏状态
-- @param isGameRunning 游戏是否正在运行
-- @param actualFlightSpeed 当前实际飞行速度
-- @param giveUpSpeed 放弃速度阈值
function ActorSystem:UpdateAircraftEffectVisibility(isGameRunning, actualFlightSpeed, giveUpSpeed)
    if not aircraftEffectGo then return end
    if aircraftEffectGo:IsNull() then
        aircraftEffectGo = nil
        return
    end
    
    -- 局内时，根据真实速度判定是否显示（速度大于放弃速度时显示）
    local shouldShow = isGameRunning and (tonumber(actualFlightSpeed) or 0) > (tonumber(giveUpSpeed) or 0)
    if aircraftEffectGo.activeSelf ~= shouldShow then
        aircraftEffectGo:SetActive(shouldShow)
    end
end

function ActorSystem:__init(aircraftBindActorGo, flyingPartnerGo, aircraftEffectPrefab, idleAnimationClip, useItemBindActor)
    self.aircraftBindActorGo = aircraftBindActorGo
    self.flyingPartnerGo = flyingPartnerGo
    self.aircraftEffectPrefab = aircraftEffectPrefab
    self.idleAnimationClip = idleAnimationClip
    self.useItemBindActor = useItemBindActor
end

function ActorSystem:__delete()
    aircraftEffectGo = nil
end

local actorSystem = nil
local isEventRegistered = false

function Awake()
    if actorSystem ~= nil then return end
    actorSystem = ActorSystem.New(aircraftBindActorGo, flyingPartnerGo, aircraftEffectPrefab, idleAnimationClip, useItemBindActor)
    IOCContainer:Register("ActorSystem", actorSystem)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "1.0.0",  -- template_frame_version: 模版框架版本号（可根据实际情况调整）
            "sim",    -- template_game_name: 模版玩法名称
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "ActorSystem" -- template_system_name: 模版系统名称
        )
    end
end

function Start()
    if actorSystem then actorSystem:GetSystemAndModel() end
end

function OnDestroy()
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem and actorSystem then
        if actorSystem._actorModelLoadedHandler then
            eventSystem:Off("ActorModel_Loaded", actorSystem._actorModelLoadedHandler)
            actorSystem._actorModelLoadedHandler = nil
        end
        local actorModel = GetMol("ActorModel")
        if actorModel then
            eventSystem:Off("ActorModel_"..actorModel.event_name.EquipAircraftChange, OnEquipAircraftChange)
            eventSystem:Off("ActorModel_"..actorModel.event_name.EquipPartnerChange, OnEquipPartnerChange)
        end
    end
    isEventRegistered = false
    if actorSystem then
        IOCContainer:RemoveSystem("ActorSystem")
        actorSystem:Delete()
        actorSystem = nil
    end
end

-- 获取Model并注册事件监听
function ActorSystem:GetSystemAndModel()
    local actorModel = GetMol("ActorModel")
    local eventSystem = GetSys("EvtMsgSystem")
    if not actorModel or not eventSystem then
        -- 如果 ActorModel 未就绪，监听 ActorModel_Loaded 事件（使用闭包绑定 self 上下文）
        if not actorModel and eventSystem then
            local boundHandler = function() self:GetSystemAndModel() end
            eventSystem:Off("ActorModel_Loaded", boundHandler)
            eventSystem:On("ActorModel_Loaded", boundHandler)
            self._actorModelLoadedHandler = boundHandler
        end
        return
    end
    
    -- 取消 ActorModel_Loaded 事件监听（已就绪，不再需要）
    if eventSystem and self._actorModelLoadedHandler then
        eventSystem:Off("ActorModel_Loaded", self._actorModelLoadedHandler)
        self._actorModelLoadedHandler = nil
    end
    
    -- 避免重复注册装备变化事件监听和重复触发初始化事件
    if isEventRegistered then return end
    
    local eventName1 = "ActorModel_"..actorModel.event_name.EquipAircraftChange
    local eventName2 = "ActorModel_"..actorModel.event_name.EquipPartnerChange
    eventSystem:Off(eventName1, OnEquipAircraftChange)
    eventSystem:On(eventName1, OnEquipAircraftChange)
    eventSystem:Off(eventName2, OnEquipPartnerChange)
    eventSystem:On(eventName2, OnEquipPartnerChange)
    isEventRegistered = true
    
    -- 立即触发一次事件，确保装备被应用（解决事件发送时监听器可能还未注册的问题）
    local equipAircraftPK = actorModel:GetEquipAircraftPK()
    local equipPartnersPK = actorModel:GetEquipPartnerPK()
    if equipAircraftPK then OnEquipAircraftChange(eventName1, equipAircraftPK) end
    if equipPartnersPK then OnEquipPartnerChange(eventName2, equipPartnersPK) end
end

-- 装备飞行器变化事件处理（Buff ID: 100）
function OnEquipAircraftChange(eventName, equipPK)
    local localActor = DouyinActorService.GetLocalActor()
    if not localActor then return end
    local actorModel = GetMol("ActorModel")
    if not actorModel then return end
    local equipKey = actorModel:GetEquipAircraftPK()
    if not equipKey then
        NetworkBuffManager.RemoveBuff(localActor.actorID, 100)
        return
    end
    NetworkBuffManager.AddBuff(localActor.actorID, 100, equipPK or equipKey)
end

-- 装备飞行伙伴变化事件处理（Buff ID: 101）
function OnEquipPartnerChange(eventName, equipsPK)
    local localActor = DouyinActorService.GetLocalActor()
    if not localActor then return end
    local actorModel = GetMol("ActorModel")
    if not actorModel then return end
    NetworkBuffManager.AddBuff(localActor.actorID, 101, equipsPK or actorModel:GetEquipPartnerPK())
end

-- Actor生成事件处理
function OnActorSpawned(actor)
    if not actor or not actor.isLocal then return end
    -- 禁用火人碰撞和官方行为（禁用玩家回到出生点和切换Avatar）
    actor.disableActorCollider = true
    CS.DouyinPlayerSettings.allowRespawn = false
    CS.DouyinPlayerSettings.allowActorChange = false
    
    local flyButton = CS.DouyinUIService.GetInteractionButton(CS.UIType.Fly)
    if flyButton then flyButton.gameObject:SetActive(false) end
    
    -- 应用当前装备的飞行器和飞行伙伴
    local mol = GetMol("ActorModel")
    if not mol then return end
    local aircraftPK = mol:GetEquipAircraftPK()
    local partnerPK = mol:GetEquipPartnerPK()
    if aircraftPK then OnEquipAircraftChange(nil, aircraftPK) end
    if partnerPK then OnEquipPartnerChange(nil, partnerPK) end
end