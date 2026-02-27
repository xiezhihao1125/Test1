--[[
关卡系统注册脚本：LevelSystemRegister
用途：作为抖音脚本挂在场景节点上，负责：
1. 在 Awake 中创建 LevelSystem 实例并注册到 IOC 容器
2. 在 Start/OnDestroy 中转发生命周期给 LevelSystem
逻辑实现全部在 `LevelSystem.lua` 中的 `LevelSystem` 类里完成。
]]

local levelSystem = nil

function Awake()
    if levelSystem ~= nil then return end
    levelSystem = LevelSystem.New()
    IOCContainer:Register("LevelSystem", levelSystem)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "0",      -- template_frame_version: 模版框架版本号（框架层填0）
            "GamePlay", -- template_game_name: 模版玩法名称（框架层填GamePlay）
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "LevelSystem" -- template_system_name: 模版系统名称
        )
    end
end

function Start()
    if levelSystem then
        levelSystem:Start()
    end
end

function OnDestroy()
    if levelSystem ~= nil then
        IOCContainer:RemoveSystem("LevelSystem")
        levelSystem:Delete()
        levelSystem = nil
    end
end

