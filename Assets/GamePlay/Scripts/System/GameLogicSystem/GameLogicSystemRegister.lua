--[[
局内逻辑系统注册脚本：GameLogicSystemRegister
用途：作为抖音脚本挂在场景节点上，只负责：
1. 接收 Unity Inspector 中配置的外部引用（起点终点、CoinCreator 等）
2. 在 Awake 中创建 GameLogicSystem 实例并注册到 IOC 容器
3. 在 Start/OnDestroy/LateUpdate 中转发生命周期给 GameLogicSystem
逻辑实现全部在 `GameLogicSystem.lua` 中的 `GameLogicSystem` 类里完成，这里不写面向对象方法。
]]

-- 外部配置（由 Unity Inspector 赋值）
---CoinCreator脚本实例
---@var coinCreator:DouyinScript 
---FlightRuntime脚本实例
---@var flightRuntime:DouyinScript 
---MultiplierManager脚本实例
---@var multiplierManager:DouyinScript 
---@end

local gameLogicSystem = nil

function Awake()
    if gameLogicSystem ~= nil then return end
    gameLogicSystem = GameLogicSystem:New()
    IOCContainer:Register("GameLogicSystem", gameLogicSystem)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "1.0.0",  -- template_frame_version: 模版框架版本号（可根据实际情况调整）
            "sim",    -- template_game_name: 模版玩法名称
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "GameLogicSystem" -- template_system_name: 模版系统名称
        )
    end
end

function Start()
    if gameLogicSystem ~= nil then
        gameLogicSystem:Start(coinCreator, flightRuntime, multiplierManager)
    end
end

function OnDestroy()
    if gameLogicSystem ~= nil then 
        IOCContainer:RemoveSystem("gameLogicSystem")
        gameLogicSystem:__delete()
        gameLogicSystem = nil
    end
end

function LateUpdate()
    if gameLogicSystem ~= nil then
        gameLogicSystem:LateUpdate()
    end
end



