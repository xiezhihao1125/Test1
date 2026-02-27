
local DEFAULT_BASE_SPEED = 10          -- 默认基础飞行速度
local DEFAULT_GIVE_UP_SPEED = 2        -- 默认放弃速度（速度低于此值时提示玩家）
local DEFAULT_SPEED_ATTRIBUTE = 1      -- 默认速度属性
local GIVE_UP_TOAST_INTERVAL = 5       -- 放弃速度提示间隔（秒）

local baseFlightSpeed = DEFAULT_BASE_SPEED      -- 基础飞行速度
local giveUpSpeed = DEFAULT_GIVE_UP_SPEED       -- 放弃速度
local playerSpeedAttribute = DEFAULT_SPEED_ATTRIBUTE  -- 玩家速度属性
local currentDifficulty = 0                     -- 当前难度（衰减值，0~1）
local currentFlightSpeed = 0                    -- 当前真实飞行速度（用于位移/判定）
local displayFlightSpeed = 0                    -- 展示给玩家的飞行速度（限制最大50）
local initialFlightSpeed = 0                    -- 玩家初始速度（用于衰减公式）
local elapsedFlightTime = 0                     -- 飞行经过时间（秒，用于衰减公式）
local displayAlwaysFullSpeed = false           -- 是否全程保持满速显示（50）
local displayFullSpeedUntilDistance = 0         -- 满速显示直到的距离（米）
local displaySpeedPlanEnabled = false           -- 是否启用显示速度计划优化
local displayDecayElapsedTime = 0               -- 显示速度衰减经过时间（秒）
local flightProgress = 0                        -- 飞行进度 (0~1)
local flightDistance = 0                        -- 飞行总距离（米）
local toastGiven = false                        -- 是否已显示过放弃速度提示
local giveUpToastLoopActive = false             -- 放弃速度提示循环是否激活
local giveUpToastTimer = 0                      -- 放弃速度提示计时器（秒）
local levelCompleted = false                    -- 是否已完成关卡

--- 根据策划公式计算某个时间点的玩家实际速度
--- 公式：速度(t) = 初始速度 * (1 - 衰减值) ^ t，向上取整并限制到放弃速度
--- @param baseSpeedValue number 初始速度
--- @param giveUpSpeedValue number 放弃速度
--- @param decay number 速度衰减值（0~1，LevelCfg difficulty）
--- @param elapsedTime number 已经飞行的时间（秒）
--- @return number, boolean 返回 (实际速度, 是否已落入放弃速度区间)
local function CalculateSpeedByElapsedTime(baseSpeedValue, giveUpSpeedValue, decay, elapsedTime)
    if not baseSpeedValue or baseSpeedValue <= 0 then return math.max(giveUpSpeedValue or 0, 0), true end
    giveUpSpeedValue = math.max(giveUpSpeedValue or 0, 0)
    if baseSpeedValue <= giveUpSpeedValue then return math.ceil(giveUpSpeedValue), true end
    elapsedTime = math.max(elapsedTime or 0, 0)
    if not decay or decay <= 0 then return math.ceil(baseSpeedValue), false end
    if decay >= 1 then return math.ceil(giveUpSpeedValue), true end
    local decayBase = 1 - decay
    if decayBase <= 0 then return math.ceil(giveUpSpeedValue), true end
    local decayedSpeed = math.ceil(baseSpeedValue * (decayBase ^ elapsedTime))
    return decayedSpeed <= giveUpSpeedValue and giveUpSpeedValue or decayedSpeed, decayedSpeed <= giveUpSpeedValue
end

local function ResetDisplaySpeedPlan()
    displayAlwaysFullSpeed = false
    displayFullSpeedUntilDistance = 0
    displaySpeedPlanEnabled = false
    displayDecayElapsedTime = 0
end

