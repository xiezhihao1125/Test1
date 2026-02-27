--[[
飞行伙伴Buff：BuffFlyingPartner
用途：给火人添加三个飞行伙伴游戏物体

核心职责：
- OnAdd时生成三个飞行伙伴，作为火人的子对象
- 三个伙伴分别位于火人的正后方、左后方、右后方
- OnRemove时销毁飞行伙伴
]]

---@class BuffFlyingPartner:Buff_Base
BuffFlyingPartner = BaseClass:DefineClass("BuffFlyingPartner", Buff_Base)

-- print("[BuffFlyingPartner] 类定义已加载")

local AnimatorType = typeof(CS.UnityEngine.Animator)
local DEFAULT_FOLLOW_SPEED = 5
local UnityObject = CS.UnityEngine.Object

local function RandomizePartnerAnimator(go)
    if not go or not AnimatorType then
        return
    end
    local function randomize(animator)
        if not animator or animator:IsNull() then
            return
        end
        local rand = math.random()
        local ok, stateInfo = pcall(function()
            return animator:GetCurrentAnimatorStateInfo(0)
        end)
        if ok and stateInfo then
            local hash = stateInfo.fullPathHash or 0
            animator:Play(hash, 0, rand)
        else
            animator:Play(0, 0, rand)
        end
        animator:Update(0)
    end

    local animators = go:GetComponentsInChildren(AnimatorType, true)
    if animators and animators.Length and animators.Length > 0 then
        for i = 0, animators.Length - 1 do
            randomize(animators[i])
        end
    else
        local animator = go:GetComponent(AnimatorType)
        randomize(animator)
    end
end

--- 构造函数
function BuffFlyingPartner:__init(actorID, buffId, buffInstanceID, jsonData)
    -- 调用父类构造函数
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
    -- print("[BuffFlyingPartner] __init actorID: " .. tostring(actorID))
end

--- 当添加Buff调用
function BuffFlyingPartner:OnAdd()
    Buff_Base.OnAdd(self)
    -- print("[BuffFlyingPartner] OnAdd")

    -- 获取Actor
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil or CS.System.Object.ReferenceEquals(actor, nil) then
        -- print("[BuffFlyingPartner] Actor不存在，移除buff")
        self:RemoveBuff()
        return
    end

    -- 获取ActorSystem（GetSys返回的是抖音脚本实例self）
    local actorSystem = GetSys("ActorSystem")
    if not actorSystem then
        -- print("[BuffFlyingPartner] ActorSystem不存在")
        return
    end

    -- 生成三个飞行伙伴
    self:SpawnFlyingPartners(actorSystem, actor)
end

local function AttachPartnerVisual(partnerData, parentTransform, partnerKey)
    if not partnerData or not parentTransform or not partnerKey or partnerKey == "" then
        return
    end

    local prefab = nil
    local assetsSystem = GetSys("AssetsSystem")
    if type(assetsSystem.GetPartners) == "function" then
        prefab = assetsSystem.GetPartners(partnerKey)
    end

    if not prefab then
        -- print("[BuffFlyingPartner] 未找到飞行伙伴预制体，Key:" .. tostring(partnerKey))
        return
    end

    local modelInstance = CS.UnityEngine.GameObject.Instantiate(prefab)
    if not modelInstance then
        -- print("[BuffFlyingPartner] 飞行伙伴模型实例化失败，Key:" .. tostring(partnerKey))
        return
    end

    local petModelNode = parentTransform:Find("PetModel")
    if not petModelNode then
        petModelNode = parentTransform
    end


    local configSystem = GetSys("ConfigSystem")
    local goodsModelData = configSystem and configSystem:GetConfigData("GoodsModelData") or nil
    local configData = goodsModelData and goodsModelData:Get(partnerKey) or nil
    if not configData then
        print(string.format("[BuffFlyingPartner] 警告：未找到 partnerKey=%s 的配置数据", tostring(partnerKey)))
        return
    end
    local tempScale = configData.scale
    if tempScale == nil or tempScale == "" then
        configData.scale = 1
    end
    modelInstance.transform:SetParent(petModelNode, false)
    modelInstance.transform.localPosition = CS.UnityEngine.Vector3.zero
    -- 绕y轴旋转90度
    modelInstance.transform.localRotation = CS.UnityEngine.Quaternion.Euler(0, 0, 0)
    modelInstance.transform.localScale = CS.UnityEngine.Vector3.one * configData.scale
    RandomizePartnerAnimator(modelInstance)

    partnerData.modelInstance = modelInstance
end

