--[[
金币和奖杯创建器：CoinCreator
用途：管理局内金币和奖杯的生成、收集、奖励发放

核心职责：
1. 管理金币和奖杯的生成位置计算
2. 管理金币和奖杯的实例化和对象池
3. 处理金币收集和奖励计算
4. 处理奖杯奖励发放
]]

--外部配置
---@var CoinGoPrefab:UnityEngine.GameObject 金币预制体
---@var TrophyGoPrefab:UnityEngine.GameObject 奖杯预制体
---@var PickupEffectPrefab:UnityEngine.GameObject 拾取特效预制体
---end

-- ==================== 常量定义模块 ====================

local DEFAULT_COIN_GAP_DISTANCE = 0.5
local DEFAULT_COIN_VISIBILITY = 50
local DEFAULT_COIN_HEIGHT_OFFSET = 0.2
local DEFAULT_MIN_COIN_REWARD = 1
local DEFAULT_MAX_COIN_REWARD = 1

-- ==================== 系统状态变量模块 ====================

-- 金币生成配置
local coinGapDistance = DEFAULT_COIN_GAP_DISTANCE
local coinVisibility = DEFAULT_COIN_VISIBILITY
local coinHeightOffset = DEFAULT_COIN_HEIGHT_OFFSET
local minCoinReward = DEFAULT_MIN_COIN_REWARD
local maxCoinReward = DEFAULT_MAX_COIN_REWARD

-- 金币位置和生成状态
local coinPositions = {}          -- 所有金币位置列表
local spawnedCoinIndices = {}     -- 已生成的金币索引记录
local spawnedItemObjects = {}     -- 已生成的金币/奖杯实例，用于清理

-- 对象池
local coinPool = nil              -- 金币对象池
local pickupEffectPool = nil      -- 金币/奖杯共享特效对象池

-- 奖励相关
local coinRewardPerMeter = 0      -- 每米基础金币奖励
local rewardedDistanceMeters = 0  -- 已经结算过奖励的距离（米）
local totalCoinReward = 0         -- 本局总金币奖励
local lastCoinRewardAmount = 0    -- 上次结算的金币数量

-- 关卡奖励
local levelRewardPending = nil    -- 待发放的关卡奖励

-- ==================== 对象池管理模块 ====================

--- 追踪已生成的对象
--- @param go UnityEngine.GameObject 游戏对象
local function TrackSpawnedObject(go)
    if not go then return end
    table.insert(spawnedItemObjects, go)
end

--- 重置金币脚本状态
--- @param go UnityEngine.GameObject 金币对象
local function ResetCoinScript(go)
    if not go or go:IsNull() then return end
    local wrapper = go:GetDouyinScript("GameCoin")
    if wrapper then
        wrapper.script:ResetState()
    end
end

--- 初始化GameObject（重置父对象和激活状态）
--- @param go UnityEngine.GameObject 游戏对象
local function InitializeGameObject(go)
    if not go or go:IsNull() then return end
        go.transform:SetParent(nil, false)
        go:SetActive(true)
end

--- 获取金币实例（从对象池或实例化）
--- @return UnityEngine.GameObject|nil 金币对象
local function AcquireCoinInstance()
    if not CoinGoPrefab then
        return nil
    end
    local coinGo = coinPool and coinPool:get() or CS.UnityEngine.GameObject.Instantiate(CoinGoPrefab)
    if not coinGo or coinGo:IsNull() then return nil end
    ResetCoinScript(coinGo)
    InitializeGameObject(coinGo)
    return coinGo
end

--- 获取奖杯实例（直接实例化）
--- @return UnityEngine.GameObject|nil 奖杯对象
local function AcquireTrophyInstance()
    if not TrophyGoPrefab then
        return nil
    end
    local trophyGo = CS.UnityEngine.GameObject.Instantiate(TrophyGoPrefab)
    if not trophyGo or trophyGo:IsNull() then return nil end
    InitializeGameObject(trophyGo)
    return trophyGo
end

