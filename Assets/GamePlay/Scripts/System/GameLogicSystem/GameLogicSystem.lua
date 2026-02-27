--[[
局内逻辑系统：GameLogicSystem
用途：管理局内游戏逻辑

核心职责：
1. 管理游戏的开始和结束
2. 提供游戏状态查询接口

对外接口：
- StartGame()：开始游戏
- EndGame()：结束游戏
- IsGameRunning()：判断游戏是否正在运行
]]

GameLogicSystem = BaseClass:DefineClass("GameLogicSystem", BaseSystem)

-- ==================== 常量定义模块 ====================

-- 系统内部状态
local isInGame = false -- 游戏是否正在运行
local TutorialEvents = {
    EnterGame = "Tutorial_OnEnterGame",
    EnterLobby = "Tutorial_OnEnterLobby",
}

-- 游戏常量
local DEFAULT_BASE_SPEED = 10
local DEFAULT_GIVE_UP_SPEED = 2
local DEFAULT_SPEED_ATTRIBUTE = 1
local DEFAULT_SPEED_DECAY = 0.1
local GAME_ENTRY_BUFFER_ID = 200

-- InGameUI 事件名称
GameLogicSystem.InGameUIEvents = {
    UpdateTotalCoinText = "GameLogicSystem_UpdateTotalCoinText",
    UpdateMultiplierTexts = "GameLogicSystem_UpdateMultiplierTexts",
    UpdateAutoFlyingButtonSprite = "GameLogicSystem_UpdateAutoFlyingButtonSprite",
    SetLandButtonEffectVisible = "GameLogicSystem_SetLandButtonEffectVisible",
    UpdateEffectVisibilityForSpeed = "GameLogicSystem_UpdateEffectVisibilityForSpeed",
    SetAutoFlyingEffectVisible = "GameLogicSystem_SetAutoFlyingEffectVisible",
    EnsureUIBindings = "GameLogicSystem_EnsureUIBindings",
    SetSpeedAndCoinViewVisible = "GameLogicSystem_SetSpeedAndCoinViewVisible",
    InitializeAutoFlyingGuideEffect = "GameLogicSystem_InitializeAutoFlyingGuideEffect",
    RegisterJoystickListeners = "GameLogicSystem_RegisterJoystickListeners",
    CleanupUIBindings = "GameLogicSystem_CleanupUIBindings",
    UnregisterJoystickListeners = "GameLogicSystem_UnregisterJoystickListeners",
}

-- ==================== 系统状态变量模块 ====================

-- 由注册脚本传入的外部引用
local coinCreator = nil
local flightRuntime = nil
local multiplierManager = nil

-- 游戏流程状态
local isGameRunning = false       -- 关卡游戏是否正在运行
local hasFlightStarted = false    -- 飞行是否已开始（用于确保只触发一次）
local levelCompleted = false      -- 本局是否完成（飞到终点）
local hasGameEntryBuff = false  -- 是否有游戏入口Buff
local isFromLevelSelect = false   -- 是否从关卡选择页面进入


-- ==================== 关卡管理模块 ====================

-- 关卡数据
local currentLevelConfig = nil    -- 当前关卡配置数据
local selectedLevelPk = nil       -- 当前选中的关卡（与 GameLevelChoice 共享）

-- ==================== 关卡管理模块 ====================

local function ResolveCurrentLevelConfig()
    local levelModelData = GetSys("ConfigSystem"):GetConfigData("LevelModelData")
    if not levelModelData or not levelModelData.GetSortLevelsData then return nil end
    local sortData = levelModelData:GetSortLevelsData()
    if not sortData or #sortData == 0 then return nil end
    if selectedLevelPk then
        for _, cfg in ipairs(sortData) do
            if cfg.levelPk == selectedLevelPk then return cfg end
        end
    end
    return sortData[1]
end


function GameLogicSystem:ApplyGameEntryBuff()
    if hasGameEntryBuff then return true end
    local actor = DouyinActorService.GetLocalActor()
    if not actor then return false end
    local levelPk = self:GetCurrentLevelPk() or (currentLevelConfig and currentLevelConfig.levelPk) or selectedLevelPk
    if not levelPk then return false end
    local localPlayer = CS.DouyinPlayerService.GetLocalPlayer()
    local playerId = localPlayer and localPlayer.playerID
    if not playerId then return false end
    NetworkBuffManager.AddBuff(actor.actorID, GAME_ENTRY_BUFFER_ID, {levelPk = levelPk, playerId = playerId})
    hasGameEntryBuff = true
        return true
    end
    
