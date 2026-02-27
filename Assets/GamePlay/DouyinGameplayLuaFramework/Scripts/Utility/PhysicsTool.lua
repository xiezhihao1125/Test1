local Physics = UnityEngine.Physics
local Vector3 = UnityEngine.Vector3

function UnityRaycast(origin, direction, checkNum, checkDistance, checkLayers)
    if checkNum == nil or checkNum < 0 then
        checkNum = 1
    end
    if checkDistance == nil or checkDistance < 0 then
        checkDistance = math.maxinteger
    end
    if checkLayers == nil or checkLayers < 0 then
        checkLayers = -1
    end

    local results = CS.System.Array.CreateInstance(typeof(UnityEngine.RaycastHit), checkNum)
    local resultsNum = UnityEngine.Physics.RaycastNonAlloc(origin, direction, results, checkDistance, checkLayers,
        UnityEngine.QueryTriggerInteraction.Ignore)

    if resultsNum < 1 then
        return false, nil
    end

    if resultsNum == 1 then
        return true, results[0]
    end

    local minDistance = math.maxinteger
    local nearest = nil
    for i = 0, resultsNum - 1 do
        local distance = UnityEngine.Vector3.Distance(origin, results[i].transform.position)
        if minDistance > distance then
            minDistance = distance
            nearest = results[i]
        end
    end
    return true, nearest
end

function RayCast(originObj, direction, distance)
    local castHit = Physics.RaycastAll(originObj.transform.position, direction, distance)
end

function RayAllObj(position, direction, distance)
    local layer = ~((1 << 31) | (1 << 6))
    local castHit = Physics.RaycastAll(position, direction, distance, layer)
    if castHit.Length == 0 then
        return nil
    end
    return castHit
end

local CastHitNonAlloc = nil
function RayAllObjNonAlloc(position, direction, distance)
    if CastHitNonAlloc == nil then
        local arrayType = typeof(CS.UnityEngine.RaycastHit)
        CastHitNonAlloc = CS.System.Array.CreateInstance(arrayType, 1)
    end
    local layer = ~((1 << 31) | (1 << 6))
    local count = Physics.RaycastNonAlloc(position, direction, CastHitNonAlloc, distance, layer)
    if count == 0 then
        return nil
    end
    return CastHitNonAlloc[0]
end

--添加碰撞体组件，参数列表(目标物体，碰撞体类型)
function Add_Obj_Collider(targetObj, colliderType)
    if targetObj == nil then
    end
    local colliderCompo = Force_Add_Component(targetObj, colliderType)
    return colliderCompo
end

--设置碰撞体信息
function Edit_Obj_Collider(targetObjCompo, centerPos, x, y, z)
    targetObjCompo.size = Vector3(x, y, z)
    targetObjCompo.center = centerPos
end
