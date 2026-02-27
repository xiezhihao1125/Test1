---@class PlayerStateBase:BaseFSMState
PlayerStateBase = BaseClass:DefineClass("PlayerStateBase", BaseFSMState)

function PlayerStateBase:__init(owner)
    BaseFSMState.__init(self)
    ---@type DouyinScript
    self.owner = owner
end

function PlayerStateBase:__delete()
    self.owner = nil
end

function PlayerStateBase:OnControllerGain()

end

function PlayerStateBase:OnControllerLost()

end

function PlayerStateBase:OnActorLoaded()

end