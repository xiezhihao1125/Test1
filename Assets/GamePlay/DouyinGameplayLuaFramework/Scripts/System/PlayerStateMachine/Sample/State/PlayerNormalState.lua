---@class PlayerNormalState:PlayerStateBase
PlayerNormalState = BaseClass:DefineClass("PlayerNormalState", PlayerStateBase)

function PlayerNormalState:__init(owner)
    PlayerStateBase.__init(self, owner)
    self.stateId = PlayerStateType.Normal
end

function PlayerNormalState:__delete()
end

function PlayerNormalState:OnEnter()
    if self.owner.ControllerIsLocal() then
        self:OnControllerGain()
    end
end

function PlayerNormalState:OnExit()
    if self.owner.ControllerIsLocal() then
        self:OnControllerLost()
    end
end

function PlayerNormalState:OnUpdate()

end

function PlayerNormalState:OnControllerGain()
    SamplePlayerManager.startUI.gameObject:SetActive(true)
    SamplePlayerManager.startUI.script.SetPlayer(self.owner)
end

function PlayerNormalState:OnControllerLost()
    SamplePlayerManager.startUI.gameObject:SetActive(false)
end