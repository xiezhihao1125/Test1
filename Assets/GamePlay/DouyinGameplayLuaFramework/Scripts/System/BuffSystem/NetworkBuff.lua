---@varSync syncActorID:int=0
---@varSync syncBuffID:int=0
---@varSync syncBuffDic:Dictionary<long, string>
---@end
-- syncBuffDic :
--      key : BuffConfig 配置的实例ID
--      value : DouyinUtility.GetServerUnixTime() 服务器到期时间
-- require("BuffDefine.lua") -- Buff 类型
-- require("Buff_Base.lua") -- Buff 基类
-- require("Buff_TriggerSpeed.lua") -- Buff 速度
-- require("Buff_Inoperable.lua") -- Buff 不可操作
-- require("BuffConfig.lua") -- Buff 配置器

---@type table<number,Buff_Base>
local buffDic = {}
local isDestroy = false
--------------------------------------------------------------------------------
-- Unity Mono Message
--------------------------------------------------------------------------------

function Start()
    syncActorID:OnValueChange(function(actorID, prevActorID)
        print("NetworkBuff.OnValueChange actorID:", actorID, " prevActorID:", prevActorID)
        NetworkBuffManager.OnNetworkBuffChanged(actorID, prevActorID, self)

        -- 获取控制权，在火人主权切换的时候，会自动切换Buff的控制权
        local actor = DouyinActorService.GetActorById(actorID)
        if actor ~= nil then
            -- 切换火人形象，所有Buff中表现有关的需要重新创建
            actor.onActorLoaded:RemoveListener(OnActorLoaded)
            actor.onActorLoaded:AddListener(OnActorLoaded)
            if actor.isLocal and not self:HasControllership() then
                local netObjectUID = self.douyinObject.UID
                setTimeout(function()
                    local netObject = DouyinObjectService.GetDouyinObject(netObjectUID)
                    if netObject == nil then
                        return
                    end
                    self:RequestControllership(function(bSucceed)
                        print("NetworkBuff.OnValueChange actorID:", actorID, " RequestControllership:", bSucceed)
                    end)
                end, 100)
            end
        end
    end)
    syncBuffDic:OnValueChange(OnBuffChange)
end

function Update()
    for key, value in pairs(buffDic) do
        if value.AutoUpdate then
            value:OnUpdate()
        end
    end
    ---异常情况：无房主兜底逻辑、正常退出情况下
    if self:HasOwnership() then
        local actorID = syncActorID:GetValue()
        if actorID == 0 then
            return
        end
        if DouyinActorService.GetActorById(actorID) == nil then
            DouyinObjectService.NetDestroy(self.gameObject)
        end
    end
end

function LateUpdate()
    for key, value in pairs(buffDic) do
        if value.AutoUpdate then
            value:OnLateUpdate()
        end
    end
end

function FixedUpdate()
    for key, value in pairs(buffDic) do
        if value.AutoUpdate then
            value:OnFixedUpdate()
        end
    end
end

---当网络对象销毁的时候，所有客户端都会调用，反向Mangager注销
function OnDestroy()
    isDestroy = true
    print("NetworkBuff.OnDestroy")
    NetworkBuffManager.OnNetworkBuffDestroy(syncActorID:GetValue())
    for k, v in pairs(buffDic) do
        if HasBuffInstance(k) then
            v:OnRemove()
        end
    end
end

