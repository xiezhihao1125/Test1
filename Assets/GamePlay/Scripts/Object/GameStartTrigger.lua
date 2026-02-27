--[[
游戏开始按钮：LobbyGameStartBtn
用途：处理游戏开始按钮点击逻辑
]]

-- 按钮点击事件
function OnInteractorButtonClick()
    -- 获取 LobbySystem
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then return end
    
    -- 设置进入游玩次数
    gameLogicSystem:SetPlayTimes(gameLogicSystem:GetPlayTimes() + 1)
    -- 请求进入局内（添加 GameEntry Buff，实际切换由 Buff 触发）
    gameLogicSystem:ApplyGameEntryBuff()
end