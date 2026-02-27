---@class PlayerSettleState:PlayerStateBase
PlayerSettleState = BaseClass:DefineClass("PlayerSettleState", PlayerStateBase)

function PlayerSettleState:__init(owner)
    PlayerStateBase.__init(self, owner)
    self.stateId = PlayerStateType.Settle
    self.result = nil
end

function PlayerSettleState:__delete()
end

function PlayerSettleState:OnEnter()
    if self.owner.ControllerIsLocal() then
        self:OnControllerGain()
    end

    self:GenerateResult()
end

function PlayerSettleState:OnExit()
    if self.owner.ControllerIsLocal() then
        self:OnControllerLost()
    end

    if self.result ~= nil then
        UnityEngine.Object.Destroy(self.result)
        self.result = nil
    end
end

function PlayerSettleState:OnUpdate()

end

function PlayerSettleState:OnControllerGain()
    SamplePlayerManager.settleUI.gameObject:SetActive(true)
    SamplePlayerManager.settleUI.script.SetPlayer(self.owner)
end

function PlayerSettleState:OnControllerLost()
    SamplePlayerManager.settleUI.gameObject:SetActive(false)
end

function PlayerSettleState:OnActorLoaded()
    -- 玩家切换形象时，result模型会被一起销毁。需要重建
    -- 玩家断线重连时，底层也会调用此函数！所以重建前需要检查result是否被销毁了，避免重复创建
    if self.result == nil or self.result:IsNull() then
        self:GenerateResult()
    end
end

function PlayerSettleState:GenerateResult()
    local actor = self.owner.GetActor()
    if actor ~= nil then
        local resultID = self.owner.syncResultID:GetValue()
        if resultID == 1 then
            self.result = UnityEngine.GameObject.CreatePrimitive(UnityEngine.PrimitiveType.Cube)
        elseif resultID == 2 then
            self.result = UnityEngine.GameObject.CreatePrimitive(UnityEngine.PrimitiveType.Sphere)
        else
            self.result = UnityEngine.GameObject.CreatePrimitive(UnityEngine.PrimitiveType.Capsule)
        end
        self.result.transform.localScale = UnityEngine.Vector3(0.5, 0.5, 0.5)
        self.result.transform:SetParent(actor.gameObject.transform, true)
        self.result.transform.rotation = UnityEngine.Quaternion.identity
        self.result.transform.position = actor.gameObject.transform.position + UnityEngine.Vector3(0, 1, 0)
    end
    print("PlayerStateMachine Settle 结果创建", self.result.name)
end 