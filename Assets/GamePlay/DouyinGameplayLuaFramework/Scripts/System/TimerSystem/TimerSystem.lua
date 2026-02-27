---@class TimerSystem:BaseSystem
TimerSystem = BaseClass:DefineClass("TimerSystem", BaseSystem)

--- 构造函数
function TimerSystem:__init()
    ---@type table<Timer> 定时器缓存池
    self.pool = {}
    ---@type table<Timer,boolean> 激活的定时器列表
    self.activeTimers = {}
    ---@type table<Timer,boolean> 待添加的定时器列表
    self.toAddTimers = {}
end

--- 析构函数
function TimerSystem:__delete()
    self.pool = nil
    self.activeTimers = nil
    self.toAddTimers = nil
end

---@private function 延后回收定时器，必须全部更新完毕再回收，否则会有问题
---@param timers table<Timer,boolean>
function TimerSystem:DelayRecycle(timers)
    for timer, _ in pairs(timers) do
        if timer:IsOver() then
            timer:Stop()
            table.insert(self.pool, timer)
            timers[timer] = nil
        end
    end
end

---@private function 获取定时器
function TimerSystem:InnerGetTimer(delay, func, obj, once, unscaled)
    local timer = nil
    if table.length(self.pool) > 0 then
        timer = table.remove(self.pool)
        if delay and func then
            timer:Init(delay, func, obj, once, unscaled)
        end
    else
        timer = Timer.New(delay, func, obj, once, unscaled)
    end
    return timer
end

--- Update处理
function TimerSystem:UpdateHandle()
    for timer, _ in pairs(self.toAddTimers) do
        self.activeTimers[timer] = true
        self.toAddTimers[timer] = nil
    end
    for timer, _ in pairs(self.activeTimers) do
        timer:Update()
    end
    self:DelayRecycle(self.activeTimers)
end

--- 获取定时器
---@param delay number 时长，秒
---@param func function 回调函数
---@param obj table 回传对象，一般作为回调函数第一个self参数
---@param once boolean 是否是一次性计时
---@param unscaled boolean 是否采用unscaledDeltaTime计时
function TimerSystem:GetTimer(delay, func, obj, once, unscaled)
    local timer = self:InnerGetTimer(delay, func, obj, once, unscaled)
    self.toAddTimers[timer] = true
    return timer
end