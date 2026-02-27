---@var readyButton:UnityEngine.UI.Button
---@var readyText:UnityEngine.UI.Text
---@end

function OnEnable()
    -- 监听人数变化
    SampleGame.syncActorPoints:OnValueChange(OnActorsChange)
    -- 更新人数变化
    OnActorsChange()
end

function Start()
    -- 监听点击事件
    readyButton.onClick:AddListener(function()
        local actor = DouyinActorService.GetLocalActor()
        if actor ~= nil then
            SampleGame.OwnerSyncAddActorID(actor.actorID)
        end
    end)
end

function OnActorsChange()
    readyText.text = "已准备人数：" .. tostring(SampleGame.syncActorPoints:Count())

    local ready = SampleGame.LocalIsPlaying()
    readyButton.interactable = not ready
end 