---@class GameSettleState:GameStateBase
GameSettleState = BaseClass:DefineClass("GameSettleState", GameStateBase)

function GameSettleState:__init()
    GameStateBase.__init(self)
    self.stateId = GameStateType.Settle
end

function GameSettleState:__delete()
end

function GameSettleState:OnEnter()
    if SampleGame.LocalIsPlaying() then
        self:OnControllerGain()
    end
end

function GameSettleState:OnExit()
    self:OnControllerLost()
end

function GameSettleState:OnUpdate()
    if SampleGame.LocalIsOwner() then
        SampleGame.OwnerSyncToReadyState()
    end
end

function GameSettleState:OnControllerGain()
    SampleGame.settleUI.gameObject:SetActive(true)
end

function GameSettleState:OnControllerLost()
    SampleGame.settleUI.gameObject:SetActive(false)
end