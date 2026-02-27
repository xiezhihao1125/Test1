---@class GameStateMachine:BaseFSM
---@field currentState GameStateBase
GameStateMachine = BaseClass:DefineClass("GameStateMachine", BaseFSM)

function GameStateMachine:__init()
    BaseFSM.__init(self)
end

function GameStateMachine:__delete()
    BaseFSM.__delete(self)
end

function GameStateMachine:OnControllerGain()
    if self.currentState ~= nil then
        self.currentState:OnControllerGain()
    end
end

function GameStateMachine:OnControllerLost()
    if self.currentState ~= nil then
        self.currentState:OnControllerLost()
    end
end 