--- 释放金币到对象池
--- @param go UnityEngine.GameObject 金币对象
local function ReleaseToPool(go)
    if not go or go:IsNull() then return end
    if coinPool then
        coinPool:release(go)
    else
        CS.UnityEngine.Object.Destroy(go)
    end
end

local function ReleaseEffectInstance(effectGo)
    if not effectGo or effectGo:IsNull() then
        return
    end
    if effectGo.transform then
        effectGo.transform:SetParent(nil, false)
    end
    if pickupEffectPool then
        pickupEffectPool:release(effectGo)
    else
        CS.UnityEngine.Object.Destroy(effectGo)
    end
end

-- ==================== 金币生成模块 ====================

--- 在指定位置生成物品（金币或奖杯）
--- @param index number 位置索引
--- @param coinPos Vector3 位置坐标
--- @param isLastIndex boolean 是否为最后一个位置（生成奖杯）
--- @return boolean 是否生成成功
local function SpawnItemAtPosition(index, coinPos, isLastIndex)
    if spawnedCoinIndices[index] then return false end
    if isLastIndex and TrophyGoPrefab then
        local trophyGo = AcquireTrophyInstance()
        if trophyGo then
            trophyGo.transform.position = coinPos
            -- 奖杯不追踪，由 GameTrophy 脚本自己处理销毁
            spawnedCoinIndices[index] = true
            return true
        end
    elseif CoinGoPrefab then
        local coinGo = AcquireCoinInstance()
        if coinGo then
            coinGo.transform.position = coinPos
            TrackSpawnedObject(coinGo)
            spawnedCoinIndices[index] = true
            return true
        end
    end
    return false
end

--- 在可见范围内生成金币和奖杯
--- @param actorPos Vector3 玩家位置
--- @param skipFirst boolean 是否跳过第一个位置
--- @return number 生成的金币数量
function SpawnVisibleCoins(actorPos, skipFirst)
    if #coinPositions == 0 then return 0 end
    local spawnedCount = 0
    local lastIndex = #coinPositions
    
    for index, coinPos in ipairs(coinPositions) do
        if skipFirst and index == 1 then
            spawnedCoinIndices[index] = true
        elseif not spawnedCoinIndices[index] then
            local distance = CS.UnityEngine.Vector3.Distance(actorPos, coinPos)
            if distance <= coinVisibility then
                local isLastIndex = (index == lastIndex)
                if SpawnItemAtPosition(index, coinPos, isLastIndex) then
                    if not isLastIndex then
                        spawnedCount = spawnedCount + 1
                    end
                end
            end
        end
    end
    return spawnedCount
end

-- 计算金币位置
--- @param startPos Vector3 起点位置
--- @param endPos Vector3 终点位置
--- @param flightDistance number 飞行距离
local function CalculateCoinPositions(startPos, endPos, flightDistance)
    coinPositions = {}
    spawnedCoinIndices = {}
    local coinCount = 0
    if coinGapDistance > 0 then
        coinCount = math.floor(flightDistance / coinGapDistance)
    end
    
    for i = 0, coinCount do
        local t = 0
        if flightDistance > 0 then
            t = i * coinGapDistance / flightDistance  -- 归一化进度 (0~1)
        end
        local coinPos = CS.UnityEngine.Vector3.Lerp(startPos, endPos, t)
        -- 提高金币位置
        coinPos.y = coinPos.y + coinHeightOffset
        table.insert(coinPositions, coinPos)
    end
end

--- 清理已生成的所有金币（奖杯由 GameTrophy 脚本自己处理）
function CleanupSpawnedItems()
    for index, obj in ipairs(spawnedItemObjects) do
        if obj and not obj:IsNull() then
            ReleaseToPool(obj)
        end
        spawnedItemObjects[index] = nil
    end
    spawnedItemObjects = {}
end

-- ==================== 奖励处理模块 ====================