function GameLogicSystem:RemoveGameEntryBuff()
    if not hasGameEntryBuff then return end
    local actor = DouyinActorService.GetLocalActor()
    if not actor then return end
    NetworkBuffManager.RemoveBuff(actor.actorID, GAME_ENTRY_BUFFER_ID)
    hasGameEntryBuff = false
end

-- ==================== UI控制模块 ====================

local function SetGamePanelVisible(visible)
    if visible then GetSys("UISystem"):OpenUI("Panel_Game") else GetSys("UISystem"):CloseUI("Panel_Game") end
end

local function SyncLocalPlayerProgressUI()
    GetSys("EvtMsgSystem"):Emit("UpdatePlayerProgress", math.max(0, math.min(1, flightRuntime.script.GetProgress() or 0)))
end

local function UpdateTotalCoinText()
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.UpdateTotalCoinText, coinCreator.script.GetTotalCoinReward())
end

function GameLogicSystem:OnCoinRewardUpdated()
    UpdateTotalCoinText()
end

local function UpdateAutoFlyingButtonSprite()
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.UpdateAutoFlyingButtonSprite, hasFlightStarted)
end

local function SetLandButtonEffectVisible(visible)
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.SetLandButtonEffectVisible, visible)
end

local function UpdateAutoFlyingEffectForSpeed()
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.UpdateEffectVisibilityForSpeed, isGameRunning, hasFlightStarted, flightRuntime.script.GetActualSpeed(), flightRuntime.script.GetGiveUpSpeed())
end

local function UpdateMultiplierTexts()
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.UpdateMultiplierTexts, multiplierManager.script.GetCoinGainMultiplier() or 1, multiplierManager.script.GetSpeedMultiplier() or 1)
end

local function EnsureUIBindings()
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.EnsureUIBindings)
    UpdateTotalCoinText()
    UpdateMultiplierTexts()
end

-- ==================== 配置管理模块 ====================

local function RefreshConstConfig()
    flightRuntime.script.Init()
    coinCreator.script.Init()
end


-- ==================== 速度计算模块 ====================

local function GetCurrentSpeedDecay()
    local levelConfig = ResolveCurrentLevelConfig()
    currentLevelConfig = levelConfig
    local decay = tonumber(levelConfig and (levelConfig.speedDecay or levelConfig.difficulty)) or DEFAULT_SPEED_DECAY
    if decay >= 1 then decay = decay * 0.01 end
    if decay <= 0 then decay = DEFAULT_SPEED_DECAY end
    return math.min(decay, 0.99)
end

local function GetLevelDifficultyFactor()
    local levelConfig = ResolveCurrentLevelConfig()
    currentLevelConfig = levelConfig
    local difficulty = math.abs(tonumber(levelConfig and levelConfig.difficulty) or 1)
    return difficulty == 0 and 1 or difficulty
end

-- 显示速度计划相关函数已迁移到 FlightRuntime.lua

-- ==================== 倍率管理模块 ====================

function GameLogicSystem:RefreshMultipliers()
    multiplierManager.script.SyncEquipmentMultipliers()
    UpdateMultiplierTexts()
end

function GameLogicSystem:GetCurrentMultipliers()
    return multiplierManager.script.GetCoinGainMultiplier(), multiplierManager.script.GetSpeedMultiplier()
end

function GameLogicSystem:BeginFlightIfNeeded()
    if not isGameRunning then return false end
    if hasFlightStarted then
        UpdateAutoFlyingButtonSprite()
        return false
    end
    hasFlightStarted = true
    EventTrackingManager:GetInstance():PlayAction(self:GetCurrentLevelPk() or "")
    flightRuntime.script.ResetCompleted()
    local actor = DouyinActorService.GetLocalActor()
    if actor then
        local levelSystem = GetSys("LevelSystem")
        if levelSystem then
            local startPos = levelSystem:GetCurrentLevelStartPosition()
            local endPos = levelSystem:GetCurrentLevelEndPosition()
            if startPos and endPos then
                local rotation = endPos - startPos
                rotation.y = 0
                if rotation.magnitude > 0 then actor.rotation = CS.UnityEngine.Quaternion.LookRotation(rotation) end
            end
        end
    end
    setTimeout(function()
        local actorSystem = GetSys("ActorSystem")
        if actorSystem and not actorSystem:CreateAircraftEffect() then
            setTimeout(function() GetSys("ActorSystem"):CreateAircraftEffect() end, 200)
        end
    end, 100)
    UpdateAutoFlyingButtonSprite()
    return true