--------------------------------------------------------------------------------
-- varSync OnValueChange CallBack
--------------------------------------------------------------------------------
function OnBuffChange()
    print("NetworkBuff.syncBuffDic.OnValueChange")

    -- 移除Buff
    local removeBuff = {}
    for k, v in pairs(buffDic) do
        if not HasBuffInstance(k) then
            removeBuff[#removeBuff + 1] = k
        end
    end

    for i = 1, #removeBuff do
        local k = removeBuff[i]
        print("NetworkBuff.syncBuffDic.OnValueChange removeBuff:", k)
        buffDic[k]:OnRemove()
        buffDic[k] = nil
    end

    -- 新增Buff
    local addBuffed = {}
    syncBuffDic:ForEach(function(value, key)
        print("NetworkBuff.syncBuffDic.OnValueChange", value, key)
        local buffID = GetOriginBuffID(key)
        if BuffConfig[buffID] == nil then
            return
        end
        print("NetworkBuff.OnValueChange buffID:", buffID, " value:", value, " key:", key)
        local buffType = BuffConfig[buffID].Type
        print("NetworkBuff.OnValueChange buffType:", buffType, " BuffType.Aircraft:", BuffType.Aircraft)
        if buffDic[key] == nil then
            local BuffTypeInstance = nil
            if buffType == BuffType.Fly then
                BuffTypeInstance = Buff_Fly
            elseif buffType == BuffType.HandInHand then
                BuffTypeInstance = Buff_HandInHand
            elseif buffType == BuffType.PersonInteraction then
                BuffTypeInstance = Buff_PersonInteraction
            elseif buffType == BuffType.Swimming then
                BuffTypeInstance = Swimming
            elseif buffType == BuffType.SpeedUp then
                BuffTypeInstance = Buff_SpeedUp
            elseif buffType == BuffType.Inoperable then
                BuffTypeInstance = Buff_Inoperable
            elseif buffType == BuffType.Translate then
                BuffTypeInstance = Buff_Translate
            elseif buffType == BuffType.Seat then
                BuffTypeInstance = Buff_Seat
            elseif buffType == BuffType.Grab then
                BuffTypeInstance = Buff_Grab
            elseif buffType == BuffType.Flee then
                BuffTypeInstance = Buff_Flee
            elseif buffType == BuffType.Sitout then
                BuffTypeInstance = Buff_Sitout
            elseif buffType == BuffType.FleeCamera then
                BuffTypeInstance = Buff_FleeCamera
            -- SpecificCode
            elseif buffType == BuffType.Aircraft then
                BuffTypeInstance = BuffAircraft
            elseif buffType == BuffType.FlyingPartner then
                BuffTypeInstance = BuffFlyingPartner
            elseif buffType == BuffType.GameEntry then
                BuffTypeInstance = BuffGameEntry
            end
            
            if BuffTypeInstance == nil then
                print("NetworkBuff.OnValueChange 未找到BuffType: " .. tostring(buffType) .. " buffID: " .. tostring(buffID))
                return
            end
            
            buffDic[key] = BuffTypeInstance.New(syncActorID:GetValue(), buffID, key, value)
            table.insert(addBuffed, buffDic[key])
        else
            buffDic[key]:OnDataUpdate(value)
        end
    end)
    for index, value in ipairs(addBuffed) do
        value:OnAdd()
    end
    addBuffed = nil
end

--------------------------------------------------------------------------------
-- Douyin Message
--------------------------------------------------------------------------------

function OnActorLoaded()
    if isDestroy then
        return
    end
    local actor = DouyinActorService.GetActorById(syncActorID:GetValue())
    if actor ~= nil and actor.isLocal then
        for key, value in pairs(buffDic) do
            value:OnActorLoaded(actor)
        end
    end
end

---当NetworkBuff对象网络初始化成功后的回调，所有客户端都会调用，反向向Manager中注册当前网络对象
function OnNetSpawned()
    print("NetworkBuff.OnNetSpawned")
    NetworkBuffManager.OnNetworkBuffSpawned(syncActorID:GetValue(), self)
end

function OnActorRespawn(actor)
    if actor == nil or actor.actorID ~= syncActorID:GetValue() then
        return
    end
    for k, v in pairs(buffDic) do
        if HasBuffInstance(k) then
            v:OnActorRespawn(actor)
        end
    end
end

function OnActorOperationChanged(actor)
    for k, v in pairs(buffDic) do
        if HasBuffInstance(k) then
            v:OnActorOperationChanged(actor)
        end
    end
end

function OnPlayerJoined(douyinPlayer)
    for k, v in pairs(buffDic) do
        if HasBuffInstance(k) then
            v:OnPlayerJoined(douyinPlayer)
        end
    end
end

function OnPlayerLeft(douyinPlayer)
    for k, v in pairs(buffDic) do
        if HasBuffInstance(k) then
            v:OnPlayerLeft(douyinPlayer)
        end
    end
end

function OnControllershipTransferred(prevPlayer, player)
    if prevPlayer ~= nil and prevPlayer.isLocal then
        --print("本地玩家失去控制权限")
        for k, v in pairs(buffDic) do
            if HasBuffInstance(k) then
                v:OnControllershipLost()
            end
        end
    elseif player ~= nil and player.isLocal then
        --print("本地玩家获得控制权限")
        for k, v in pairs(buffDic) do
            if HasBuffInstance(k) then
                v:OnControllershipGain()
            end
        end
    end
end

--------------------------------------------------------------------------------
-- Lua API
--------------------------------------------------------------------------------

function SetActorID(actorID)
    if self:HasOwnership() then
        print("NetworkBuff.SetActorID actorID", actorID)
        syncActorID:SetValue(actorID)
    else
        self:SendMessageToOwner("SetActorID", actorID)
    end
end

--- 添加Buff
---@param buffID number
function AddBuff(buffID, extData)
    if self:HasOwnership() then
        print("NetworkBuff.AddBuff buffID", buffID)

        if BuffConfig == nil then
            print("NetworkBuff.AddBuff BuffConfig is not exist")
            return
        end
        if BuffConfig[buffID] == nil then
            print("NetworkBuff.AddBuff buffID", buffID, " is not exist")
            return
        end
        -- 叠加/互斥规则 - 不同MutexID的Buff可以叠加, 相同MutexID的Buff不能叠加
        local checkMutex = true
        local newBuffMutexID = BuffConfig[buffID].MutexID
        local newBuffPriority = BuffConfig[buffID].Priority
        local removeBuff = {}
        syncBuffDic:ForEach(function(value, key)
            local buffOriginID = GetOriginBuffID(key)
            local buffMutexID = BuffConfig[buffOriginID].MutexID
            local buffPriority = BuffConfig[buffOriginID].Priority
            if newBuffMutexID == buffMutexID then
                -- 优先级规则 - 相同MutexID的Buff，优先级高的Buff会覆盖优先级低的Buff
                if newBuffPriority > buffPriority then
                    removeBuff[#removeBuff + 1] = key
                elseif newBuffPriority == buffPriority then
                    -- TODO: 相同Priority的BUFFER
                    removeBuff[#removeBuff + 1] = key
                else
                    -- 相同优先级的Buff，不允许叠加
                    checkMutex = false
                end
            end
        end)

        if checkMutex == false then
            print("NetworkBuff.AddBuff mutex & priority check failed")
            return
        end
        for i = 1, #removeBuff do
            RemoveBuffInstance(removeBuff[i])
        end
        local uniqueID = NewBuffID(buffID)
        local jsonData = {
            expiredTime = DouyinUtility.GetServerUnixTime() + BuffConfig[buffID].Duration,
            extData = extData,
        }
        syncBuffDic:SetValue(uniqueID, Json.encode(jsonData))
    else
        self:SendMessageToOwner("AddBuff", buffID, extData)
    end
end

--- 移除Buff
---@param buffInstanceID number
function RemoveBuffInstance(buffInstanceID)
    if self:HasOwnership() then
        if syncBuffDic:ContainsKey(buffInstanceID) then
            print("NetworkBuff.RemoveBuffInstance buffInstanceID", buffInstanceID)
            syncBuffDic:Remove(buffInstanceID)
        end
    else
        self:SendMessageToOwner("RemoveBuffInstance", buffInstanceID)
    end
end

--- 移除Buff
---@param buffID number
function RemoveBuff(buffID)
    if self:HasOwnership() then
        local removeKeys = {}
        syncBuffDic:ForEach(function(value, key)
            if GetOriginBuffID(key) == buffID then
                print("NetworkBuff.RemoveBuff buffID", buffID)
                removeKeys[key] = key
            end
        end)
        for key, value in pairs(removeKeys) do
            syncBuffDic:Remove(key)
        end
    else
        self:SendMessageToOwner("RemoveBuff", buffID)
    end
end

--- 检查是否拥有Buff实例
---@param buffInstanceID number
---@return boolean
function HasBuffInstance(buffInstanceID)
    print("NetworkBuff.HasBuffInstance buffInstanceID", buffInstanceID)
    return syncBuffDic:ContainsKey(buffInstanceID)
end

--- 检查是否拥有Buff
---@param buffID number
---@return boolean
function HasBuff(buffID)
    local hasBuff = false
    syncBuffDic:ForEach(function(value, key)
        if GetOriginBuffID(key) == buffID then
            hasBuff = true
        end
    end)
    return hasBuff
end

--- 生成一个唯一的BuffID
---@param buffID number
---@return number
function NewBuffID(buffID)
    local uniqueID = syncActorID:GetValue() * 1000000 + syncBuffID:GetValue() * 1000 + buffID
    syncBuffID:SetValue(syncBuffID:GetValue() + 1)
    print("NetworkBuff.NewBuffID buffID:", buffID, " uniqueID:", uniqueID, " syncBuffID:",
        syncBuffID:GetValue())
    return uniqueID
end

--- 获取原始的BuffID
---@param buffID number
---@return number
function GetOriginBuffID(buffID)
    return buffID % 1000
end

--- 更新Buff数据
---@param buffID number
---@param extData any Buff数据，数据结构须与 此buffID调用AddBuff()传参 保持一致
---@param resetExpiredTime boolean 是否重设过期时间
function UpdateBuffData(buffID, extData, resetExpiredTime)
    if self:HasOwnership() then
        local uniqueID = nil
        syncBuffDic:ForEach(function(value, key)
            if GetOriginBuffID(key) == buffID then
                uniqueID = key
            end
        end)
        if uniqueID == nil then
            print("NetworkBuff.UpdateBuff buff key not found! buffID:", buffID)
            return
        end
        local oldJsonStr = syncBuffDic:GetValue(uniqueID)
        if oldJsonStr == nil or oldJsonStr == "" then
            print("NetworkBuff.UpdateBuff buff value is nil! buffID:", buffID)
            return
        end

        -- 过期时间
        local expiredTime
        if not resetExpiredTime then
            local oldJsonData = Json.decode(oldJsonStr)
            if oldJsonData ~= nil then
                expiredTime = oldJsonData.expiredTime
            end
        end
        if expiredTime == nil then
            expiredTime = DouyinUtility.GetServerUnixTime() + BuffConfig[buffID].Duration
        end

        -- 更新同步数据
        local jsonData = {
            expiredTime = expiredTime,
            extData = extData
        }
        syncBuffDic:SetValue(uniqueID, Json.encode(jsonData))
    else
        self:SendMessageToOwner("UpdateBuff", buffID, extData)
    end
end 