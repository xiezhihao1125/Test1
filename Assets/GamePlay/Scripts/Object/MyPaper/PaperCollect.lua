
function Test()
    print("拾取了道具")

    local roomLogicSystem = GetSys("RoomLogicSystem")
    if roomLogicSystem ~= nil then
        local position = CS.UnityEngine.Vector3(0, 0, 3)
        local rotation = CS.UnityEngine.Quaternion.identity
        roomLogicSystem:DestroyNetworkObject("纸条")
    end
end
