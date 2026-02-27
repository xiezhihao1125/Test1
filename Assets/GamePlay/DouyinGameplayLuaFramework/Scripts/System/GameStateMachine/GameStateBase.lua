---@class GameStateBase:BaseFSMState
GameStateBase = BaseClass:DefineClass("GameStateBase", BaseFSMState)

function GameStateBase:__init()
    BaseFSMState.__init(self)
end

function GameStateBase:__delete()
end

function GameStateBase:OnControllerGain()

end

function GameStateBase:OnControllerLost()
    
end