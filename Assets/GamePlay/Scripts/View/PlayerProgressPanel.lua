--[[
PlayerProgressPanel
用途：显示玩家进度UI，包括本地玩家和其他玩家的进度箭头
]]

---@var processSlider:UnityEngine.UI.Slider
---@var empPlayerArrowGo:UnityEngine.GameObject
---@var empStartPos:UnityEngine.Transform
---@var empEndPos:UnityEngine.Transform
---@var arrowSprites:UnityEngine.Sprite[]
---@end

local localArrowInstance = nil
local localProgress = 0
local localPlayerIconImage = nil
local hasRequestedPortrait = false
local localPlayerIdCache = nil
local remoteArrowInstances = {}
local trackedRemoteActors = {}
local EventSystem = nil

local function IsUnityNull(go)
    return go == nil or (UnityEngine.Object and UnityEngine.Object.op_Equality and UnityEngine.Object.op_Equality(go, nil))
end

local function Clamp01(value)
    return math.max(0, math.min(1, value or 0))
end

local function EnsurePlayerIconImage()
    if localPlayerIconImage and not IsUnityNull(localPlayerIconImage) then
        return localPlayerIconImage
    end
    if not self or not self.gameObject or not self.gameObject.transform then
        return nil
    end
    local iconTrans = self.gameObject.transform:Find("Emp_Player/Img_PlayerMask/Img_PlayerIcon")
    if iconTrans then
        local image = iconTrans:GetComponent(typeof(UnityEngine.UI.Image))
    if image then
        localPlayerIconImage = image
        end
    end
    return localPlayerIconImage
end

local function GetLocalPlayer()
    local getter = DouyinPlayerService.GetLocalPlayer or DouyinPlayerService.getLocalPlayer
    return getter and getter(DouyinPlayerService) or nil
end

local function CreateArrowInstance(actorId, isLocal)
    if not empPlayerArrowGo then
        return nil
    end
    local parent = (processSlider and processSlider.transform) or (empPlayerArrowGo and empPlayerArrowGo.transform and empPlayerArrowGo.transform.parent) or nil
    local arrowGo = parent and UnityEngine.GameObject.Instantiate(empPlayerArrowGo, parent, false) or UnityEngine.GameObject.Instantiate(empPlayerArrowGo)
    if not arrowGo then
    return nil
end

    arrowGo.name = empPlayerArrowGo.name .. (isLocal and "_LocalPlayer" or "_Other_" .. tostring(actorId))
    arrowGo:SetActive(true)
    
    if arrowGo.transform then
        arrowGo.transform.localScale = UnityEngine.Vector3.one
        if empStartPos then
            local parentTrans = arrowGo.transform.parent
            local startLocal = parentTrans and parentTrans.InverseTransformPoint and parentTrans:InverseTransformPoint(empStartPos.position) or empStartPos.position
            if startLocal then
                arrowGo.transform.localPosition = startLocal
            end
        end
    end
    
    -- 设置箭头 Sprite
    local spriteIndex = isLocal and 0 or 1
    if arrowSprites then
        local sprite = nil
    if arrowSprites.Length then
            sprite = (spriteIndex >= 0 and spriteIndex < arrowSprites.Length) and arrowSprites[spriteIndex] or nil
        else
            sprite = arrowSprites[spriteIndex + 1]
        end
        if sprite then
    local arrowTrans = arrowGo.transform:Find("Img_Arrow")
            if arrowTrans then
                local image = arrowTrans:GetComponent(typeof(UnityEngine.UI.Image))
    if image then
        image.sprite = sprite
                end
            end
    end
    end
    
    return arrowGo
end

local function EnsureLocalArrowInstance()
    if localArrowInstance and not IsUnityNull(localArrowInstance) then
        return localArrowInstance
    end
    localArrowInstance = CreateArrowInstance(nil, true)
    return localArrowInstance
end

local function SetArrowPosition(arrowTransform, ratio)
    if not empStartPos or not empEndPos or not arrowTransform then
        return
    end
    local parentTrans = arrowTransform.parent
    local startPos = parentTrans and parentTrans.InverseTransformPoint and parentTrans:InverseTransformPoint(empStartPos.position) or empStartPos.position
    local endPos = parentTrans and parentTrans.InverseTransformPoint and parentTrans:InverseTransformPoint(empEndPos.position) or empEndPos.position
    if startPos and endPos then
        arrowTransform.localPosition = UnityEngine.Vector3.Lerp(startPos, endPos, ratio)
    end
end

local function IsObjectNull(obj)
    if not obj then
        return true
    end
    if UnityEngine.Object.IsNull then
        return UnityEngine.Object.IsNull(obj)
    end
    if obj.IsNull then
        return obj:IsNull()
    end
    return IsUnityNull(obj)
end

