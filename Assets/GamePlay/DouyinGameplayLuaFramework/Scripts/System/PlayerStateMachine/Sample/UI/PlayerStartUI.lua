---@var startButton:UnityEngine.UI.Button
---@end

local _player = nil

function SetPlayer(player)
    _player = player
end

function Start()
    -- 监听点击事件
    startButton.onClick:AddListener(function()
        if _player == nil then return end
        _player.OwnerSyncToBattleState()
    end)
end
