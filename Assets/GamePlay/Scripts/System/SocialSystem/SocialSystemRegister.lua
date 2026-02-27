local socialSystem = nil

--- Awake：注册到 IOC 容器
function Awake()
    print("[SocialSystemRegister] Awake 被调用")
    
    if socialSystem ~= nil then
        -- 确保UI系统只被创建一次，实现单例模式
        print("[SocialSystemRegister] WARN: SocialSystem 已存在，跳过重复创建")
        return
    end

    -- 初始化社交系统实例（具体按钮由 MainPanel 提供）
    socialSystem = SocialSystem:New()
    -- 注册到 IOC 容器
    IOCContainer:Register("SocialSystem", socialSystem)
    print("[SocialSystemRegister] SocialSystem 已创建并注册到 IOC 容器")
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "1.0.0",  -- template_frame_version: 模版框架版本号（可根据实际情况调整）
            "sim",    -- template_game_name: 模版玩法名称
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "SocialSystem" -- template_system_name: 模版系统名称
        )
    end
end

--- OnDestroy：释放系统
function OnDestroy()
    -- 确保资源正确释放，避免内存泄漏
    if socialSystem ~= nil then 
        -- 从IOC容器中移除社交系统注册
        IOCContainer:RemoveSystem("SocialSystem")
        -- 释放社交系统实例引用
        socialSystem:Delete()
        socialSystem = nil
    end
end
