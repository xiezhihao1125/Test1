---@class GameBattleState:GameStateBase
GameBattleState = BaseClass:DefineClass("GameBattleState", GameStateBase)

function GameBattleState:__init()
    GameStateBase.__init(self)
    self.stateId = GameStateType.Battle
end

function GameBattleState:__delete()
end

function GameBattleState:OnEnter()
    if SampleGame.LocalIsPlaying() then
        self:OnControllerGain()
    end
end

function GameBattleState:OnExit()
    self:OnControllerLost()
end

function GameBattleState:OnUpdate()
    if SampleGame.LocalIsOwner() then
        SampleGame.OwnerSyncToSettleState()
    end
end

function GameBattleState:OnControllerGain()
    SampleGame.battleUI.gameObject:SetActive(true)
end

function GameBattleState:OnControllerLost()
    SampleGame.battleUI.gameObject:SetActive(false)
end