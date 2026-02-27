---@var battleButton:UnityEngine.UI.Button
---@var progressSlider:UnityEngine.UI.Slider
---@end

local _player = nil

function SetPlayer(player)
    _player = player
    if _player == nil then return end
    -- 监听进度变化
    player.syncProgress:OnValueChange(OnProgressChange)
    -- 更新进度变化
    OnProgressChange()
end

function Start()
    -- 监听点击事件
    battleButton.onClick:AddListener(function()
        if _player == nil then return end
        _player.OwnerSyncAddProgress(1)
    end)
end

function OnProgressChange()
    if _player == nil then return end
    -- 更新进度条
    progressSlider.value = _player.syncProgress:GetValue()
    -- 检查结束条件
    _player.OwnerSyncToSettleState()
end
