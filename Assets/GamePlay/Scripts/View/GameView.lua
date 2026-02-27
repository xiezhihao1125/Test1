--用途：场景效果切换（envGo / envCreateGo / envShowGo / envCameraGo）
---@var envGo:UnityEngine.GameObject[]
---@var envCreateGo:UnityEngine.GameObject[]
---@var envShowGo:UnityEngine.GameObject[]
---@var envCameraGo:UnityEngine.GameObject[]
---@end

local environmentController = nil -- 场景环境控制组件
local envConfigGo = nil        -- 环境配置节点
local ENV_CHANGE_DURATION = 0.5

-- 场景装饰物管理
local decorationPositions = {}  -- 所有装饰物位置列表（类似 coinPositions）
local spawnedDecorationIndices = {}  -- 已生成的装饰物位置索引记录（类似 spawnedCoinIndices）
local cachedEnvIndex = nil  -- 缓存的环境索引，避免每帧都调用 ResolveEnvironmentIndex
local decorationOriginalParents = {}  -- 保存装饰物的原始父物体 {gameObject = parentTransform}
local DEFAULT_DECORATION_SPAWN_INTERVAL = 200  -- 默认装饰物间隔
local levelDecorationIntervals = {
    [2] = 90,
    [3] = 30,
    [4] = 10,
    [5] = 10
}
local DECORATION_VISIBILITY = 50  -- 装饰物可见范围（米，与金币一致）
local DECORATION_RELEASE_FACTOR = 2.5 -- 装饰物生存时间 = 生成间隔 * 2.5
local decorationPools = {}  -- 每个关卡的装饰物对象池
local decorationSpawnRecords = {} -- { {go=, levelIndex=, expireTime=} }
local currentBGMKey = nil


local function EnsureEnvironmentController()
    if environmentController then return environmentController end
    local targetGo = envConfigGo or CS.UnityEngine.GameObject.Find("Envconfig")
    if not targetGo then return nil end
    local component = targetGo:GetComponent(typeof(CS.DouyinSceneEnvironment))
    if not component then return nil end
    envConfigGo = targetGo
    environmentController = component
    return environmentController
end

local function ResolveEnvironmentIndex()
    local gameLogicSystem = GetSys("GameLogicSystem")
    local index = 1
    if gameLogicSystem then
        local candidate = tonumber(gameLogicSystem:GetCurrentLevelEnvironmentIndex())
        if candidate and candidate >= 1 then index = candidate end
    end
    return index
end

local function ResolveBGMKey(levelIndex)
    if levelIndex == nil then
        return nil
    end
    if levelIndex <= 0 then
        return "sfx_getcoin_lobby"
    end
    return string.format("sfx_getcoin_level%s", tostring(levelIndex))
end

local function PlayLevelBGM(levelIndex)
    local key = ResolveBGMKey(levelIndex or 0)
    if not key or currentBGMKey == key then return end
    local audioSystem = GetSys("AudioSystem")
    if audioSystem and audioSystem.PlayBGM then
        audioSystem:PlayBGM(key, true)
        currentBGMKey = key
    elseif AudioSystem then
        AudioSystem.pendingBGMKey = key
        AudioSystem.pendingBGMLoop = true
    end
end

-- 清理动态生成的装饰物
local function GetDecorationLifetimeSeconds(levelIndex)
    local interval = levelDecorationIntervals[levelIndex] or DEFAULT_DECORATION_SPAWN_INTERVAL
    if interval <= 0 then
        interval = DEFAULT_DECORATION_SPAWN_INTERVAL
    end
    return interval * DECORATION_RELEASE_FACTOR
end

local function ReleaseDecorationInstance(go, levelIndex)
    if not go then return end
    local pool = decorationPools[levelIndex]
    if pool and pool.release then
        pool:release(go)
    else
        CS.UnityEngine.Object.Destroy(go)
    end
end

local function CleanupSpawnedDecorations()
    for _, record in ipairs(decorationSpawnRecords) do
        if record and record.go then
            ReleaseDecorationInstance(record.go, record.levelIndex or 0)
        end
    end
    decorationSpawnRecords = {}
    decorationPositions = {}
    spawnedDecorationIndices = {}
end

local function GetDecorationPool(levelIndex)
    if decorationPools[levelIndex] then return decorationPools[levelIndex] end
    if not envCreateGo or not envCreateGo.Length or levelIndex < 0 or levelIndex >= envCreateGo.Length then return nil end
    local prefab = envCreateGo[levelIndex]
    if not prefab then return nil end
    local GameObjectPool = GetUtil("GameObjectPool")
    if not GameObjectPool then return nil end
    prefab:SetActive(false)
    local pool = GameObjectPool.Create(prefab, nil, 30)
    decorationPools[levelIndex] = pool
    return pool
end

