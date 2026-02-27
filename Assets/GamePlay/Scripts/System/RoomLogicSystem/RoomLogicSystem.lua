RoomLogicSystem = BaseClass:DefineClass("RoomLogicSystem", BaseSystem)

--- 系统初始化
function RoomLogicSystem:__init()
    self.__cname = "RoomLogicSystem"
    print("[" .. self.__cname .. "] 初始化完成")
end

--- 系统销毁
function RoomLogicSystem:__delete()
    print("[" .. self.__cname .. "] 销毁完成")
end

--- 获取当前房间所有玩家的位置
function RoomLogicSystem:GetAllActorPostion()
    print("[" .. self.__cname .. "] 获取当前房间所有玩家的位置")
    local actors = DouyinActorService.GetActors()
    if actors then
        for i = 0, actors.Length - 1 do
            print("--GetActors:playerName=" .. tostring(actors[i].position))
        end
    end
end

--- 动态创建网络对象
---@param objectKey string 对象键名
---@param position UnityEngine.Vector3 位置
---@param rotation UnityEngine.Quaternion 旋转
function RoomLogicSystem:CreateNetworkObject(objectKey, position, rotation)
    local onSpawn = function(gameObject, uid)
        print("网络对象创建成功: " .. uid)
        -- 对创建的网络对象进行初始化
        local networkObject = gameObject:GetDouyinScript("NetworkObject")
        gameObject.name = "纸条一号"
        if networkObject then
            -- 设置网络对象属性
        end
    end
    
    local actor = DouyinActorService.GetLocalActor()
    if actor ~= nil then
        -- 通过NetworkObjectManager创建网络对象
        NetworkObjectManager.Spawn(objectKey, actor.actorID, onSpawn, position, rotation)
    end
end

--- 销毁网络对象
---@param uid string 对象唯一标识
function RoomLogicSystem:DestroyNetworkObject(uid)
    NetworkObjectManager.Despawn(uid)
end



    