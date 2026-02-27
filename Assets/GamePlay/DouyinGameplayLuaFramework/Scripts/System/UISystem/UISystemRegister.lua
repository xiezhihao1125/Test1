---@var uiRegistry:Dictionary<string,UnityEngine.GameObject>
---@end
---@class UISystemRegister 管理UISystem实例的生命周期，负责将UI系统注册到IOC容器，并提供注销和资源清理机制
---@field uiSystem UISystem UI系统单例实例

local uiSystem = nil

function Awake()
    if uiSystem ~= nil then
        -- 确保UI系统只被创建一次，实现单例模式
        return
    end

    -- 初始化 UI 系统实例
    uiSystem = UISystem.New(uiRegistry);
    -- 将UI系统注册到IOC容器，方便其他系统通过依赖注入获取
    IOCContainer:Register("UISystem", uiSystem)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "0",      -- template_frame_version: 模版框架版本号（框架层填0）
            "GamePlay", -- template_game_name: 模版玩法名称（框架层填GamePlay）
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "UISystem" -- template_system_name: 模版系统名称
        )
    end
end

function OnDestroy()
    -- 确保资源正确释放，避免内存泄漏
    if uiSystem ~= nil then 
        -- 从IOC容器中移除UI系统注册
        IOCContainer:RemoveSystem("UISystem")
        -- 释放UI系统实例引用
        uiSystem:Delete()
        uiSystem = nil
    end
end