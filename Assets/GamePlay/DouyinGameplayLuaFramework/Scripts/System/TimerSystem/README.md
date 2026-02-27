# TimerSystem 定时器系统

## 1. 简介

TimerSystem是一个基于Lua的轻量级定时器系统，用于在Unity项目中管理和调度定时任务。它提供了简单易用的接口，支持一次性和循环定时器，并具有缓存池优化以提高性能。

## 2. 功能特点

- ✅ 支持一次性定时器和循环定时器
- ✅ 支持暂停、恢复、停止、复位操作
- ✅ 支持使用`deltaTime`或`unscaledDeltaTime`定时
- ✅ 内置缓存池优化，减少频繁创建和销毁对象的开销
- ✅ 采用弱引用设计，不会影响目标对象的垃圾回收

## 3. 系统结构

```
TimerSystem/
├── TimerSystem.lua      # 定时器系统核心实现
├── Timer.lua            # 定时器类定义
├── TimerSystemRegister.lua  # 系统注册和生命周期管理
└── Sample/
    └── TimerSample.lua  # 定时器使用示例
```

## 4. 核心类说明

### 4.1 TimerSystem

定时器系统管理类，负责定时器的创建、回收、缓存和调度。

#### 主要接口

```lua
--- 获取定时器
---@param delay number 时长（秒）
---@param func function 回调函数
---@param obj table 回传对象（作为回调函数的第一个self参数）
---@param once boolean 是否是一次性定时（默认为false）
---@param unscaled boolean 是否采用unscaledDeltaTime定时（默认为false）
function TimerSystem:GetTimer(delay, func, obj, once, unscaled)
```

### 4.2 Timer

定时器类，负责单个定时任务的定时和回调。

#### 主要接口

```lua
--- 启动定时
function Timer:Start()

--- 暂停定时
function Timer:Pause()

--- 恢复定时
function Timer:Resume()

--- 停止定时（停止后会被系统回收，引用应置空）
function Timer:Stop()

--- 复位定时（刷新倒定时，不改变启动状态）
function Timer:Reset()
```

## 5. 使用方法

### 5.1 基本使用

```lua
-- 获取定时器系统实例
local timerSystem = IOCContainer:GetSystem("TimerSystem")

-- 定时器回调，注意不要使用临时函数（匿名函数），可能会被gc导致无法执行回调逻辑！！！
function TimerCallback()
    print("一次性定时器回调执行")
end

-- 定时器回调，注意不要使用临时函数（匿名函数），可能会被gc导致无法执行回调逻辑！！！
function LoopTimerCallback()
    print("循环定时器回调执行")
end

-- 创建一次性定时器
local timer = timerSystem:GetTimer(2, TimerCallback, nil, true)
timer:Start()

-- 创建循环定时器
local loopTimer = timerSystem:GetTimer(1, LoopTimerCallback, nil, false)
loopTimer:Start()

-- 暂停循环定时器
loopTimer:Pause()

-- 恢复循环定时器
loopTimer:Resume()

-- 复位循环定时器
loopTimer:Reset()
```

### 5.2 带对象的回调

```lua
local MyClass = {
    count = 0
}

function MyClass:OnTimer()
    self.count = self.count + 1
    print("对象回调执行次数:", self.count)
end

local timerSystem = IOCContainer:GetSystem("TimerSystem")
local timer = timerSystem:GetTimer(1, MyClass.OnTimer, MyClass, false)
timer:Start()
```


## 6. 示例

### 6.1 本地定时器：能量恢复系统

TimerSample.lua演示了如何使用TimerSystem实现一个能量恢复系统，包括：

- 离线能量恢复计算
- 在线能量恢复定时
- 能量增减处理

### 6.2 同步计时器：实践建议

在ShareMode网络模型下，由于网络环境复杂，权威主机端的状态具有不确定性，**不建议**在主机端使用TimerSystem计时处理同步逻辑。推荐参考示例代码：GameStateMachine/Sample/SampleGame.lua，以实现更稳定的同步计时，实现思路如下：

- 同步变量设计：
   - 使用`syncStateType`同步变量管理游戏状态（Ready/Battle/Settle）
   - 使用`syncStateTimer`同步变量存储倒计时结束的目标时间戳
- 权威主机端计时：
   - 以SampleGame场景对象的Owner作为权威主机端，只有Owner可以操作同步变量
   - Owner在战斗状态`GameBattleState`的`OnUpdate`方法中，持续检查游戏结束条件，满足条件后将`syncStateTimer`设置为当前服务器时间戳+计时时间
   - Owner在结算状态`GameSettleState`的`OnUpdate`方法中，持续检查当前服务器时间戳是否大于等于`syncStateTimer`的值，判定计时结束
- 客户端同步：
   - 所有客户端通过监听`syncStateType`的`OnValueChange`事件来同步游戏状态
   - 客户端可以根据`syncStateTimer`计算剩余倒计时时间并显示在UI上


## 7. 注意事项

1. **定时器精度**：
   - 定时器并非精确定时，误差范围与帧率相关
2. **临时对象处理**：
   - 定时器使用弱引用，不会持有对象引用
   - 慎用临时函数和闭包，需外部自行维护引用以保障生命周期
   - 临时对象可能会被GC回收，导致定时器失效
3. **定时器停止**：
   - 调用`Timer:Stop()`后，定时器会被系统回收
   - 停止后应将引用置空，避免使用无效引用
4. **性能优化**：
   - 系统已内置缓存池优化，频繁创建和销毁定时器不会有明显性能问题
   - 但仍建议合理使用定时器数量，避免过度使用
        