end

function GameLogicSystem:OnAutoFlyingButtonClicked()
    if not isGameRunning then return end
    self:BeginFlightIfNeeded()
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.SetAutoFlyingEffectVisible, false)
end

function GameLogicSystem:OnJoystickInputStart()
    if not isGameRunning then return end
    self:BeginFlightIfNeeded()
end

function GameLogicSystem:OnLevelSelected(levelPk)
    if not levelPk or selectedLevelPk == levelPk then return end
    selectedLevelPk = levelPk
    currentLevelConfig = nil
end

function GameLogicSystem:OnLevelButtonClicked(levelPk)
    if not levelPk then return end
    if selectedLevelPk ~= levelPk then
        selectedLevelPk = levelPk
        currentLevelConfig = nil
    end
    GetSys("UISystem"):CloseUI("Panel_LevelChoice")
    if not self:ApplyGameEntryBuff() then
        GetSys("EvtMsgSystem"):Emit("MainPanel_ButtonsVisible", true)
    end
end

-- ==================== BaseSystem 接口实现 ====================

function GameLogicSystem:__init()
    self.playTimes = 0 -- 是否在游戏开始区域
    isInGame = false
end

function GameLogicSystem:Start(coinCreatorParam, flightRuntimeParam, multiplierManagerParam)
    coinCreator = coinCreatorParam
    flightRuntime = flightRuntimeParam
    multiplierManager = multiplierManagerParam
    
    multiplierManager.script.Init()
    RefreshConstConfig()
    
    isGameRunning = false
    hasFlightStarted = false
    hasGameEntryBuff = false
    
    flightRuntime.script.ResetState()
    currentLevelConfig = nil
    
    -- 加载保存的关卡选择
    local actorModel = GetMol("ActorModel")
    if actorModel and actorModel.GetDefaultLevelPK then
        local savedLevelPk = actorModel:GetDefaultLevelPK()
        -- GetDefaultLevelPK 在没有数据时返回 "level1"，需要检查 _data 是否存在
        if savedLevelPk and actorModel._data and actorModel._data.defaultLevelPK then
            selectedLevelPk = savedLevelPk
            currentLevelConfig = nil
        else
            selectedLevelPk = nil
        end
    else
        -- ActorModel 未就绪，延迟加载
        selectedLevelPk = nil
        setTimeout(function()
            local actorModel2 = GetMol("ActorModel")
            if actorModel2 and actorModel2.GetDefaultLevelPK and actorModel2._data and actorModel2._data.defaultLevelPK then
                local savedLevelPk = actorModel2:GetDefaultLevelPK()
            if savedLevelPk then
                selectedLevelPk = savedLevelPk
                currentLevelConfig = nil
            end
        end
        end, 500)
    end
    
    multiplierManager.script.SyncEquipmentMultipliers()
    UpdateMultiplierTexts()
    UpdateTotalCoinText()
    local EventSystem = GetSys("EvtMsgSystem")
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.SetSpeedAndCoinViewVisible, true)
    EventSystem:Emit("MainPanel_ButtonsVisible", true)

    isInGame = false
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem ~= nil then
        eventSystem:Emit("GameStatusChangeEvent", isInGame)
        eventSystem:Emit(TutorialEvents.EnterLobby)
    end
    EventTrackingManager:GetInstance():LobbyShow("enter_game")
end

function GameLogicSystem:__delete()
    isInGame = false
    self.playTimes = 0
    RefreshConstConfig()
    SetGamePanelVisible(false)
    GetSys("EvtMsgSystem"):Emit(GameLogicSystem.InGameUIEvents.SetSpeedAndCoinViewVisible, true)
    multiplierManager.script.ResetMultipliers()
    isGameRunning = false
    hasFlightStarted = false
    flightRuntime.script.ResetState()
    coinCreator.script.CleanupSpawnedItems()
    currentLevelConfig = nil
end

-- ==================== 公共接口 ====================

--- 设置是否在游戏开始区域
--- @param inArea boolean 是否在区域内
function GameLogicSystem:SetPlayTimes(times)
    self.playTimes = times
end

--- 获取是否在游戏开始区域
--- @return boolean
function GameLogicSystem:GetPlayTimes()
    return self.playTimes
