---@class PlayerStateMachine:BaseFSM
---@field currentState PlayerStateBase
PlayerStateMachine = BaseClass:DefineClass("PlayerStateMachine", BaseFSM)

function PlayerStateMachine:__init(owner)
    BaseFSM.__init(self)
    ---@type DouyinScript
    self.owner = owner
end

function PlayerStateMachine:__delete()
    BaseFSM.__delete(self)
    self.owner = nil
end

function PlayerStateMachine:OnControllerGain()
    if self.currentState ~= nil then
        self.currentState:OnControllerGain()
    end
end

function PlayerStateMachine:OnControllerLost()
    if self.currentState ~= nil then
        self.currentState:OnControllerLost()
    end
end 

function PlayerStateMachine:OnActorLoaded()
    if self.currentState ~= nil then
        self.currentState:OnActorLoaded()
    end
end
