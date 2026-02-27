---@end

local _energyRecoveryTimer = nil ---@type Timer
local _lastEnergyRecoveryTime = 0 -- 上次记录的恢复能量时间，从数据库读取
local _currentEnergy = 1 -- 上次记录的能量值（当前能量值），从数据库中读取
local _energyRecoveryInterval = 5 -- 能量恢复间隔，从配置表读取
local _maxEnergy = 100 -- 能量上限，从配置表读取

function Start()
    -- 假设上次回复能量时间在3秒前，实际项目中应该从数据库读取
    _lastEnergyRecoveryTime = GetServerTimestamp() - 3

    -- 登录后，处理离线能量恢复
    ProcessOfflineEnergyRecovery()
end

function Update()
    if UnityEngine.Input.GetKeyDown(UnityEngine.KeyCode.A) then
        print("测试获得能量+10")
        ModifyEnergy(10)
    elseif UnityEngine.Input.GetKeyDown(UnityEngine.KeyCode.D) then
        print("测试消耗能量-10")
        ModifyEnergy(-10)
    end
end

--- 处理离线能量恢复
function ProcessOfflineEnergyRecovery()
    if _currentEnergy >= _maxEnergy then
        return
    end

    -- 计算离线期间恢复的能量和剩余时间
    local currentTime = GetServerTimestamp()
    local timeElapsed = currentTime - _lastEnergyRecoveryTime
    local recoveredEnergy, remainingTime = math.modf(timeElapsed / _energyRecoveryInterval)

    -- 更新能量和恢复时间 TODO 写入数据库
    _currentEnergy = math.min(_currentEnergy + recoveredEnergy, _maxEnergy)
    _lastEnergyRecoveryTime = currentTime - remainingTime

    -- 如果能量未达到上限，启动恢复定时器
    if _currentEnergy < _maxEnergy then
        local delay = math.max(_energyRecoveryInterval - remainingTime, 0)
        StartEnergyRecoveryTimer(delay)
    end
end

--- 开始能量恢复定时器
---@param delay number 延迟时间（秒）
function StartEnergyRecoveryTimer(delay)
    local timerSystem = IOCContainer:GetSystem("TimerSystem") ---@type TimerSystem
    if timerSystem == nil then
        return nil
    end

    -- 先停止之前的定时器，避免重复
    if _energyRecoveryTimer ~= nil then
        _energyRecoveryTimer:Stop()
    end

    --- 开始定时器
    _energyRecoveryTimer = timerSystem:GetTimer(delay, OnEnergyRecoveryTimerComplete, nil, true, true)
    _energyRecoveryTimer:Start()
end

--- 能量恢复定时器完成回调
function OnEnergyRecoveryTimerComplete()
    -- 更新能量和恢复时间 TODO 写入数据库
    _currentEnergy = _currentEnergy + 1
    _lastEnergyRecoveryTime = GetServerTimestamp()

    -- 如果能量未达到上限，继续启动恢复定时器
    if _currentEnergy < _maxEnergy then
        StartEnergyRecoveryTimer(_energyRecoveryInterval)
    end
end

--- 增减能量
---@param deltaEnergy number 能量变化量（正数增加，负数减少）
function ModifyEnergy(deltaEnergy)
    -- 更新能量 TODO 写入数据库
    _currentEnergy = _currentEnergy + deltaEnergy
    _currentEnergy = math.max(0, math.min(_currentEnergy, _maxEnergy))

    -- 更新能量定时器状态
    if _currentEnergy >= _maxEnergy then
        -- 能量已达上限，停止定时器
        if _energyRecoveryTimer ~= nil then
            _energyRecoveryTimer:Stop()
            _energyRecoveryTimer = nil
        end
    else
        -- 能量未达上限，启动定时器
        if _energyRecoveryTimer == nil then
            StartEnergyRecoveryTimer(_energyRecoveryInterval)
        end
    end
end