-- 生成飞行伙伴
function BuffFlyingPartner:SpawnFlyingPartners(actorSystem, actor)
    -- 检查预制体是否已赋值
    if not actorSystem.flyingPartnerGo then
        -- print("[BuffFlyingPartner] flyingPartnerGo未赋值，请在Unity中给ActorSystem拖拽飞行伙伴预制体")
        return
    end

    -- 初始化运行时数据存储
    self.runtimeData.partners = {}

    -- 获取飞行伙伴配置键列表
    local partnerKeys = self.extData

    -- 如果没有配置键，不生成任何飞行伙伴
    if not partnerKeys or #partnerKeys == 0 then
        -- print("[BuffFlyingPartner] 未获取到任何飞行伙伴配置键")
        return
    end

    -- 根据飞行伙伴数量定义相对位置
    local partnerPositions = {}

    -- 根据实际配置的伙伴数量来设置位置
    if #partnerKeys == 1 then
        -- 只有1个伙伴，放在中心位置
        table.insert(partnerPositions, { name = "Center", offset = CS.UnityEngine.Vector3(0, 0, -0.5) })
    elseif #partnerKeys == 2 then
        -- 有2个伙伴，分别放在左右两边
        table.insert(partnerPositions, { name = "Left", offset = CS.UnityEngine.Vector3(-0.5, 0, -0.5) })
        table.insert(partnerPositions, { name = "Right", offset = CS.UnityEngine.Vector3(0.5, 0, -0.5) })
    else
        -- 3个或更多伙伴，放在中心、左、右三个位置
        -- 注意：如果超过3个，仍然只使用这三个位置
        table.insert(partnerPositions, { name = "Center", offset = CS.UnityEngine.Vector3(0, 0, -0.5) })
        table.insert(partnerPositions, { name = "Left", offset = CS.UnityEngine.Vector3(-0.5, 0, -0.5) })
        table.insert(partnerPositions, { name = "Right", offset = CS.UnityEngine.Vector3(0.5, 0, -0.5) })
    end

    -- 根据配置的伙伴数量遍历生成飞行伙伴
    for i = 1, math.min(#partnerKeys, #partnerPositions) do
        local posData = partnerPositions[i]
        local partnerKey = partnerKeys[i]

        -- 实例化飞行伙伴
        local partnerInstance = CS.UnityEngine.GameObject.Instantiate(actorSystem.flyingPartnerGo)

        if not partnerInstance then
            -- print("[BuffFlyingPartner] 飞行伙伴 " .. posData.name .. " 实例化失败")
            return
        end

        -- 将飞行伙伴设置为火人的子对象
        partnerInstance.transform:SetParent(actor.gameObject.transform)

        -- 设置飞行伙伴相对位置
        partnerInstance.transform.localPosition = posData.offset
        partnerInstance.transform.localRotation = CS.UnityEngine.Quaternion.identity
        RandomizePartnerAnimator(partnerInstance)

        -- 保存飞行伙伴实例
        local partnerData = {
            instance = partnerInstance,
            name = posData.name,
            offset = posData.offset,
            delayFrames = 8 + (i - 1) * 4,
            followSpeed = DEFAULT_FOLLOW_SPEED
        }
        table.insert(self.runtimeData.partners, partnerData)

        if partnerKey then
            AttachPartnerVisual(partnerData, partnerInstance.transform, partnerKey)
        else
            -- print("[BuffFlyingPartner] 未获取到飞行伙伴配置键，索引:" .. tostring(i))
        end

        -- print("[BuffFlyingPartner] 飞行伙伴 " .. posData.name .. " 生成并挂载到火人，相对位置: " ..
        --     tostring(posData.offset))
    end
    --- 设置速度、金币倍率
    local configSystem = GetSys("ConfigSystem")
    local goodsModelData = configSystem and configSystem:GetConfigData("GoodsModelData") or nil
    local gameLogicSystem = GetSys("GameLogicSystem")
    local coinMultiplier = 0
    local speedMultiplier = 1

    for key, value in pairs(partnerKeys) do
        local goodsData = goodsModelData and goodsModelData:Get(value) or nil
        if not goodsData then
            print(string.format("[BuffFlyingPartner] 警告：未找到 partnerKey=%s 的配置数据", tostring(value)))
            goto continue
        end
        if goodsData.buffPK == "get_more_coins" then
            if goodsData.buffcategory == "1" then
                coinMultiplier = coinMultiplier + goodsData.buffValue
            end
        elseif goodsData.buffPK == "speed_up" then
            if goodsData.buffcategory == "1" then
                speedMultiplier = speedMultiplier * goodsData.buffValue
            end
        end
        ::continue::
    end

    if actor.isLocal and gameLogicSystem then
        gameLogicSystem:SetCoinGainMultiplier(coinMultiplier, 2)
        gameLogicSystem:SetSpeedMultiplier(speedMultiplier, 2)
    end


    -- print("[BuffFlyingPartner] 所有飞行伙伴生成完成，共 " .. #self.runtimeData.partners .. " 个")
end

--- 重写OnUpdate方法，因为Duration=0表示永久buff，不需要检查过期时间
function BuffFlyingPartner:OnUpdate()
    -- Duration=0的永久buff，不需要检查过期时间
end

--- 当删除Buff调用
function BuffFlyingPartner:OnRemove()
    Buff_Base.OnRemove(self)
    -- print("[BuffFlyingPartner] OnRemove")

    -- 销毁所有飞行伙伴实例
    if self.runtimeData and self.runtimeData.partners then
        for i, partnerData in ipairs(self.runtimeData.partners) do
            if partnerData.instance then
                CS.UnityEngine.Object.Destroy(partnerData.instance)
                -- print("[BuffFlyingPartner] 飞行伙伴 " .. partnerData.name .. " 已销毁")
            end
            if partnerData.modelInstance then
                CS.UnityEngine.Object.Destroy(partnerData.modelInstance)
            end
        end
        self.runtimeData.partners = nil
    end

    if ActorSystem and ActorSystem.UnregisterFlyingPartnerFollowers then
        ActorSystem:UnregisterFlyingPartnerFollowers(self.actorID)
    end

    -- print("[BuffFlyingPartner] 所有飞行伙伴已销毁")
end
