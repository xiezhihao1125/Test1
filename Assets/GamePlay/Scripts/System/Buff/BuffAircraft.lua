--[[
飞行器Buff：BuffAircraft
用途：给火人添加飞行器游戏物体

核心职责：
- OnAdd时生成飞行器，设置为火人子对象
- OnRemove时销毁飞行器
]]

---@class BuffAircraft:Buff_Base
BuffAircraft = BaseClass:DefineClass("BuffAircraft", Buff_Base)

--- 构造函数
function BuffAircraft:__init(actorID, buffId, buffInstanceID, jsonData)
    -- 调用父类构造函数
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function BuffAircraft:OnAdd()
    Buff_Base.OnAdd(self)
    -- 获取Actor
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil or CS.System.Object.ReferenceEquals(actor, nil) then self:RemoveBuff() return end
    -- 获取ActorSystem（GetSys返回的是抖音脚本实例self）
    local actorSystem = GetSys("ActorSystem") if not actorSystem then return end
    if actorSystem.useItemBindActor then self:InstantiateItemBindActorAircraftInstance(actorSystem, actor) end
end

local function AttachAircraftVisual(self, parentTransform)
    if not parentTransform then return end
    local aircraftKey = self.extData
    if not aircraftKey or aircraftKey == "" then return end
    local prefab = nil
    local assetsSystem = GetSys("AssetsSystem")
    prefab = assetsSystem.GetAircraft(aircraftKey)
    if not prefab then return end
    local modelInstance = CS.UnityEngine.GameObject.Instantiate(prefab)
    if not modelInstance then return end
    --- 获取飞行器配置数据
    local goodsData = nil
    local configSystem = GetSys("ConfigSystem")
    local goodsModelData = configSystem and configSystem:GetConfigData("GoodsModelData") or nil
    local gameLogicSystem = GetSys("GameLogicSystem")
    if goodsModelData then
        goodsData = goodsModelData:Get(aircraftKey)
    end
    local actor = DouyinActorService.GetActorById(self.actorID)
    if actor.isLocal and gameLogicSystem then
        --- 设置速度、金币倍率
        if goodsModelData and goodsData then
            local buffPK = goodsData.buffPK
            local buffValue = tonumber(goodsData.buffValue) or 0
            if buffPK == "get_more_coins" and buffValue > 0 then
                gameLogicSystem:SetCoinGainMultiplier(buffValue, 1)
            elseif buffPK == "speed_up" and buffValue > 0 then
                gameLogicSystem:SetSpeedMultiplier(buffValue, 1)
            end
        end
    end
    modelInstance.transform:SetParent(parentTransform, false)
    -- 安全地设置位置、旋转和缩放
    if goodsData and goodsData.offset then
        modelInstance.transform.localPosition = goodsData.offset
    else
        modelInstance.transform.localPosition = CS.UnityEngine.Vector3.zero
    end
    -- 设置飞行器模型旋转
    if goodsData and goodsData.rotation then
        modelInstance.transform.localEulerAngles = goodsData.rotation
    else
        modelInstance.transform.localEulerAngles = CS.UnityEngine.Vector3.zero
    end
    -- 确保 scale 是数字类型
    local scaleValue = 1
    if goodsData and goodsData.scale then scaleValue = tonumber(goodsData.scale) or 1 end
    modelInstance.transform.localScale = CS.UnityEngine.Vector3.one * scaleValue
    self.runtimeData.aircraftVisualInstance = modelInstance
end

