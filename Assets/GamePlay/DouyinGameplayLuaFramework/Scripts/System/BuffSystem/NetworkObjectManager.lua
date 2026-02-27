--------------------------------------------------------------------------------
-- 单例，全局对象池存储，主要用于管理游戏中动态创建的网络对象
-- 1. 房主支持动态创建/销毁/修改/查询网络对象
-- 2. 非房主支持创建/销毁/修改/查询网络对象
-- 3. 房主切换的时候，可以正常交接到新房主
-- 4. [TODO]创建者退出的时候销毁自己创建的对象
--------------------------------------------------------------------------------
local networkObjects = {}
--------------------------------------------------------------------------------
-- Unity Mono Message
--------------------------------------------------------------------------------
function Awake()
    if _G["NetworkObjectManager"] ~= nil then
        if self.gameObject ~= nil then
            UnityEngine.Object.Destroy(self.gameObject)
        end
        return
    end
    _G["NetworkObjectManager"] = self.script
end

--------------------------------------------------------------------------------
-- Douyinspace Network Message
--------------------------------------------------------------------------------

-- function OnActorDespawned(actor)
--     if actor == nil then
--         return
--     end
--     -- 本地玩家正常退出会断开服务器通讯，Owner去销毁
--     if self:HasOwnership() then
--         DespawnAllBind(actor.actorID, true)
--     end
-- end

--------------------------------------------------------------------------------
-- Public Method
--------------------------------------------------------------------------------

-- 孵化网络对象
function Spawn(objectKey, bindActorID, action, position, rotation)
    print("NetworkObjectManager.Spawn", objectKey, position, rotation)
    local onSpawn = function(go, id)
        print("NetworkObjectManager.Spawn.onSpawn", go, id)
        local networkScript = go:GetDouyinScript("NetworkObject")
        if bindActorID == nil or networkScript == nil then
            return
        end
        if bindActorID ~= nil then
            networkScript.script.syncActorID:SetValue(bindActorID)
        end
        if action ~= nil then
            action(go, id)
        end
    end
    if position ~= nil and rotation ~= nil then
        return CS.DouyinObjectService.NetSpawn(objectKey, position, rotation, onSpawn)
    elseif position ~= nil then
        return CS.DouyinObjectService.NetSpawn(objectKey, position, onSpawn)
    else
        return CS.DouyinObjectService.NetSpawn(objectKey, onSpawn)
    end
end

-- owner销毁网络对象
function Despawn(uid)
    print("NetworkObjectManager.Despawn ", uid)
    local object = networkObjects[uid]
    if object == nil then
        print("NetworkObjectManager.Despawn ", uid, " isn't exit")
        return
    end
    if object:HasOwnership() then
        CS.DouyinObjectService.NetDestroy(object.gameObject)
    else
        -- TODO: 丢包的异常处理
        self:SendMessageToTarget("DespawnImp", object:GetOwner(), uid)
    end
end

-- 直接销毁网络对象
function DespawnImp(uid)
    print("NetworkObjectManager.DespawnImp ", uid)
    local object = networkObjects[uid]
    if object == nil then
        print("NetworkObjectManager.DespawnImp ", uid, " isn't exit")
        return
    end
    CS.DouyinObjectService.NetDestroy(object.gameObject, true)
end

-- 销毁所有网络对象
function DespawnAll(isOwner)
    local networkObjectAllKey = {}
    for k, v in pairs(networkObjects) do
        table.insert(networkObjectAllKey, k)
    end
    ---不使用networkObjectAllKey循环，避免迭代器报错
    for index, value in ipairs(networkObjectAllKey) do
        if isOwner then
            Despawn(value)
        else
            DespawnImp(value)
        end
    end
    networkObjects = {}
end

-- 销毁绑定Actor网络对象
function DespawnAllBind(actorID, isOwner)
    local networkObjectAllKey = {}
    for k, v in pairs(networkObjects) do
        local bindActorID = v.script.syncActorID:GetValue()
        if bindActorID == actorID then
            table.insert(networkObjectAllKey, k)
        end
    end
    ---不使用networkObjectAllKey循环，避免迭代器报错
    for index, value in ipairs(networkObjectAllKey) do
        if isOwner then
            DespawnImp(value)
        else
            Despawn(value)
        end
    end
end

-- 网络对象孵化回调
function OnNetworkObjectSpawned(douyinScript)
    print("NetworkObjectManager.OnNetworkObjectSpawned", douyinScript.douyinObject.UID)
    if networkObjects[douyinScript.douyinObject.UID] ~= nil then
        print("NetworkObjectManager.OnNetworkObjectSpawned ", douyinScript.douyinObject.UID, " is exit")
        return
    end
    networkObjects[douyinScript.douyinObject.UID] = douyinScript
    print("??NetworkObjectManager.OnNetworkObjectSpawned1", tprint(networkObjects))
end

-- 网络对象销毁回调
function OnNetworkObjectDestroy(uid)
    print("NetworkObjectManager.OnNetworkObjectDestroy", uid)
    if networkObjects[uid] == nil then
        print("NetworkObjectManager.OnNetworkObjectSpawned ", uid, " isn't exit")
        return
    end
    networkObjects[uid] = nil
end

-- 通过UID查询网络对象
function GetNetworkObject(uid)
    return networkObjects[uid]
end

-- 获取所有的网络对象
function GetNetworkObjects()
    return networkObjects
end
