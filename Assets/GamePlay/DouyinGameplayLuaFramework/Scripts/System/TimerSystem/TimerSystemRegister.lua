---@end

---@type TimerSystem
local timerSystem=nil

function Awake()
    if timerSystem ~= nil then
        return
    end

    timerSystem = TimerSystem.New()
    IOCContainer:Register("TimerSystem", timerSystem)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "0",      -- template_frame_version: 模版框架版本号（框架层填0）
            "GamePlay", -- template_game_name: 模版玩法名称（框架层填GamePlay）
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "TimerSystem" -- template_system_name: 模版系统名称
        )
    end
end

function OnDestroy()
    if timerSystem ~= nil then
        IOCContainer:RemoveSystem("TimerSystem")
        timerSystem:Delete()
        timerSystem = nil
    end
end

function Update()
    if timerSystem ~= nil then
        timerSystem:UpdateHandle()
    end
end