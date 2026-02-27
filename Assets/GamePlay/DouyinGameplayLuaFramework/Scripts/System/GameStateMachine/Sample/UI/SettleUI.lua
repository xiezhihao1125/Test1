---@var settleText:UnityEngine.UI.Text
---@end

function OnEnable()
    -- 监听胜者变化
    SampleGame.syncWinerActorID:OnValueChange(OnWinerChange)
    -- 更新胜者变化
    OnWinerChange()
end

function OnWinerChange()
    local winerID = SampleGame.syncWinerActorID:GetValue()
    local actor = DouyinActorService.GetLocalActor()
    if actor == nil or winerID == 0 then
        settleText.text = ""
        return
    end

    if actor.actorID == winerID then
        settleText.text = "成功"
    else
        settleText.text = "失败"
    end
end