--- 预计算显示速度计划（用于优化显示速度，当初始速度>50时）
--- 如果速度在到达终点前不会降到50以下，则全程显示50
--- @param initialSpeed number 初始速度
local function PrecomputeDisplaySpeedPlan(initialSpeed)
    ResetDisplaySpeedPlan()
    if not initialSpeed or initialSpeed <= 50 or flightDistance <= 0 then return end  -- 只有初始速度>50才需要优化
    displaySpeedPlanEnabled = true
    local dt, time, distance, dropDistance = 0.1, 0, 0, nil  -- dt=0.1秒步进，最多计算600秒
    while time < 600 and distance < flightDistance do
        local speed = CalculateSpeedByElapsedTime(initialSpeed, giveUpSpeed, currentDifficulty, time)
        distance = distance + speed * dt
        time = time + dt
        if not dropDistance and speed <= 50 then dropDistance = distance end  -- 记录速度降到50时的距离
        if speed <= giveUpSpeed and speed <= 0.01 then break end  -- 速度降到放弃速度以下则停止
    end
    if not dropDistance or dropDistance >= flightDistance then
        displayAlwaysFullSpeed = true  -- 全程保持满速显示（50）
    else
        displayFullSpeedUntilDistance = math.min(dropDistance or 0, flightDistance)  -- 记录满速显示直到的距离
    end
end

--- 初始化（从GameModelData读取配置）
function Init()
    local configSystem = GetSys("ConfigSystem")
    local gameModelData = configSystem and configSystem:GetConfigData("GameModelData")
    if gameModelData and type(gameModelData) == "table" and gameModelData.GetNumber then
        baseFlightSpeed = gameModelData:GetNumber("defaultSpeed", DEFAULT_BASE_SPEED) or DEFAULT_BASE_SPEED
        giveUpSpeed = gameModelData:GetNumber("giveUpSpeed", DEFAULT_GIVE_UP_SPEED) or DEFAULT_GIVE_UP_SPEED
    end
    if baseFlightSpeed <= 0 then baseFlightSpeed = DEFAULT_BASE_SPEED end
    if giveUpSpeed <= 0 then giveUpSpeed = DEFAULT_GIVE_UP_SPEED end
    ResetState()
end

function ResetState()
    currentFlightSpeed = 0
    displayFlightSpeed = 0
    initialFlightSpeed = 0
    elapsedFlightTime = 0
    flightProgress = 0
    flightDistance = 0
    toastGiven = false
    giveUpToastLoopActive = false
    giveUpToastTimer = 0
    levelCompleted = false
    ResetDisplaySpeedPlan()
end

--- 开始飞行
--- @param params table 参数表：{ startPos, endPos, baseSpeed, giveUpSpeedValue, speedAttribute, difficulty, speedMultiplier, levelDifficultyFactor }
function StartFlight(params)
    if not params then return end
    ResetState()
    flightDistance = (params.startPos and params.endPos) and CS.UnityEngine.Vector3.Distance(params.startPos, params.endPos) or 0
    baseFlightSpeed = params.baseSpeed or DEFAULT_BASE_SPEED
    giveUpSpeed = params.giveUpSpeedValue or DEFAULT_GIVE_UP_SPEED
    playerSpeedAttribute = params.speedAttribute or DEFAULT_SPEED_ATTRIBUTE
    currentDifficulty = params.difficulty or 0
    local speedMultiplier = params.speedMultiplier or 1
    local effectiveBaseSpeed = baseFlightSpeed * playerSpeedAttribute * speedMultiplier
    local levelDifficultyFactor = math.max(1, params.levelDifficultyFactor or 1)
    initialFlightSpeed = math.max(giveUpSpeed, effectiveBaseSpeed / levelDifficultyFactor)
    elapsedFlightTime = 0
    local finalSpeed = CalculateSpeedByElapsedTime(initialFlightSpeed, giveUpSpeed, currentDifficulty, 0)
    currentFlightSpeed = finalSpeed
    displayFlightSpeed = math.min(50, finalSpeed)  -- 显示速度限制最大50
    PrecomputeDisplaySpeedPlan(initialFlightSpeed)
    toastGiven = false
    levelCompleted = false
end

