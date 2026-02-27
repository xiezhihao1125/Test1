-- 外部配置
---@var backgroundMusicMap:Dictionary<string, UnityEngine.AudioClip>  --背景音乐资源表，键为字符串资源名
---@var sfxMap:Dictionary<string, UnityEngine.AudioClip>              --音效资源表，键为字符串资源名
---@var audioSources:UnityEngine.AudioSource[]      --音频组件
---end

local audioSystem = nil

--- 脚本唤醒时执行的初始化函数
--- @description 创建音频系统实例并注册到IOC容器
function Awake()
    if audioSystem ~= nil then
        -- 确保音频系统只被创建一次
        return
    end
    
    -- 初始化音频系统
    audioSystem = AudioSystem.New(backgroundMusicMap, sfxMap, audioSources)
    -- 注册到IOC容器，供其他系统使用
    IOCContainer:Register("AudioSystem", audioSystem)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "0",      -- template_frame_version: 模版框架版本号（框架层填0）
            "GamePlay", -- template_game_name: 模版玩法名称（框架层填GamePlay）
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "AudioSystem" -- template_system_name: 模版系统名称
        )
    end
end

--- 脚本销毁时执行的清理函数
--- @description 释放音频系统资源并从IOC容器中移除注册
function OnDestroy()
    -- 确保资源正确释放，避免内存泄漏
    if audioSystem ~= nil then 
        -- 从IOC容器中移除音频系统注册
        IOCContainer:RemoveSystem("AudioSystem")
        -- 释放音频系统实例引用
        audioSystem:Delete()
        audioSystem = nil
    end
end
