---@class GameReadyState:GameStateBase
GameReadyState = BaseClass:DefineClass("GameReadyState", GameStateBase)

function GameReadyState:__init()
    GameStateBase.__init(self)
    self.stateId = GameStateType.Ready
end

function GameReadyState:__delete()
end

function GameReadyState:OnEnter()
    if SampleGame.LocalIsController() then
        self:OnControllerGain()
    end
end

function GameReadyState:OnExit()
    self:OnControllerLost()
end

function GameReadyState:OnUpdate()
    if SampleGame.LocalIsOwner() then
        SampleGame.OwnerSyncToPlayState()
    end
end

function GameReadyState:OnControllerGain()
    SampleGame.readyUI.gameObject:SetActive(true)
end

function GameReadyState:OnControllerLost()
    SampleGame.readyUI.gameObject:SetActive(false)
end