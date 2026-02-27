---@end
--------------------------------------------------------------------------------
-- Copyright (c) 2023 - 2024, yangpan.1985@bytedance.com
-- All rights reserved.
-- Use, modification and distribution are subject to the "MIT License"
--------------------------------------------------------------------------------
-- 单例，管理世界扩展Actor属性
--------------------------------------------------------------------------------
local _networkBuffs = {}

--------------------------------------------------------------------------------
-- Unity Mono Message
--------------------------------------------------------------------------------
function Awake()
    if _G["NetworkBuffManager"] ~= nil then
        if self.gameObject ~= nil then
            UnityEngine.Object.Destroy(self.gameObject)
        end
        return
    end
    _G["NetworkBuffManager"] = self.script
end

--------------------------------------------------------------------------------
-- Douyin Message
--------------------------------------------------------------------------------
function OnActorSpawned(actor)
    if actor == nil or not actor.isLocal then
        return
    end
    if _networkBuffs[actor.actorID] ~= nil then
        print("NetworkBuffManager.OnActorSpawned", actor.actorID, "is already spawned")
        return
    end
    print("NetworkBuffManager.OnActorSpawned actorID", actor.actorID)
    local actorID = actor.actorID
    CS.DouyinObjectService.NetSpawn("NetworkBuff", function(go, id)
        if go == nil then
            setTimeout(function()
                OnActorSpawned(DouyinActorService.GetActorById(actorID))
            end, 500)
            return
        end
        local buffScript = go:GetDouyinScript("NetworkBuff")
        buffScript.script.syncActorID:SetValue(actorID)
    end)
end

function OnActorDespawned(actor)
    if not actor.isLocal then
        return
    end
    if _networkBuffs[actor.actorID] == nil then
        print("NetworkBuffManager.OnActorDespawned", actor.actorID, "is not exist")
        return
    end
    print("NetworkBuffManager.OnActorDespawned actorID", actor.actorID)
    CS.DouyinObjectService.NetDestroy(_networkBuffs[actor.actorID].gameObject)
end

--------------------------------------------------------------------------------
-- NetworkBuff Callback
--------------------------------------------------------------------------------

-- 网络对孵化回调
function OnNetworkBuffSpawned(actorID, networkBuff)
    print("NetworkBuffManager.OnNetworkBuffSpawned actorID", actorID)
    if actorID == 0 then
        return
    end
    if _networkBuffs[actorID] ~= nil then
        print("NetworkBuffManager.OnNetworkBuffSpawned", actorID, "is already spawned")
    end
    _networkBuffs[actorID] = networkBuff
end

-- 网络对变更回调
function OnNetworkBuffChanged(actorID, prevActorID, networkBuff)
    print("NetworkBuffManager.OnNetworkBuffChanged actorID", actorID, " prevActorID", prevActorID)
    if prevActorID ~= 0 then
        _networkBuffs[prevActorID] = nil
    end

    if actorID ~= 0 then
        _networkBuffs[actorID] = networkBuff
    end
end

-- 网络对销毁回调
function OnNetworkBuffDestroy(actorID)
    print("NetworkBuffManager.OnNetworkBuffDestroy actorID", actorID)
    if actorID ~= 0 then
        _networkBuffs[actorID] = nil
    end
end

--------------------------------------------------------------------------------
-- Lua API 增删改相关接口只允许Owner调用，需要判Owner
--------------------------------------------------------------------------------

---comment添加Buff
---@param actorID any
---@param buffID any BuffType的索引
---@param extData any extData同步所需要的数据，没有不传参
function AddBuff(actorID, buffID, extData)
    print("NetworkBuffManager.AddBuff actorID", actorID, buffID, extData)
    if _networkBuffs[actorID] == nil then
        print("NetworkBuffManager.AddBuff actorID", actorID, "is not exist")
        return
    end
    _networkBuffs[actorID].script.AddBuff(buffID, extData)
end

--- 移除Buff
---@param buffInstanceID number
function RemoveBuffInstance(actorID, buffInstanceID)
    if _networkBuffs[actorID] == nil then
        print("NetworkBuffManager.RemoveBuffInstance actorID", actorID, "is not exist")
        return
    end
    print("NetworkBuffManager.RemoveBuffInstance actorID", actorID, buffInstanceID)
    _networkBuffs[actorID].script.RemoveBuffInstance(buffInstanceID)
end

--- 移除Buff  注：此接口会把所有BuffID都给移除
function RemoveBuff(actorID, buffID)
    if _networkBuffs[actorID] == nil then
        print("NetworkBuffManager.RemoveBuff actorID", actorID, "is not exist")
        return
    end
    print("NetworkBuffManager.RemoveBuff actorID", actorID, buffID)
    _networkBuffs[actorID].script.RemoveBuff(buffID)
end

function HasBuff(actorID, buffID)
    if _networkBuffs[actorID] == nil then
        print("NetworkBuffManager.HasBuff actorID", actorID, "is not exist")
        return false
    end
    return _networkBuffs[actorID].script.HasBuff(buffID)
end

---新增：获取当前房间内持有该Buff的人数
function GetBuffNumber(buffID)
    local number = 0
    for key, value in pairs(_networkBuffs) do
        local has = value.script.HasBuff(buffID)
        if has then
            number = number + 1
        end
    end
    return number
end

---新增：获取当前房间内持有该Buff的所有火人及动态数据
function GetBuffActorsData(buffID)
    local actorData = {}
    for key, value in pairs(_networkBuffs) do
        local script = value.script
        local has = script.HasBuff(buffID)
        if has then
            script.syncBuffDic:ForEach(function(value, key)
                if script.GetOriginBuffID(key) == buffID then
                    -- value 已经是 JSON 字符串（因为存储时做了 Json.encode），直接返回，不要再次编码
                    actorData[script.syncActorID:GetValue()] = value
                end
            end)
        end
    end
    return actorData
end

--- 更新Buff数据
---@param actorID number
---@param buffID number
---@param extData any Buff数据，数据结构须与 此buffID调用AddBuff()传参 保持一致
---@param resetExpiredTime boolean 是否重设过期时间
function UpdateBuffData(actorID, buffID, extData, resetExpiredTime)
    if _networkBuffs[actorID] == nil then
        print("NetworkBuffManager.UpdateBuffData actorID", actorID, "is not exist")
        return
    end
    _networkBuffs[actorID].script.UpdateBuffData(buffID, extData, resetExpiredTime)
end
