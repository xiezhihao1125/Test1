--[[
引导面板：GuidePanel（挂在 Panel_Guide 上）
职责：
- 处理开始按钮的点击逻辑
- 处理关闭按钮的点击逻辑
]]

---@var startBtn:UnityEngine.UI.Button
---@var Btn_CloseGuide1:UnityEngine.UI.Button
---@var Btn_CloseGuide2:UnityEngine.UI.Button
---@end

local function OnStartButtonClick()
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then return end
    
    local playTimes = gameLogicSystem:GetPlayTimes()
    local guideType = playTimes > 0 and "second_in_level" or "first_in_level"

    if not isSecondGameStart then
        gameLogicSystem:SetPlayTimes(gameLogicSystem:GetPlayTimes() + 1)
        gameLogicSystem:ApplyGameEntryBuff()
        -- 关闭GuidePanel
        local uiSystem = GetSys("UISystem")
        if uiSystem then
            uiSystem:CloseUI("Panel_Guide")
        end
    end
    
    if EventTrackingManager then
        EventTrackingManager:GetInstance():GuideFlow(guideType, "click")
    end
end

local function OnCloseButtonClick()
    local uiSystem = GetSys("UISystem")
    if uiSystem then
        uiSystem:CloseUI("Panel_Guide")
    end
end

function Awake()
    if startBtn then
        startBtn.onClick:AddListener(OnStartButtonClick)
    end
    if Btn_CloseGuide1 then
        Btn_CloseGuide1.onClick:AddListener(OnCloseButtonClick)
    end
    if Btn_CloseGuide2 then
        Btn_CloseGuide2.onClick:AddListener(OnCloseButtonClick)
    end
end

function OnDestroy()
    if startBtn then
        startBtn.onClick:RemoveListener(startButtonListener)
    end
    if Btn_CloseGuide1 then
        Btn_CloseGuide1.onClick:RemoveListener(closeButtonListener1)
    end
    if Btn_CloseGuide2 then
        Btn_CloseGuide2.onClick:RemoveListener(closeButtonListener2)
    end
end