local function GrantCoinRewards()
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then
        return
    end
    local amount = totalCoinReward or 0
    totalCoinReward = 0
    lastCoinRewardAmount = amount
    gameLogicSystem:OnCoinRewardUpdated(amount)
    if amount <= 0 then return end
    local bagModel = GetMol("BagModel")
    bagModel:AddCurrency(amount, function(success)
        if not success then
            totalCoinReward = totalCoinReward + amount
            lastCoinRewardAmount = 0
            return
        end
        EventTrackingManager:GetInstance():MoneyFlow("get", amount, "game_reward")
        local rankModel=GetMol("RankingModel")
        if rankModel then rankModel:AddCurrency(amount) end
    end)
end

--- 准备关卡奖励数据
--- @param levelConfig table 关卡配置
function PrepareLevelReward(levelConfig)
    if levelRewardPending then return end
    if not levelConfig or not levelConfig.levelPk then return end

    -- 与 GameTrophy 中保持一致的首次通关判断逻辑：
    -- 只要 levelRewardRecord[levelPk] 没有被标记为 true，就认为是首次通关
    local actorModel = GetMol("ActorModel")
    local isFirstClear = true
    if actorModel and actorModel._data and actorModel._data.levelRewardRecord then
        local record = actorModel._data.levelRewardRecord[levelConfig.levelPk]
        if record == true then
            isFirstClear = false
        else
            isFirstClear = true
        end
    end

    levelRewardPending = {
        levelPk = levelConfig.levelPk,
        rewardFirst = tonumber(levelConfig.rewardQuantity1) or 0,
        rewardRepeat = tonumber(levelConfig.rewardQuantity2) or 0,
        isFirstClear = isFirstClear,
    }
end

-- ==================== 公共接口 ====================

--- 初始化（供外部调用）
function Init()
    local configSystem = GetSys("ConfigSystem")
    local gameModelData = configSystem and configSystem:GetConfigData("GameModelData") or nil
    -- 从 GameModelData 读取配置
    if gameModelData and type(gameModelData) == "table" and gameModelData.GetNumber then
        coinGapDistance = gameModelData:GetNumber("gapDistance", DEFAULT_COIN_GAP_DISTANCE) or DEFAULT_COIN_GAP_DISTANCE
        coinVisibility = gameModelData:GetNumber("coinVisibility", DEFAULT_COIN_VISIBILITY) or DEFAULT_COIN_VISIBILITY
        coinHeightOffset = gameModelData:GetNumber("coinHeightOffset", DEFAULT_COIN_HEIGHT_OFFSET) or DEFAULT_COIN_HEIGHT_OFFSET
        minCoinReward = gameModelData:GetNumber("minCoinQuantity", DEFAULT_MIN_COIN_REWARD) or DEFAULT_MIN_COIN_REWARD
        maxCoinReward = gameModelData:GetNumber("maxCoinQuantity", DEFAULT_MAX_COIN_REWARD) or DEFAULT_MAX_COIN_REWARD
    end
    
    if coinGapDistance <= 0 then coinGapDistance = DEFAULT_COIN_GAP_DISTANCE end
    if coinVisibility <= 0 then coinVisibility = DEFAULT_COIN_VISIBILITY end
    if not coinHeightOffset then coinHeightOffset = DEFAULT_COIN_HEIGHT_OFFSET end
    if not minCoinReward or minCoinReward < 0 then minCoinReward = DEFAULT_MIN_COIN_REWARD end
    if not maxCoinReward or maxCoinReward < minCoinReward then
        maxCoinReward = math.max(minCoinReward, DEFAULT_MAX_COIN_REWARD)
    end
    
    -- 初始化对象池
    local GameObjectPool = GetUtil("GameObjectPool")
    if GameObjectPool and CoinGoPrefab then
        coinPool = GameObjectPool.Create(CoinGoPrefab, nil, 100)
    end
    if GameObjectPool and PickupEffectPrefab then
        pickupEffectPool = GameObjectPool.Create(PickupEffectPrefab, nil, 30)
    end
end

--- 释放（供外部调用）
function Release()
    CleanupSpawnedItems()
    coinPositions = {}
    spawnedCoinIndices = {}
    
    -- 清理对象池
    if coinPool and coinPool.Clear then
        coinPool:Clear()
        coinPool = nil
    end
    
    if pickupEffectPool and pickupEffectPool.Clear then
        pickupEffectPool:Clear()
        pickupEffectPool = nil
    end
    
    -- 重置奖励相关
    coinRewardPerMeter = 0
    rewardedDistanceMeters = 0
    totalCoinReward = 0
    lastCoinRewardAmount = 0
    levelRewardPending = nil