--- 更新飞行状态（每帧调用）
--- @param deltaTime number 帧时间（秒）
--- @return table 更新结果：{ progress, displaySpeed, actualSpeed, reachedGiveUpSpeed, isCompleted, shouldShowToast, distanceTraveled }
function UpdateFlight(deltaTime)
    if flightDistance <= 0 or flightProgress >= 1 then
        return {
            progress = flightProgress,
            displaySpeed = displayFlightSpeed,
            actualSpeed = currentFlightSpeed,
            reachedGiveUpSpeed = false,
            isCompleted = flightProgress >= 1,
            shouldShowToast = false,
            distanceTraveled = flightProgress * flightDistance
        }
    end
    elapsedFlightTime = elapsedFlightTime + deltaTime
    local distanceTraveled = flightProgress * flightDistance
    local targetSpeed, reachedGiveUpNow
    -- 如果启用了显示速度计划优化（初始速度>50），使用优化逻辑
    if displaySpeedPlanEnabled and initialFlightSpeed and initialFlightSpeed > 50 then
        local holdFullSpeed = displayAlwaysFullSpeed or (displayFullSpeedUntilDistance > 0 and distanceTraveled < displayFullSpeedUntilDistance)
        if holdFullSpeed then
            displayDecayElapsedTime = 0
            targetSpeed = 50  -- 保持满速显示
            reachedGiveUpNow = false
        else
            -- 从50开始衰减计算
            displayDecayElapsedTime = displayDecayElapsedTime + deltaTime
            targetSpeed, reachedGiveUpNow = CalculateSpeedByElapsedTime(50, giveUpSpeed, currentDifficulty, displayDecayElapsedTime)
            if targetSpeed <= giveUpSpeed then reachedGiveUpNow = true end
        end
    else
        -- 正常衰减计算
        targetSpeed, reachedGiveUpNow = CalculateSpeedByElapsedTime(initialFlightSpeed, giveUpSpeed, currentDifficulty, elapsedFlightTime)
    end
    targetSpeed = targetSpeed or giveUpSpeed
    currentFlightSpeed = targetSpeed
    displayFlightSpeed = math.min(50, targetSpeed)  -- 显示速度限制最大50
    if displayFlightSpeed > 0 and flightDistance > 0 then
        flightProgress = flightProgress + (displayFlightSpeed * deltaTime) / flightDistance
    end
    local isCompleted = flightProgress >= 1
    if isCompleted and not levelCompleted then
        flightProgress = 1.1  -- 标记已完成（>1表示已完成）
        levelCompleted = true
    end
    -- 处理放弃速度提示逻辑
    local shouldShowToast = false
    if reachedGiveUpNow and not toastGiven then
        toastGiven = true
        giveUpToastLoopActive = true
        giveUpToastTimer = 0
        shouldShowToast = true  -- 首次到达放弃速度时立即提示
    elseif currentFlightSpeed <= giveUpSpeed and not giveUpToastLoopActive then
        giveUpToastLoopActive = true
        giveUpToastTimer = 0
    end
    if giveUpToastLoopActive then
        giveUpToastTimer = giveUpToastTimer + deltaTime
        if giveUpToastTimer >= GIVE_UP_TOAST_INTERVAL then  -- 每5秒提示一次
            giveUpToastTimer = giveUpToastTimer - GIVE_UP_TOAST_INTERVAL
            shouldShowToast = true
        end
    end
    return {
        progress = math.min(flightProgress, 1),
        displaySpeed = displayFlightSpeed,
        actualSpeed = currentFlightSpeed,
        reachedGiveUpSpeed = reachedGiveUpNow,
        isCompleted = isCompleted,
        shouldShowToast = shouldShowToast,
        distanceTraveled = flightProgress * flightDistance
    }
end

--- 获取当前进度（0~1）
function GetProgress()
    return math.min(flightProgress, 1)
end

--- 获取飞行总距离（米）
function GetDistance()
    return flightDistance
end

--- 获取展示速度（限制最大50）
function GetDisplaySpeed()
    return displayFlightSpeed
end

--- 获取实际速度（用于位移/判定）
function GetActualSpeed()
    return currentFlightSpeed
end

--- 获取放弃速度
function GetGiveUpSpeed()
    return giveUpSpeed
end

--- 重置完成状态（将progress从1.1重置为1）
function ResetCompleted()
    levelCompleted = false
    if flightProgress >= 1.1 then flightProgress = 1 end
end

function OnDestroy()
    ResetState()
end