local function UpdateDecorationLifetimes()
    if #decorationSpawnRecords == 0 then
        return
    end
    local currentTime = CS.UnityEngine.Time.time
    for i = #decorationSpawnRecords, 1, -1 do
        local record = decorationSpawnRecords[i]
        if not record or not record.go or currentTime >= record.expireTime then
            if record and record.go then
                ReleaseDecorationInstance(record.go, record.levelIndex or 0)
            end
            table.remove(decorationSpawnRecords, i)
        end
    end
end

local function CalculateDecorationPositions(levelIndex)
    decorationPositions = {}
    spawnedDecorationIndices = {}
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then
        return
    end
    
    local startPos = nil
    local endPos = nil
    local startTrans = gameLogicSystem:GetStartPoint()
    if startTrans then startPos = startTrans.position end
    local endTrans = gameLogicSystem:GetEndPoint()
    if endTrans then endPos = endTrans.position end
    
    if not startPos or not endPos then
        local actor = CS.DouyinActorService.GetLocalActor()
        if actor and actor.gameObject and actor.gameObject.transform then
            startPos = actor.gameObject.transform.position
            endPos = CS.UnityEngine.Vector3(startPos.x, startPos.y, startPos.z + 1000)
        else
            return
        end
    end
    
    if not startPos or not endPos then return end
    local totalDistance = CS.UnityEngine.Vector3.Distance(startPos, endPos)
    if totalDistance <= 0 then return end
    
    local interval = levelDecorationIntervals[levelIndex] or DEFAULT_DECORATION_SPAWN_INTERVAL
    if interval <= 0 then interval = DEFAULT_DECORATION_SPAWN_INTERVAL end
    local decorationCount = math.floor(totalDistance / interval)
    
    for i = 0, decorationCount do
        local t = totalDistance > 0 and (i * interval / totalDistance) or 0
        table.insert(decorationPositions, CS.UnityEngine.Vector3.Lerp(startPos, endPos, t))
    end
end

-- 管理场景装饰物的显示/隐藏
-- 进入关卡时：显示当前关卡对应的所有资源（envGo、envCreateGo、envShowGo、envCameraGo）
-- 退出关卡时：隐藏所有资源
-- envGo 优先于其他关卡特效与场景的逻辑
local function ManageLevelDecorations(levelIndex)
    -- ========== 退出关卡：先隐藏所有资源 ==========
    
    -- 隐藏所有 envGo 装饰物（优先处理）
    if envGo and envGo.Length then
        for i = 0, envGo.Length - 1 do
            local go = envGo[i]
            if go then
                go:SetActive(false)
            end
        end
    end
    
    -- 隐藏所有 envShowGo 装饰物，并还原父物体
    if envShowGo and envShowGo.Length then
        for i = 0, envShowGo.Length - 1 do
            local go = envShowGo[i]
            if go then
                if decorationOriginalParents[go] then
                    go.transform:SetParent(decorationOriginalParents[go])
                end
                go:SetActive(false)
            end
        end
    end

    -- 隐藏所有 envCameraGo 装饰物，并还原父物体
    if envCameraGo and envCameraGo.Length then
        for i = 0, envCameraGo.Length - 1 do
            local go = envCameraGo[i]
            if go then
                if decorationOriginalParents[go] then
                    go.transform:SetParent(decorationOriginalParents[go])
                end
                go:SetActive(false)
            end
        end
    end

    -- 清理所有动态生成的装饰物（envCreateGo 生成的）
    CleanupSpawnedDecorations()
    if envCreateGo and envCreateGo.Length then
        for i = 0, envCreateGo.Length - 1 do
            local go = envCreateGo[i]
            if go then
                go:SetActive(false)
            end
        end
    end

    -- ========== 进入关卡：显示当前关卡对应的资源 ==========
    
    -- 播放对应关卡背景音乐
    PlayLevelBGM(levelIndex)

    -- 检查数组边界
    local checkIndex = levelIndex
    if checkIndex < 0 then
        checkIndex = 0
    end

    -- 处理 envGo：必显示的，优先于其他关卡特效与场景的逻辑
    -- 先设置为火人子对象，然后再把自身父对象置空作为根对象
    if envGo and envGo.Length and checkIndex < envGo.Length then
        local envGoItem = envGo[checkIndex]
        if envGoItem then
            if checkIndex == 0 then
                envGoItem:SetActive(true)
                return
            end
            if not decorationOriginalParents[envGoItem] then
                decorationOriginalParents[envGoItem] = envGoItem.transform.parent
            end
            
            local actor = CS.DouyinActorService.GetLocalActor()
            if actor and actor.gameObject and actor.gameObject.transform then
                envGoItem.transform:SetParent(actor.gameObject.transform, false)
                envGoItem.transform.localPosition = CS.UnityEngine.Vector3.zero
                envGoItem.transform:SetParent(nil)
                envGoItem:SetActive(true)
            end
        end
    end

    -- 处理 envCreateGo：需要动态生成的，如果配置了则开始生成过程
    if envCreateGo and envCreateGo.Length and checkIndex < envCreateGo.Length then
        local createGo = envCreateGo[checkIndex]
        if createGo then
            createGo:SetActive(false)
            CalculateDecorationPositions(levelIndex)
        end
    end

    -- 处理 envShowGo：只显示的，如果配置了则显示
    if envShowGo and envShowGo.Length and checkIndex < envShowGo.Length then
        local showGo = envShowGo[checkIndex]
        if showGo then showGo:SetActive(true) end
    end

    -- 处理 envCameraGo：生成到火人下边作为子对象，如果配置了则显示
    if envCameraGo and envCameraGo.Length and checkIndex < envCameraGo.Length then
        local cameraGo = envCameraGo[checkIndex]
        if cameraGo then
            if not decorationOriginalParents[cameraGo] then
                decorationOriginalParents[cameraGo] = cameraGo.transform.parent
            end
            
            local actor = CS.DouyinActorService.GetLocalActor()
            if actor and actor.gameObject and actor.gameObject.transform then
                cameraGo.transform:SetParent(actor.gameObject.transform, false)
                cameraGo.transform.localPosition = CS.UnityEngine.Vector3.zero
                cameraGo:SetActive(true)
            end
        end
    end