function BuffAircraft:InstantiateItemBindActorAircraftInstance(actorSystem, actor)
    -- 获取飞行器预制体（从ActorSystem脚本实例的外部赋值变量获取）
    -- actorSystem是self，所以可以直接访问aircraftGo
    if not actorSystem.aircraftBindActorGo then return end
    -- 实例化飞行器
    local aircraftInstance = CS.UnityEngine.GameObject.Instantiate(actorSystem.aircraftBindActorGo)
    if not aircraftInstance then return end
    -- 飞行器绑定火人模式：火人是父对象
    aircraftInstance.transform:SetParent(actor.gameObject.transform)
    -- 设置飞行器相对位置 (0, 0, 0)
    aircraftInstance.transform.localPosition = CS.UnityEngine.Vector3(0, 0, 0)
    -- 保存到运行时数据
    self.runtimeData.aircraftInstance = aircraftInstance
    -- 获取飞行器特效（名为 "AircraftEffect" 的子对象）
    local effectTransform = aircraftInstance.transform:Find("AircraftEffect")
    if effectTransform and effectTransform.gameObject then
        local effectGo = effectTransform.gameObject
        self.runtimeData.aircraftEffectGo = effectGo
        -- 将特效引用传递给 ActorSystem
        local actorSystem = GetSys("ActorSystem")
        if actorSystem then actorSystem:SetAircraftEffectGo(effectGo) end
    end
    -- 挂载动态模型
    AttachAircraftVisual(self, aircraftInstance.transform)
    actor:SetOverrideAnimation("proxy_pet_fly_idle", actorSystem.idleAnimationClip)
    actor:SetOverrideAnimation("proxy_pet_fly_underfast", actorSystem.idleAnimationClip)
    --设置火人状态
    setTimeout(function()
        -- 重新获取 actor（异步回调中可能已被销毁）
        if actor == nil or CS.System.Object.ReferenceEquals(actor, nil) then actor = CS.DouyinActorService.GetActorById(self.actorID) end
        -- 检查 actor 是否已被销毁
        if actor == nil or CS.System.Object.ReferenceEquals(actor, nil) then return end
        -- 检查 aircraftInstance 是否已被销毁
        if not aircraftInstance then return end
        --再把火人模型层设置为飞行器的子对象，作为整体上下一起浮动
        local actorModelTrans = actor.gameObject.transform:GetChild(0)
        if not actorModelTrans then return end
        actorModelTrans:SetParent(aircraftInstance.transform)
        actorModelTrans.localPosition = CS.UnityEngine.Vector3(0, 0, 0)
        actorModelTrans.localRotation = CS.UnityEngine.Quaternion.Euler(0, 0, 0)
        --再把摄像机跟随节点拿出来放火人跟节点
        local cameraFollowTrans = actorModelTrans:Find("CameraFollow")
        if cameraFollowTrans then
            cameraFollowTrans:SetParent(aircraftInstance.transform.parent)
            actorModelTrans.localPosition = CS.UnityEngine.Vector3(0, 0, 0)
            self.runtimeData.cameraFollowTrans = cameraFollowTrans
        end
        -- 设置为默认飞行状态
        actor:StartFly(0.1)
        self.runtimeData.actorModelTrans = actorModelTrans
    end, 100)
end
--- 重写OnUpdate方法，因为Duration=0表示永久buff，不需要检查过期时间
function BuffAircraft:OnUpdate()
    -- Duration=0的永久buff，不需要检查过期时间
    -- 空实现即可，或者可以在这里添加其他需要的逻辑
end
--- 当删除Buff调用
function BuffAircraft:OnRemove()
    Buff_Base.OnRemove(self)
    -- 清除 ActorSystem 中的特效引用
    local actorSystem = GetSys("ActorSystem")
    if actorSystem then actorSystem:ClearAircraftEffectGo() end
    -- 销毁飞行器实例
    if self.runtimeData and self.runtimeData.aircraftInstance then
        local actor = DouyinActorService.GetActorById(self.actorID)
        if actor ~= nil and not CS.System.Object.ReferenceEquals(actor, nil) then
            if self.runtimeData.actorModelTrans ~= nil and not self.runtimeData.actorModelTrans:IsNull() then
                self.runtimeData.actorModelTrans:SetParent(actor.gameObject.transform)
                self.runtimeData.actorModelTrans:SetSiblingIndex(0)
            end
            if self.runtimeData.cameraFollowTrans ~= nil and not self.runtimeData.cameraFollowTrans:IsNull() then
                self.runtimeData.cameraFollowTrans:SetParent(self.runtimeData.actorModelTrans)
            end
        end
        CS.UnityEngine.Object.Destroy(self.runtimeData.aircraftInstance)
        self.runtimeData.aircraftInstance = nil
    end
    if self.runtimeData and self.runtimeData.aircraftVisualInstance then
        CS.UnityEngine.Object.Destroy(self.runtimeData.aircraftVisualInstance)
        self.runtimeData.aircraftVisualInstance = nil
    end
end