local function LoadPortraitIntoImage(image, playerId, fallbackPlayer, arrowGo)
    if IsObjectNull(image) or not playerId then
        return
    end
    
    local playerMaskGo = nil
    if arrowGo and arrowGo.transform then
        local maskTrans = arrowGo.transform:Find("Img_PlayerMask")
        if maskTrans and maskTrans.gameObject then
            playerMaskGo = maskTrans.gameObject
            playerMaskGo:SetActive(false)
        end
    end
    
    local player = fallbackPlayer
    if not player then
        local ok, result = pcall(function()
            return DouyinPlayerService.GetPlayer(playerId)
        end)
        if ok and result then
            player = result
        end
    end
    
    if not player or not player.GetPlayerPortrait then
        return
    end
    
    player:GetPlayerPortrait(function(portrait)
        if not portrait or IsObjectNull(image) then
            return
        end
        image.sprite = portrait
        if playerMaskGo and not IsObjectNull(playerMaskGo) then
                playerMaskGo:SetActive(true)
        end
    end)
end

local function EnsureRemoteArrowInstance(actorId, playerId)
    if not actorId then
        return nil
    end
    local record = remoteArrowInstances[actorId]
    if record and record.go and not IsUnityNull(record.go) then
        return record.go
    end
    
    local arrowGo = CreateArrowInstance(actorId, false)
    if not arrowGo then
        return nil
    end
    
    remoteArrowInstances[actorId] = { go = arrowGo, ratio = 0, playerId = playerId }
    if playerId then
        local iconTrans = arrowGo.transform:Find("Img_PlayerMask/Img_PlayerIcon")
        local image = iconTrans and iconTrans:GetComponent(typeof(UnityEngine.UI.Image)) or nil
        if image then
            LoadPortraitIntoImage(image, playerId, nil, arrowGo)
    end
    end
    return arrowGo
end

local function DestroyRemoteArrow(actorId)
    local record = remoteArrowInstances[actorId]
    if record and record.go and not IsUnityNull(record.go) then
        UnityEngine.GameObject.Destroy(record.go)
    end
    remoteArrowInstances[actorId] = nil
end

function UpdateLocalPlayerProgress(ratio)
    localProgress = Clamp01(ratio or 0)
    if processSlider then
        processSlider.value = localProgress
    end
    local arrowGo = EnsureLocalArrowInstance()
    if arrowGo and arrowGo.transform then
        SetArrowPosition(arrowGo.transform, localProgress)
    end
end

function ResetLocalPlayerProgress()
    localProgress = 0
    if processSlider then
        processSlider.value = 0
    end
    local arrowGo = EnsureLocalArrowInstance()
    if arrowGo and arrowGo.transform then
        SetArrowPosition(arrowGo.transform, 0)
    end
end

function ResetOtherPlayersProgress()
    for actorId, _ in pairs(remoteArrowInstances) do
        DestroyRemoteArrow(actorId)
    end
    trackedRemoteActors = {}
end

function RemoveOtherPlayerProgress(actorId)
    DestroyRemoteArrow(actorId)
        trackedRemoteActors[actorId] = nil
end

function RefreshRemotePlayersFromBuff()
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem or not gameLogicSystem:IsGameRunning() then
        return
    end
    
    local currentLevelPk = gameLogicSystem:GetCurrentLevelPk()
    if not currentLevelPk then
        return
    end
    
    local localActor = DouyinActorService.GetLocalActor()
    local localActorID = localActor and localActor.actorID
    
    local buffActors = NetworkBuffManager.GetBuffActorsData(200)
    if not buffActors then
        return
    end
    
        for actorIdKey, buffData in pairs(buffActors) do
        local actorId = tonumber(actorIdKey) or actorIdKey
        if type(actorId) == "number" and actorId ~= localActorID and not trackedRemoteActors[actorId] then
                local buffJsonData = nil
            if type(buffData) == "table" then
                buffJsonData = buffData
            elseif type(buffData) == "string" then
                    local ok, decoded = pcall(Json.decode, buffData)
                buffJsonData = (ok and decoded and type(decoded) == "table") and decoded or nil
                end
                
                if buffJsonData and buffJsonData.extData then
                    local extData = buffJsonData.extData
                local extPk = type(extData) == "table" and extData.levelPk or nil
                local extPlayerId = type(extData) == "table" and extData.playerId or nil
                    if type(extPk) == "string" and tostring(currentLevelPk) == tostring(extPk) then
                        RegisterRemotePlayer(actorId, extPk, extPlayerId)
                end
            end
        end
    end
end

function RegisterRemotePlayer(actorId, levelPk, playerId)
    if not actorId or not levelPk then
        return
    end
    trackedRemoteActors[actorId] = { levelPk = levelPk, playerId = playerId }
    EnsureRemoteArrowInstance(actorId, playerId)
end

function UnregisterRemotePlayer(actorId)
    if actorId then
        trackedRemoteActors[actorId] = nil
        RemoveOtherPlayerProgress(actorId)
    end
end

