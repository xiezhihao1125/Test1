--[[
数据存储系统注册器：DataStoreSystemRegister
用途：管理 DataStoreSystem 实例的生命周期，负责将数据存储服务注册到 IOC 容器，并提供注销和资源清理机制

使用方式：
1. 将此脚本挂载到 Unity GameObject 上（建议挂载到 GamePlay 下）
2. 系统会在 Awake 时自动注册到 IOC 容器
3. 其他系统可通过 GetSys("DataStoreSystem") 获取实例

DataStoreSystemRegister 管理DataStoreSystem实例的生命周期，负责将数据存储服务注册到IOC容器，并提供注销和资源清理机制
dataStoreSystem DataStoreSystem 数据存储服务单例实例

]]



local dataStoreSystem = nil

--- Awake 生命周期方法：在 Unity 对象加载时调用，用于初始化和注册系统
function Awake()
    if dataStoreSystem ~= nil then
        -- 确保数据存储服务只被创建一次，实现单例模式
        print("[DataStoreSystemRegister:Awake] WARN: DataStoreSystem 已存在，跳过重复创建")
        return
    end

    -- 初始化数据存储服务实例（面向对象方式）
    dataStoreSystem = DataStoreSystem.New()
    
    -- 将数据存储服务注册到IOC容器，方便其他系统通过依赖注入获取
    IOCContainer:Register("DataStoreSystem", dataStoreSystem)
    print("[DataStoreSystemRegister:Awake] SUCCESS: DataStoreSystem 已注册到 IOC 容器")
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "0",      -- template_frame_version: 模版框架版本号（框架层填0）
            "GamePlay", -- template_game_name: 模版玩法名称（框架层填GamePlay）
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "DataStoreSystem" -- template_system_name: 模版系统名称
        )
    end
end

--- OnDestroy 生命周期方法：在 Unity 对象销毁时调用，用于释放资源
function OnDestroy()
    -- 确保资源正确释放，避免内存泄漏
    if dataStoreSystem ~= nil then 
        -- 从IOC容器中移除数据存储服务注册
        IOCContainer:RemoveSystem("DataStoreSystem")
        -- 释放数据存储服务实例引用（面向对象方式）
        dataStoreSystem:Delete()
        dataStoreSystem = nil
        print("[DataStoreSystemRegister:OnDestroy] INFO: DataStoreSystem 已从 IOC 容器移除并释放")
    end
end

