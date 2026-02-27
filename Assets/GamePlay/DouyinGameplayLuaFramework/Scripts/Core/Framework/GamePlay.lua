--[[
游戏启动器：GamePlay
用途：游戏的启动入口，负责初始化 IOC 容器和管理系统生命周期
同时集成 Model 层的管理功能（仅支持挂载组件方式）
重要：确保本脚本在 Unity Script Execution Order 中设置为最早执行
确保本 Awake 在所有其他脚本的 Awake 之前执行
]]--

function OnDestroy()
    -- 销毁所有系统和 Model
    if IOCContainer then
        IOCContainer:DestroyAllSystems()
        IOCContainer:DestroyAllModels()
        print("[GamePlay] OnDestroy：框架销毁完成")
    end
end