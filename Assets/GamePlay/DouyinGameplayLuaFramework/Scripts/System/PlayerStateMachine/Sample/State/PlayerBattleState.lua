---@class PlayerBattleState:PlayerStateBase
PlayerBattleState = BaseClass:DefineClass("PlayerBattleState", PlayerStateBase)

function PlayerBattleState:__init(owner)
    PlayerStateBase.__init(self, owner)
    self.stateId = PlayerStateType.Battle
end

function PlayerBattleState:__delete()
end

function PlayerBattleState:OnEnter()
    if self.owner.ControllerIsLocal() then
        self:OnControllerGain()
    end
end

function PlayerBattleState:OnExit()
    if self.owner.ControllerIsLocal() then
        self:OnControllerLost()
    end
end

function PlayerBattleState:OnUpdate()

end

function PlayerBattleState:OnControllerGain()
    SamplePlayerManager.battleUI.gameObject:SetActive(true)
    SamplePlayerManager.battleUI.script.SetPlayer(self.owner)
end

function PlayerBattleState:OnControllerLost()
    SamplePlayerManager.battleUI.gameObject:SetActive(false)
end