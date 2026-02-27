---@varSync syncStateType:int
---@varSync syncStateTimer:int
---@varSync syncActorPoints:Dictionary<string,int>
---@varSync syncWinerActorID:int

---@var readyUI:DouyinScript
---@var battleUI:DouyinScript
---@var settleUI:DouyinScript
---@end

---@type GameStateMachine
local _stateMachine

function Awake()
    _G.SampleGame = self.script
end

function Start()
    _stateMachine = GameStateMachine.New()
    _stateMachine:Add(GameReadyState.New())
    _stateMachine:Add(GameBattleState.New())
    _stateMachine:Add(GameSettleState.New())
    _stateMachine:Start(syncStateType:GetValue())

    syncStateType:OnValueChange(OnSyncStateTypeChange)
    OnSyncStateTypeChange()
end

function Update()
    if _stateMachine ~= nil then
        _stateMachine:Update()
    end
end

function OnActorOperationChanged(actor)
    if actor ~= nil then
        if actor.isLocal then
            print("GameStateMachine 本地客户端获得控制权 o", actor.actorID)
            _stateMachine:OnControllerGain()
        else
            print("GameStateMachine 本地客户端失去控制权 o", actor.actorID)
            _stateMachine:OnControllerLost()
        end
    end
end

function OnSyncStateTypeChange(stateType)
    print("GameStateMachine 切换状态", table.TryGetKey(GameStateType, stateType))
    if _stateMachine ~= nil then
        _stateMachine:Change(stateType)
    end
end

--- 本地客户端是房间服务器
function LocalIsOwner()
    return self:HasOwnership()
end

--- 本地客户端是控制者
function LocalIsController()
    local actor = DouyinActorService.GetLocalActor()
    if actor == nil then
        return false
    end
    return actor.isLocal
end

--- 本地客户端在游戏中
function LocalIsPlaying()
    local actor = DouyinActorService.GetLocalActor()
    if actor == nil then
        return false
    end
    if not actor.isLocal then
        return false
    end
    return syncActorPoints:ContainsKey(actor.actorID)
end

--region SampleGame场景对象的Owner作为权威服务器，操作同步变量，驱动游戏流程

function OwnerSyncToPlayState()
    if self:HasOwnership() then
        -- 准备人数>=2，服务器切换游戏状态为Play
        if syncActorPoints:Count() >= 2 then
            syncStateType:SetValue(GameStateType.Battle)
        end
    else
        self:SendMessageToOwner("OwnerSyncToPlayState")
    end
end

function OwnerSyncToSettleState()
    if self:HasOwnership() then
        -- 任意玩家积分>=3，服务器切换游戏状态为Settle
        local winerID = nil
        syncActorPoints:ForEach(function(point, actorID)
            if point >= 3 then
                winerID = actorID
            end
        end)

        if winerID ~= nil then
            syncWinerActorID:SetValue(winerID)
            syncStateTimer:SetValue(GetServerTimestamp() + 5) -- Settle状态计时
            syncStateType:SetValue(GameStateType.Settle)
        end
    else
        self:SendMessageToOwner("OwnerSyncToSettleState")
    end
end

function OwnerSyncToReadyState()
    if self:HasOwnership() then
        -- 计时结束，服务器切换游戏状态为Ready
        local currentTs = GetServerTimestamp()
        local targetTs = syncStateTimer:GetValue()
        if currentTs >= targetTs then
            syncWinerActorID:SetValue(0)
            syncActorPoints:Clear()
            syncStateType:SetValue(GameStateType.Ready)
        end
    else
        self:SendMessageToOwner("OwnerSyncToReadyState")
    end
end

function OwnerSyncAddActorID(actorID)
    if self:HasOwnership() then
        -- 玩家加入准备列表
        syncActorPoints:SetValue(actorID, 0)
    else
        self:SendMessageToOwner("OwnerSyncAddActorID", actorID)
    end
end

function OwnerSyncAddActorPoint(actorID)
    if self:HasOwnership() then
        -- 玩家加积分
        if syncActorPoints:ContainsKey(actorID) then
            local point = syncActorPoints:GetValue(actorID)
            syncActorPoints:SetValue(actorID, point + 1)
        end
    else
        self:SendMessageToOwner("OwnerSyncAddActorPoint", actorID)
    end
end

--endregion