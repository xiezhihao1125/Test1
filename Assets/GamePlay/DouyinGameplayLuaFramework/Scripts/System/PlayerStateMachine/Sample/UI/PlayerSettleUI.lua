---@var resultText:UnityEngine.UI.Text
---@var continueButton:UnityEngine.UI.Button
---@var quitButton:UnityEngine.UI.Button
---@end

local _player = nil

function SetPlayer(player)
    _player = player
    if _player == nil then return end
    -- 监听结果变化
    _player.syncResultID:OnValueChange(OnResultChange)
    -- 更新结果变化
    OnResultChange()
end

function Start()
    -- 监听点击事件
    continueButton.onClick:AddListener(function()
        if _player == nil then return end
        _player.OwnerSyncToBattleState()
    end)
    quitButton.onClick:AddListener(function()
        if _player == nil then return end
        _player.OwnerSyncToNormalState()
    end)
end

function OnResultChange()
    if _player == nil then return end
    resultText.text = "恭喜获得" .. tostring(_player.syncResultID:GetValue())
end
