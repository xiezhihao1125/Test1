---@var startUI:DouyinScript
---@var battleUI:DouyinScript
---@var settleUI:DouyinScript
---@end

---@type table<number,UnityEngine.GameObject>
local _players = {}

function Awake()
    _G.SamplePlayerManager = self.script
end

function OnActorSpawned(actor)
    if actor ~= nil and actor.isLocal then
        if _players[actor.actorID] == nil then
            actor:NetSpawn("SamplePlayer", function(obj)
                obj:GetDouyinScript("SamplePlayer").script.syncActorID:SetValue(actor.actorID)
            end)
        end
    end
end

function OnActorDespawned(actor)
    if actor ~= nil then
        if _players[actor.actorID] ~= nil then
            _players[actor.actorID] = nil
        end
    end
end

function TryAddPlayer(actorID, playerObject)
    if actorID ~= nil and playerObject ~= nil then
        if _players[actorID] == nil then
            _players[actorID] = playerObject
            return true
        end
    end
    return false
end