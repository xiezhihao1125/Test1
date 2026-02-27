--[[
EvtMsgSystemRegister 管理EvtMsgSystem实例的生命周期，负责将事件系统注册到IOC容器，并提供注销和资源清理机制
eventSystem EvtMsgSystem 事件系统单例实例
]]

local eventSystem = nil

-- Awake：注册到 IOC 容器
function Awake()
    if eventSystem ~= nil then
        -- 确保事件系统只被创建一次
        return
    end
    
    -- 初始化系统
    eventSystem = EvtMsgSystem.New()
    -- 注册到 IOC 容器
    IOCContainer:Register("EvtMsgSystem", eventSystem)
    print("[EvtMsgSystem] 已注册到 IOC 容器")
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "0",      -- template_frame_version: 模版框架版本号（框架层填0）
            "GamePlay", -- template_game_name: 模版玩法名称（框架层填GamePlay）
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "EvtMsgSystem" -- template_system_name: 模版系统名称
        )
    end
end

-- OnDestroy：释放系统
function OnDestroy()
    -- 确保资源正确释放，避免内存泄漏
    if eventSystem ~= nil then 
        -- 从IOC容器中移除事件系统注册
        IOCContainer:RemoveSystem("EvtMsgSystem")
        -- 释放事件系统实例引用
        eventSystem:Delete()
        eventSystem = nil
    end
end
