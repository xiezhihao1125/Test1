--外部配置
---@var configAssetsDict:Dictionary<string, UnityEngine.TextAsset>
---@end

local configSystem = nil

--- 自动注册到 ConfigSystem
function RegisterToConfigSystem(modelName, config, configKey)
    print("[ConfigSystem] 加载"..modelName)
    local configData =  _G[modelName].New(config.text, configKey)
    if not configData then
        print("[ConfigSystem] 加载失败失败"..modelName)
        return
    end
    
    configSystem:RegisterConfigData(modelName, configData)
    print("[ConfigSystem] 加载成功"..modelName)
end

--- Awake：注册到 IOC 容器
function Awake()
    if configSystem ~= nil then
         -- 确保配置系统只被创建一次
        return
    end
    -- 初始化配置系统实例
    configSystem = ConfigSystem.New()
    IOCContainer:Register("ConfigSystem", configSystem)
    print("[ConfigSystem] 已注册到 IOC 容器")

    -- 处理传入的配置资源数组
    if configAssetsDict ~= nil then
        configAssetsDict:ForEach(function(value, key)
            local baseName = string.match(key, "^(.+)%.[^%.]+$") or key
            local extName = string.match(key, "%.([^%.]+)$")
            RegisterToConfigSystem(baseName, value, extName)
        end)
    end
    print(string.format("[ConfigSystem] 加载完成"))
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "0",      -- template_frame_version: 模版框架版本号（框架层填0）
            "GamePlay", -- template_game_name: 模版玩法名称（框架层填GamePlay）
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "ConfigSystem" -- template_system_name: 模版系统名称
        )
    end
end

--- OnDestroy：释放系统
function OnDestroy()
     -- 确保资源正确释放，避免内存泄漏
    if configSystem ~= nil then 
        -- 从IOC容器中移除配置系统注册
        IOCContainer:RemoveSystem("ConfigSystem")
        -- 释放配置系统实例引用
        configSystem:Delete()
        configSystem = nil
    end
end