end

function GameLogicSystem:StartGame()
    if isGameRunning then return end
    if not coinCreator or not flightRuntime or not multiplierManager then return end
    RefreshConstConfig()
    isGameRunning = true
    hasFlightStarted = false
    levelCompleted = false
    SyncLocalPlayerProgressUI()
    UpdateTotalCoinText()
    
    local levelConfig = self:GetCurrentLevelConfig()
    local coinRewardPerMeterValue = math.max(tonumber(levelConfig and levelConfig.coinQuantity) or 0, 0)
    if selectedLevelPk then
        local actorModel = GetMol("ActorModel")
        if actorModel and actorModel.SetDefaultLevel then actorModel:SetDefaultLevel(selectedLevelPk, function() end) end
    end

    multiplierManager.script.SyncEquipmentMultipliers()
    UpdateMultiplierTexts()
    SetGamePanelVisible(true)
    EnsureUIBindings()
    local EventSystem = GetSys("EvtMsgSystem")
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.SetSpeedAndCoinViewVisible, false)
    EventSystem:Emit("MainPanel_ButtonsVisible", false)
    coinCreator.script.CleanupSpawnedItems()
    
    local actor = DouyinActorService.GetLocalActor()
    
    -- 使用 LevelSystem 传送玩家到关卡起点
    local levelSystem = GetSys("LevelSystem")
    local levelPk = self:GetCurrentLevelPk() or (levelConfig and levelConfig.levelPk) or selectedLevelPk
    if levelSystem and levelPk then
        if not levelSystem:TeleportToLevel(levelPk, actor) then
            print("[GameLogicSystem] StartGame: failed to teleport to level: " .. tostring(levelPk))
            return false
        end
    else
        print("[GameLogicSystem] StartGame: LevelSystem or levelPk is nil")
        return false
    end
    
    -- 从 LevelSystem 获取起点和终点位置
    local startPos = levelSystem:GetCurrentLevelStartPosition()
    local endPos = levelSystem:GetCurrentLevelEndPosition()
    
    if not startPos or not endPos then
        print("[GameLogicSystem] StartGame: failed to get start/end position from LevelSystem")
        return false
    end
    local gameModelData = GetSys("ConfigSystem"):GetConfigData("GameModelData")
    local baseSpeedValue = math.max(gameModelData and (gameModelData:GetNumber("defaultSpeed", DEFAULT_BASE_SPEED) or DEFAULT_BASE_SPEED) or DEFAULT_BASE_SPEED, DEFAULT_BASE_SPEED)
    local giveUpSpeedValue = math.max(gameModelData and (gameModelData:GetNumber("giveUpSpeed", DEFAULT_GIVE_UP_SPEED) or DEFAULT_GIVE_UP_SPEED) or DEFAULT_GIVE_UP_SPEED, DEFAULT_GIVE_UP_SPEED)
    
    flightRuntime.script.StartFlight({
            startPos = startPos,
            endPos = endPos,
            baseSpeed = baseSpeedValue,
            giveUpSpeedValue = giveUpSpeedValue,
        speedAttribute = DEFAULT_SPEED_ATTRIBUTE,
        difficulty = GetCurrentSpeedDecay(),
        speedMultiplier = multiplierManager.script.GetSpeedMultiplier() or 1,
        levelDifficultyFactor = math.max(1, GetLevelDifficultyFactor())
    })
    
    local flightDistanceValue = flightRuntime.script.GetDistance()
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.InitializeAutoFlyingGuideEffect)
    SetLandButtonEffectVisible(false)
    
    local direction = endPos - startPos
    direction.y = 0
    if actor and direction.magnitude > 0 then actor.rotation = CS.UnityEngine.Quaternion.LookRotation(direction) end
    
    coinCreator.script.StartGame(startPos, endPos, flightDistanceValue, coinRewardPerMeterValue)
    coinCreator.script.SpawnVisibleCoins((actor and actor.position) or startPos, true)
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.RegisterJoystickListeners)

        local levelId = self:GetCurrentLevelPk() or ""
        local enterSource = isFromLevelSelect and "level_select" or "game_lobby"
        local levelUnlockAmount = 0
    local levelModelData = GetSys("ConfigSystem"):GetConfigData("LevelModelData")
            local actorModel = GetMol("ActorModel")
    if levelModelData and actorModel then
                local sortData = levelModelData:GetSortLevelsData()
            if sortData then
                for _, levelData in ipairs(sortData) do
                    if levelData.levelPk then
                        local requirement = tonumber(levelData.unlockRequirement) or 0
                    local isUnlocked = actorModel.IsLevelUnlocked and actorModel:IsLevelUnlocked(levelData.levelPk) or (actorModel._data and actorModel._data.levelUnlockRecord and (actorModel._data.levelUnlockRecord[levelData.levelPk] == true or actorModel._data.levelUnlockRecord[levelData.levelPk] == 1 or actorModel._data.levelUnlockRecord[levelData.levelPk] == "1" or actorModel._data.levelUnlockRecord[levelData.levelPk] == "true")) or requirement <= 0
                    if isUnlocked then levelUnlockAmount = levelUnlockAmount + 1 end
                end
            end
            end
        end
        EventTrackingManager:GetInstance():LevelStart(levelId, enterSource, levelUnlockAmount)
        isFromLevelSelect = false
    end