end

--- 开始游戏（供外部调用）
--- @param startPos Vector3 起点位置
--- @param endPos Vector3 终点位置
--- @param flightDistance number 飞行距离
--- @param coinRewardPerMeterValue number 每米金币奖励
function StartGame(startPos, endPos, flightDistance, coinRewardPerMeterValue)
    -- 重置状态
    coinPositions = {}
    spawnedCoinIndices = {}
    totalCoinReward = 0
    rewardedDistanceMeters = 0
    coinRewardPerMeter = math.max(coinRewardPerMeterValue or 0, 0)
    
    -- 计算金币位置
    if not startPos or not endPos or not flightDistance or flightDistance <= 0 then
        return
    end
    CalculateCoinPositions(startPos, endPos, flightDistance)
end

--- 结束游戏（供外部调用）
function EndGame()
        levelRewardPending = nil
    GrantCoinRewards()
    CleanupSpawnedItems()
    coinPositions = {}
    spawnedCoinIndices = {}
end

--- 玩家拾取金币时调用（供外部调用）
--- @param flightProgress number 飞行进度 (0~1)
--- @param flightDistance number 飞行总距离
--- @param coinGainMultiplier number 金币获取倍率
--- @return number 奖励值
function OnCoinCollected(flightProgress, flightDistance, coinGainMultiplier)
    if coinRewardPerMeter <= 0 or not flightDistance or flightDistance <= 0 then
        return 0
    end

    local distanceTraveled = math.min(math.max(flightProgress or 0, 0), 1) * flightDistance
    if distanceTraveled <= rewardedDistanceMeters then
        return 0
    end

    local newlyCovered = distanceTraveled - rewardedDistanceMeters
    rewardedDistanceMeters = distanceTraveled

    local baseReward = newlyCovered * coinRewardPerMeter
    local scaledReward = baseReward * (coinGainMultiplier or 1)
    local finalReward = math.floor(scaledReward + 0.5)
    if finalReward <= 0 then
        return 0
    end

    totalCoinReward = totalCoinReward + finalReward
    local gameLogicSystem = GetSys("GameLogicSystem")
    if gameLogicSystem then
        gameLogicSystem:OnCoinRewardUpdated(totalCoinReward)
    end
    return finalReward
end

--- 释放金币到对象池（供外部调用）
--- @param coinGo UnityEngine.GameObject 金币对象
function ReleaseCoin(coinGo)
    if coinGo and not coinGo:IsNull() and coinPool then
        coinPool:release(coinGo)
    elseif coinGo then
        CS.UnityEngine.Object.Destroy(coinGo)
    end
end

--- 播放拾取特效（供外部调用）
--- @param worldPos Vector3 世界坐标位置
function PlayPickupEffect(worldPos)
    if not PickupEffectPrefab or PickupEffectPrefab:IsNull() then
        return
    end
    
    local effectGo = nil
    if pickupEffectPool then
        effectGo = pickupEffectPool:get()
    else
        effectGo = CS.UnityEngine.GameObject.Instantiate(PickupEffectPrefab)
    end
    
    if not effectGo or effectGo:IsNull() then
        return
    end
    
    local actor = DouyinActorService.GetLocalActor()
    if actor then
        effectGo.transform:SetParent(actor.gameObject.transform, false)
    else
        effectGo.transform:SetParent(nil, false)
    end
    effectGo.transform.position = worldPos
    
    setTimeout(function()
        ReleaseEffectInstance(effectGo)
    end, 800)
end

--- 获取总金币奖励（供外部调用）
--- @return number 总金币奖励
function GetTotalCoinReward()
    return totalCoinReward or 0
end

--- 获取上次结算的金币数量（供外部调用）
--- @return number 上次结算的金币数量
function GetLastCoinRewardAmount()
    return lastCoinRewardAmount or 0
end

function OnDestroy()
    Release()
end

