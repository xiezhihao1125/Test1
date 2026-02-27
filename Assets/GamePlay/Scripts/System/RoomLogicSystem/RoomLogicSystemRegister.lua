
-- 持有系统实例，避免重复创建
local roomLogicSystem = nil

function Awake()
    print("[RoomLogicSystemRegister] Awake")

    if roomLogicSystem ~= nil then
        -- 确保UI系统只被创建一次，实现单例模式
        return
    end

    -- 创建系统实例
    roomLogicSystem = RoomLogicSystem.New()

    -- 注册到 IOC 容器，外部可通过 GetSys("RoomLogicSystem") 获取
    IOCContainer:Register("RoomLogicSystem", roomLogicSystem)

    pp = 10;
end

function Update()
    -- 1.如果 RoomLogicSystemRegister 里有 Update 方法，可以转发：
    if CS.UnityEngine.Input.GetKeyDown("1") then
        local roomLogicSystem = GetSys("RoomLogicSystem")
        if roomLogicSystem ~= nil then
            roomLogicSystem:GetAllActorPostion(123)
        end
    end

    -- 2. 实例化网络对象 并设置位置和旋转：
    if CS.UnityEngine.Input.GetKeyDown("5") then
        local roomLogicSystem = GetSys("RoomLogicSystem")
        if roomLogicSystem ~= nil then
            local position = CS.UnityEngine.Vector3(0, 0, 3)
            local rotation = CS.UnityEngine.Quaternion.identity
            roomLogicSystem:CreateNetworkObject("纸条", position, rotation)
        end
    end
end

function OnDestroy()
    print("[RoomLogicSystemRegister] OnDestroy")

    if roomLogicSystem ~= nil then
        -- 从 IOC 中移除
        IOCContainer:RemoveSystem("RoomLogicSystem")

        -- 调用 BaseClass 的 Delete，触发 __delete
        if roomLogicSystem.Delete then
            roomLogicSystem:Delete()
        end

        roomLogicSystem = nil
    end
end