function GameLogicSystem:SetCoinGainMultiplier(multiplier, sourceType)
    return multiplierManager.script.SetCoinGainMultiplier(multiplier, sourceType)
end

function GameLogicSystem:ResetCoinGainMultiplier(sourceType)
    return multiplierManager.script.ResetCoinGainMultiplier(sourceType)
end

function GameLogicSystem:GetCoinGainMultiplier()
    return multiplierManager.script.GetCoinGainMultiplier()
end

function GameLogicSystem:SetSpeedMultiplier(multiplier, sourceType)
    return multiplierManager.script.SetSpeedMultiplier(multiplier, sourceType)
end

function GameLogicSystem:ResetSpeedMultiplier(sourceType)
    return multiplierManager.script.ResetSpeedMultiplier(sourceType)
end

function GameLogicSystem:GetSpeedMultiplier()
    return multiplierManager.script.GetSpeedMultiplier()
end

function GameLogicSystem:OnCoinCollected()
    if not isGameRunning then return 0 end
    return coinCreator.script.OnCoinCollected(flightRuntime.script.GetProgress(), flightRuntime.script.GetDistance(), multiplierManager.script.GetCoinGainMultiplier())
end

function GameLogicSystem:ReleaseCoin(coinGo)
    coinCreator.script.ReleaseCoin(coinGo)
end

function GameLogicSystem:PlayPickupEffect(worldPos)
    coinCreator.script.PlayPickupEffect(worldPos)
end

function GameLogicSystem:GetStartPoint()
    local levelSystem = GetSys("LevelSystem")
    if levelSystem then
        return levelSystem:GetCurrentLevelStartPosition()
    end
    return nil
end

function GameLogicSystem:GetEndPoint()
    local levelSystem = GetSys("LevelSystem")
    if levelSystem then
        return levelSystem:GetCurrentLevelEndPosition()
    end
    return nil
end

function GameLogicSystem:GetCurrentLevelConfig()
    if not currentLevelConfig then currentLevelConfig = ResolveCurrentLevelConfig() end
    return currentLevelConfig
end

function GameLogicSystem:GetCurrentLevelPk()
    local config = self:GetCurrentLevelConfig()
    return config and config.levelPk or nil
end

function GameLogicSystem:GetCurrentLevelEnvironmentIndex()
    local config = self:GetCurrentLevelConfig()
    local envIndex = config and (tonumber(config.environmentIndex) or tonumber(config.levelOrder) or tonumber(string.match(config.levelPk, "%d+"))) or nil
    return (envIndex and envIndex >= 1) and envIndex or 1
end


function GameLogicSystem:EndGame()
    if not isGameRunning then return end
    isGameRunning = false
    hasFlightStarted = false
    GetSys("ActorSystem"):DestroyAircraftEffect()
    coinCreator.script.EndGame(levelCompleted)
    
        local levelId = self:GetCurrentLevelPk() or ""
        local enterSource = isFromLevelSelect and "level_select" or "lobby"
    EventTrackingManager:GetInstance():LevelEnd(levelId, enterSource, "exit_level", coinCreator.script.GetLastCoinRewardAmount() or 0, levelCompleted and 1 or 0, flightRuntime.script.GetDistance() or 0)
        isFromLevelSelect = false
    
    -- 退出游戏时保存当前选择的关卡
    if selectedLevelPk then
        local actorModel = GetMol("ActorModel")
        if actorModel and actorModel.SetDefaultLevel then
            actorModel:SetDefaultLevel(selectedLevelPk, function() end)
        end
    end
    
    flightRuntime.script.ResetState()
    SyncLocalPlayerProgressUI()
    SetGamePanelVisible(false)
    
    local EventSystem = GetSys("EvtMsgSystem")
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.SetSpeedAndCoinViewVisible, true)
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.SetAutoFlyingEffectVisible, false)
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.UpdateAutoFlyingButtonSprite, false)
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.CleanupUIBindings)
    EventSystem:Emit(GameLogicSystem.InGameUIEvents.UnregisterJoystickListeners)
    EventSystem:Emit("MainPanel_ButtonsVisible", true)
    
    self:RemoveGameEntryBuff()
    local actor = DouyinActorService.GetLocalActor()
    if actor then actor.position = CS.UnityEngine.Vector3(0, 0, 0) end