local function CalculateProgressRatioForRemote(actor, startTrans, endTrans)
    if not actor or not actor.position or not startTrans or not endTrans then
        return 0
    end
    
    local startPos = startTrans.position
    local endPos = endTrans.position
    local actorPos = actor.position
    if not startPos or not endPos or not actorPos then
        return 0
    end
    
    local path = endPos - startPos
    local totalDistance = path.magnitude
    if totalDistance <= 0 then
        return 0
    end
    
    local dir = path.normalized
    local toActor = actorPos - startPos
    local projected = UnityEngine.Vector3.Dot(dir, toActor)
    return Clamp01(projected / totalDistance)
end

function UpdateTrackedRemotePlayers()
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem or not gameLogicSystem:IsGameRunning() then
        return
    end
    
    local currentLevelPk = gameLogicSystem:GetCurrentLevelPk()
    local startTrans = gameLogicSystem:GetStartPoint()
    local endTrans = gameLogicSystem:GetEndPoint()
    if not currentLevelPk or not startTrans or not endTrans then
        return
    end
    
    local localActor = DouyinActorService.GetLocalActor()
    local localActorID = localActor and localActor.actorID
    
    for actorId, playerData in pairs(trackedRemoteActors) do
        local levelPk = playerData and playerData.levelPk
        if currentLevelPk and levelPk and tostring(currentLevelPk) == tostring(levelPk) and actorId ~= localActorID then
            local actorRef = DouyinActorService.GetActorById(actorId)
            if actorRef and actorRef.gameObject and actorRef.position then
            local ratio = CalculateProgressRatioForRemote(actorRef, startTrans, endTrans)
            local arrowGo = remoteArrowInstances[actorId]
            if arrowGo and arrowGo.go and not IsUnityNull(arrowGo.go) and arrowGo.go.transform then
                    SetArrowPosition(arrowGo.go.transform, ratio)
                    remoteArrowInstances[actorId].ratio = ratio
                end
            end
        else
            RemoveOtherPlayerProgress(actorId)
        end
    end
end

function Awake()
    if empPlayerArrowGo and empPlayerArrowGo.activeSelf then
        empPlayerArrowGo:SetActive(false)
    end
    localArrowInstance = nil
    localProgress = 0
    if processSlider then
            processSlider.minValue = 0
            processSlider.maxValue = 1
        processSlider.value = 0
    end
    
    EventSystem = GetSys("EvtMsgSystem")
    if EventSystem then
        EventSystem:On("UpdatePlayerProgress", function(eventName, ratio)
            UpdateLocalPlayerProgress(ratio)
        end)
        
        EventSystem:On("ResetPlayerProgress", function(eventName)
            ResetLocalPlayerProgress()
            RefreshRemotePlayersFromBuff()
        end)
        
        EventSystem:On("RegisterLocalPlayer", function(eventName, actorId, levelPk, playerId)
            if actorId and levelPk then
                local arrowGo = EnsureLocalArrowInstance()
                if arrowGo then
                    arrowGo:SetActive(true)
                        local player = GetLocalPlayer()
                    local finalPlayerId = playerId or (player and (player.playerID or player.playerId or player.id)) or nil
                    if finalPlayerId then
                        localPlayerIdCache = finalPlayerId
                        local iconTrans = arrowGo.transform:Find("Img_PlayerMask/Img_PlayerIcon")
                        local image = iconTrans and iconTrans:GetComponent(typeof(UnityEngine.UI.Image)) or nil
                        if image then
                            LoadPortraitIntoImage(image, finalPlayerId, player, arrowGo)
                        end
                    end
                end
                RefreshRemotePlayersFromBuff()
            end
        end)
        
        EventSystem:On("UnregisterLocalPlayer", function(eventName, actorId)
            if actorId and localArrowInstance and not IsUnityNull(localArrowInstance) then
                    localArrowInstance:SetActive(false)
                end
                localPlayerIconImage = nil
                hasRequestedPortrait = false
                localPlayerIdCache = nil
        end)
        
        EventSystem:On("RegisterRemotePlayer", function(eventName, actorId, levelPk, playerId)
            RegisterRemotePlayer(actorId, levelPk, playerId)
            RefreshRemotePlayersFromBuff()
        end)
        EventSystem:On("UnregisterRemotePlayer", UnregisterRemotePlayer)
    end
end

function Update()
    UpdateTrackedRemotePlayers()
end

function OnDestroy()
    if localArrowInstance and not IsUnityNull(localArrowInstance) then
        UnityEngine.GameObject.Destroy(localArrowInstance)
    end
    localArrowInstance = nil
    localProgress = 0
    localPlayerIconImage = nil
    hasRequestedPortrait = false
    ResetOtherPlayersProgress()
    
    if EventSystem then
        EventSystem:Off("UpdatePlayerProgress")
        EventSystem:Off("ResetPlayerProgress")
        EventSystem:Off("RegisterLocalPlayer")
        EventSystem:Off("UnregisterLocalPlayer")
        EventSystem:Off("RegisterRemotePlayer")
        EventSystem:Off("UnregisterRemotePlayer")
    end
end