end

local function ChangeEnvironment(envIndex)
    CleanupSpawnedDecorations()
    local controller = EnsureEnvironmentController()
    if not controller then return end
    cachedEnvIndex = envIndex
    ManageLevelDecorations(envIndex)
    controller:Change(envIndex or 0, ENV_CHANGE_DURATION)
end

-- 动态生成装饰物（用于需要动态生成的关卡）
local function SpawnDecorationAtPosition(position, levelIndex)
    if not envCreateGo or not envCreateGo.Length then
        return nil
    end

    local checkIndex = levelIndex
    if checkIndex < 0 then
        checkIndex = 0
    end

    if checkIndex >= envCreateGo.Length then
        return nil
    end

    local prefab = envCreateGo[checkIndex]
    if not prefab then return nil end

    local decoration = nil
    local pool = GetDecorationPool(checkIndex)
    if pool then
        decoration = pool:get()
    else
        decoration = CS.UnityEngine.GameObject.Instantiate(prefab)
    end
    if decoration then
        decoration.transform.position = position
        decoration:SetActive(true)
        local lifeTime = GetDecorationLifetimeSeconds(checkIndex)
        table.insert(decorationSpawnRecords, {
            go = decoration,
            levelIndex = checkIndex,
            expireTime = CS.UnityEngine.Time.time + lifeTime
        })
    end

    return decoration
end

local function UpdateDynamicDecorations()
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then
        return
    end
    if cachedEnvIndex == nil then cachedEnvIndex = ResolveEnvironmentIndex() end
    local checkIndex = cachedEnvIndex < 0 and 0 or cachedEnvIndex
    if not envCreateGo or not envCreateGo.Length or checkIndex >= envCreateGo.Length then return end
   
    local createGo = envCreateGo[checkIndex]
    if not createGo then return end
    if #decorationPositions == 0 then
        CalculateDecorationPositions(cachedEnvIndex)
        if #decorationPositions == 0 then return end
    end
    local actor = CS.DouyinActorService.GetLocalActor()
    if not actor or not actor.gameObject or not actor.gameObject.transform then return end

    local actorPos = actor.position

    for index, decorationPos in ipairs(decorationPositions) do
        if not spawnedDecorationIndices[index] then
            local distance = CS.UnityEngine.Vector3.Distance(actorPos, decorationPos)
            if distance <= DECORATION_VISIBILITY then
                local decoration = SpawnDecorationAtPosition(decorationPos, cachedEnvIndex)
                if decoration then
                    spawnedDecorationIndices[index] = true
                end
            end
        end
    end

    UpdateDecorationLifetimes()
end
 
-- ==================== Unity 生命周期 ====================

function Start()
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem ~= nil then
        eventSystem:On("GameStatusChangeEvent", OnGameStatusChange)
    end
    OnGameStatusChange(false)
end

function Update()
    if cachedEnvIndex == 0 then 
        return 
    end
    UpdateDynamicDecorations()
end

function OnDestroy()
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem ~= nil then
        eventSystem:Off("GameStatusChangeEvent", OnGameStatusChange)
    end
    environmentController = nil
    CleanupSpawnedDecorations()
end

function OnGameStatusChange(eventName, isInGame)
    if isInGame then
        ChangeEnvironment(ResolveEnvironmentIndex())
    else
        ChangeEnvironment(0)
    end
end