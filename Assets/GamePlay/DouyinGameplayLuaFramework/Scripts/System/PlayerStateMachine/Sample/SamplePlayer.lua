---@varSync syncActorID:int
---@varSync syncStateType:int
---@varSync syncProgress:int
---@varSync syncResultID:int
---@end

---@type PlayerStateMachine
local _stateMachine

function Start()
    syncActorID:OnValueChange(OnSyncActorIDChange)
    OnSyncActorIDChange()
end

function OnDestroy()
    if _stateMachine ~= nil then
        _stateMachine:__delete()
        _stateMachine = nil
    end
end

function Update()
    if _stateMachine ~= nil then
        _stateMachine:Update()
    end
end

--- 确保此玩家的控制者有Ownership
function OnActorOperationChanged(actor)
    if actor ~= nil and syncActorID ~= nil then
        if actor.actorID == syncActorID:GetValue() then
            if actor.isLocal then
                print("PlayerStateMachine 本地客户端获得此玩家的控制权", actor.actorID)
                self:RequestOwnership(function(succeed)
                    if not succeed then
                        print("PlayerStateMachine 本地客户端获得此玩家的Ownership失败，重试")
                        OnActorOperationChanged(actor)
                    else
                        print("PlayerStateMachine 本地客户端获得此玩家的Ownership成功")
                        _stateMachine:OnControllerGain()
                    end
                end)
            else
                print("PlayerStateMachine 本地客户端失去此玩家的控制权", actor.actorID)
                _stateMachine:OnControllerLost()
            end
        end
    end
end

function OnActorLoaded(actor)
    if actor ~= nil and syncActorID ~= nil then
        if actor.actorID == syncActorID:GetValue() then
            --- 玩家切换形象后，回调状态机事件函数
            if _stateMachine ~= nil then
                _stateMachine:OnActorLoaded()
            end
            --- 玩家断线重连后，确保此玩家的控制者有Ownership
            if actor.isLocal then
                self:RequestOwnership(function(succeed)
                    if not succeed then
                        print("PlayerStateMachine 断线重连 本地客户端获得此玩家的Ownership失败，重试", actor.actorID)
                        OnActorLoaded(actor)
                    else
                        print("PlayerStateMachine 断线重连 本地客户端获得此玩家的Ownership成功", actor.actorID)
                    end
                end)
            end
        end
    end
end

function OnSyncStateTypeChange(stateType)
    if syncActorID ~= nil then
        print("PlayerStateMachine 切换状态", syncActorID:GetValue(), table.TryGetKey(PlayerStateType, stateType))
    end
    if _stateMachine ~= nil then
        _stateMachine:Change(stateType)
    end
end

function OnSyncActorIDChange(actorID)
    if actorID ~= nil and actorID ~= 0 then
        -- 尝试向管理器增加Player：
        -- 增加成功则初始化（此函数可能会被同步变量多次执行，须处理避免重复初始化）
        -- 增加失败则不处理，等待Actor销毁时自动销毁
        if SamplePlayerManager.TryAddPlayer(actorID, self.gameObject) then
            local actor = DouyinActorService.GetActorById(actorID)
            if actor ~= nil then
                -- 监听Actor形象加载事件
                actor.onActorLoaded:RemoveListener(OnActorLoaded)
                actor.onActorLoaded:AddListener(OnActorLoaded)
                -- 初始化Player状态机
                if _stateMachine == nil then
                    _stateMachine = PlayerStateMachine.New(self.script)
                    _stateMachine:Add(PlayerNormalState.New(self.script))
                    _stateMachine:Add(PlayerBattleState.New(self.script))
                    _stateMachine:Add(PlayerSettleState.New(self.script))
                    _stateMachine:Start(syncStateType:GetValue())
                end
                -- 监听状态变化、更新状态
                syncStateType:OnValueChange(OnSyncStateTypeChange)
                OnSyncStateTypeChange()
            end
        end
    end
end

--- 获取此玩家的Actor
function GetActor()
    if syncActorID ~= nil then
        local actorID = syncActorID:GetValue()
        if actorID ~= nil and actorID ~= 0 then
            return DouyinActorService.GetActorById(actorID)
        end
    end
    return nil
end

--- 此玩家的控制者 是否是本地客户端
function ControllerIsLocal()
    local actor = GetActor()
    if actor == nil then
        return false
    end
    return actor.isLocal
end

--region Owner作为权威主机端，操作同步变量，同步玩家状态、驱动游戏流程

function OwnerSyncToBattleState()
    if self:HasOwnership() then
        -- 开始游戏，玩家切换游戏状态为Battle
        syncProgress:SetValue(0)
        syncResultID:SetValue(0)
        syncStateType:SetValue(PlayerStateType.Battle)
    else
        self:SendMessageToOwner("OwnerSyncToBattleState")
    end
end

function OwnerSyncToSettleState()
    if self:HasOwnership() then
        -- 进度>=3，玩家切换游戏状态为Settle
        if syncProgress:GetValue() >= 3 then
            math.randomseed(os.time())
            syncResultID:SetValue(math.random(1, 3))
            syncStateType:SetValue(PlayerStateType.Settle)
        end
    else
        self:SendMessageToOwner("OwnerSyncToSettleState")
    end
end

function OwnerSyncToNormalState()
    if self:HasOwnership() then
        -- 退出游戏，玩家切换游戏状态为Normal
        syncProgress:SetValue(0)
        syncResultID:SetValue(0)
        syncStateType:SetValue(PlayerStateType.Normal)
    else
        self:SendMessageToOwner("OwnerSyncToNormalState")
    end
end

function OwnerSyncAddProgress(delta)
    if self:HasOwnership() then
        -- 玩家加进度
        syncProgress:SetValue(syncProgress:GetValue() + delta)
    else
        self:SendMessageToOwner("OwnerSyncAddProgress", delta)
    end
end

--endregion