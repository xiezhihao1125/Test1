--[[
新手引导系统注册脚本：TutorialSystemRegister
用途：作为抖音脚本挂在场景节点上，只负责：
1. 接收 Unity Inspector 中配置的外部引用（引导特效数组等）
2. 在 Awake 中创建 TutorialSystem 实例并注册到 IOC 容器
3. 在 Start/OnDestroy 中转发生命周期给 TutorialSystem
逻辑实现全部在 `TutorialSystem.lua` 中的 `TutorialSystem` 类里完成，这里不写面向对象方法。
]]

-- 外部配置（由 Unity Inspector 赋值）
-- 新手引导提示特效数组（索引与步骤对应）
---@var effectGos:UnityEngine.GameObject[]
---@end

local tutorialSystem = nil

function Awake()
    if tutorialSystem ~= nil then return end
    tutorialSystem = TutorialSystem.New()
    IOCContainer:Register("TutorialSystem", tutorialSystem)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "1.0.0",  -- template_frame_version: 模版框架版本号（可根据实际情况调整）
            "sim",    -- template_game_name: 模版玩法名称
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "TutorialSystem" -- template_system_name: 模版系统名称
        )
    end
end

function Start()
    if tutorialSystem then
        tutorialSystem:Start(effectGos)
        tutorialSystem:InitializeTutorial()
        
        local uiSystem = GetSys("UISystem")
        if uiSystem then
            uiSystem:OpenUI("Panel_Guide", 10)
        end
    end
end

function OnDestroy()
    if tutorialSystem ~= nil then
        IOCContainer:RemoveSystem("TutorialSystem")
        tutorialSystem:Delete()
        tutorialSystem = nil
    end
end
