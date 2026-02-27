local UnityVector3 = CS.UnityEngine.Vector3 or nil
local GAME_ENTRY_BUFFER_ID = 200


---@class BuffGameEntry:Buff_Base
BuffGameEntry = BaseClass:DefineClass("BuffGameEntry", Buff_Base)



function BuffGameEntry:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
    
    -- 如果 extData 为 nil，尝试从 jsonData 重新解析
    if not self.extData and jsonData then
        local ok, buffJsonData = pcall(Json.decode, jsonData)
        if ok and buffJsonData then
            self.extData = buffJsonData.extData
            if self.expiredTime == nil then
                self.expiredTime = buffJsonData.expiredTime
            end
        end
    end
end

function BuffGameEntry:OnAdd()
    Buff_Base.OnAdd(self)
    self.runtimeData = self.runtimeData or {}

    local payload = nil
    if type(self.extData) == "table" then
        payload = self.extData
    end
    local levelPk = payload and payload.levelPk or nil
    local playerId = payload and payload.playerId or nil

    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil or CS.System.Object.ReferenceEquals(actor, nil) then
        -- print(string.format("[BuffGameEntry] OnAdd -> 未找到 actor %s", tostring(self.actorID)))
        return
    end

    -- 本地玩家或观察者：直接切换到局内
    local gameLogicSystem = GetSys("GameLogicSystem")
    if actor.isLocal == true or actor.isBindMode == true then
        gameLogicSystem:EnterGame()
        
        -- 注册本地玩家到 PlayerProgressView（通过事件）
        if actor.isLocal == true and levelPk then
            local EventSystem = GetSys("EvtMsgSystem") or nil
            if EventSystem then
                EventSystem:Emit("RegisterLocalPlayer", self.actorID, levelPk, playerId)
            end
        end
        return
    end
    if not payload then
        return
    end

    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then
        return
    end
    local currentLevelPk = gameLogicSystem:GetCurrentLevelPk()
    if not currentLevelPk or tostring(currentLevelPk) ~= tostring(levelPk) then
        return
    end

    -- 注册远程玩家到 PlayerProgressView（通过事件）
    local EventSystem = GetSys("EvtMsgSystem") or nil
    if EventSystem then
        EventSystem:Emit("RegisterRemotePlayer", self.actorID, levelPk, playerId)
    end
end

--- 重写OnUpdate方法，因为Duration=0表示永久buff，不需要检查过期时间
function BuffGameEntry:OnUpdate()
    -- Duration=0的永久buff，不需要检查过期时间
    -- 空实现即可
end

function BuffGameEntry:OnRemove()
    Buff_Base.OnRemove(self)

    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor and (actor.isLocal == true or actor.isBindMode == true) then
        -- 取消注册本地玩家（通过事件）
        if actor.isLocal == true then
            local EventSystem = GetSys("EvtMsgSystem") or nil
            if EventSystem then
                EventSystem:Emit("UnregisterLocalPlayer", self.actorID)
            end
        end
        
        local gameSystem = GetSys("GameSystem") or nil
        if gameSystem and gameSystem.EnterLobby then
            -- print(string.format("[BuffGameEntry] OnRemove -> %s 返回大厅 actorID:%s",
            --     actor.isLocal and "本地玩家" or "观察者",
            --     tostring(self.actorID)))
            gameSystem:EnterLobby()
        else
            -- print("[BuffGameEntry] OnRemove -> 无法获取 GameSystem 或 EnterLobby，跳过")
        end
        self.runtimeData = nil
        return
    end

    -- 取消注册远程玩家（通过事件）
    local EventSystem = GetSys("EvtMsgSystem") or nil
    if EventSystem then
        EventSystem:Emit("UnregisterRemotePlayer", self.actorID)
    end

    self.runtimeData = nil
end