end

function GameLogicSystem:IsGameRunning()
    return isGameRunning
end

function GameLogicSystem:GetCurrentFlightSpeed()
    return flightRuntime.script.GetDisplaySpeed()
end

function GameLogicSystem:LateUpdate()
    if not isGameRunning or not hasFlightStarted then return end
    
    local levelSystem = GetSys("LevelSystem")
    if not levelSystem then return end
    
    local startPos = levelSystem:GetCurrentLevelStartPosition()
    local endPos = levelSystem:GetCurrentLevelEndPosition()
    if not startPos or not endPos then return end
    
    local actor = DouyinActorService.GetLocalActor()
    local updateResult = flightRuntime.script.UpdateFlight(CS.UnityEngine.Time.deltaTime)
    if not updateResult then return end
    
    local flightProgressValue = updateResult.progress or 0
    local reachedGiveUpSpeed = updateResult.reachedGiveUpSpeed or false
    local isCompleted = updateResult.isCompleted or false
    local shouldShowToast = updateResult.shouldShowToast or false
    
    if isCompleted and not levelCompleted then levelCompleted = true end
    if shouldShowToast then DouyinUtility.Toast("速度过慢，快回大厅升级飞行器") end
    if reachedGiveUpSpeed then GetSys("ActorSystem"):DestroyAircraftEffect() end
    
    if flightProgressValue < 1 then
        local direction = endPos - startPos
        direction.y = 0
        if actor and direction.magnitude > 0 then actor.rotation = CS.UnityEngine.Quaternion.LookRotation(direction) end
        if actor then actor.position = CS.UnityEngine.Vector3.Lerp(startPos, endPos, flightProgressValue) end
        coinCreator.script.SpawnVisibleCoins((actor and actor.position) or startPos, false)
        SyncLocalPlayerProgressUI()
        UpdateAutoFlyingEffectForSpeed()
    else
        if actor then actor.position = endPos end
        SyncLocalPlayerProgressUI()
        if isCompleted then coinCreator.script.PrepareLevelReward(self:GetCurrentLevelConfig()) end
        UpdateAutoFlyingEffectForSpeed()
    end
end

-- ==================== 公共接口 ====================

function GameLogicSystem:EnterLobby()
    if not isInGame then return end
    isInGame = false
    
    -- 如果正在关卡中，先返回传送前的位置
    local levelSystem = GetSys("LevelSystem")
    if levelSystem and levelSystem:IsInLevel() then
        levelSystem:OnReachExit()
    end
    
    local audioSystem = GetSys("AudioSystem")
    if audioSystem and audioSystem.PlaySFX then 
        audioSystem:PlaySFX("sfx_getcoin_backtolobby") 
    end
    
    self:EndGame()

    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem ~= nil then
        eventSystem:Emit("GameStatusChangeEvent", isInGame)
        eventSystem:Emit(TutorialEvents.EnterLobby)
    end
    EventTrackingManager:GetInstance():LobbyShow("level_back")
end

function GameLogicSystem:EnterGame()
    if isInGame then 
        return 
    end
    isInGame = true

    -- 播放进入游戏音效
    local audioSystem = GetSys("AudioSystem")
    if audioSystem and audioSystem.PlaySFX then
        audioSystem:PlaySFX("sfx_getcoin_start")
    end

    -- 启动GameLogicSystem
    self:StartGame()
    
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem ~= nil then
        eventSystem:Emit("GameStatusChangeEvent", isInGame)
        eventSystem:Emit(TutorialEvents.EnterGame)
        -- 显示局内玩家进度面板
        eventSystem:Emit("ResetPlayerProgress")
    end
end