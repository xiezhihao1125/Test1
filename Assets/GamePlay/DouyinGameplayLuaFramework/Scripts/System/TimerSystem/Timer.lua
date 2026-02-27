---@class Timer
Timer = BaseClass:DefineClass("Timer")

--- 构造函数
function Timer:__init(delay, func, obj, once, unscaled)
    -- 成员变量
    -- weak表，保证定时器不影响目标对象的回收
    self.target = setmetatable({}, { __mode = "v" })
    if delay and func then
        self:Init(delay, func, obj, once, unscaled)
    end
end

--- 初始化：与构造函数不同的是，在缓冲池取出时需要重新初始化
function Timer:Init(delay, func, obj, once, unscaled)
    assert(type(delay) == "number" and delay >= 0)
    assert(func ~= nil)
    -- 时长，秒
    self.delay = delay
    -- 回调函数
    self.target.func = func
    -- 回传对象，一般作为回调函数第一个self参数
    self.target.obj = obj
    -- 是否是一次性计时
    self.once = once
    -- 是否采用unscaledDeltaTime计时
    self.unscaled = unscaled
    -- 是否已经启用
    self.started = false
    -- 倒计时
    self.left = delay
    -- 是否已经结束
    self.over = false
    -- 回传对象是否为空
    self.obj_not_nil = obj and true or false
end

--- Update
function Timer:Update()
    if not self.started or self.over then
        return
    end

    local delta = not self.unscaled and UnityEngine.Time.deltaTime or UnityEngine.Time.unscaledDeltaTime
    self.left = self.left - delta
    local timeup = (self.left <= 0)

    if timeup then
        if self.target.func ~= nil then
            if not self.once then
                -- 说明：必须把上次计时“欠下”的时间考虑进来，否则会有误差
                self.left = self.delay + self.left
            else
                self.over = true
            end
            -- 说明：运行在保护模式，有错误也只是停掉定时器，不要让客户端挂掉
            local status, err
            if self.obj_not_nil then
                status, err = pcall(self.target.func, self.target.obj)
            else
                status, err = pcall(self.target.func)
            end
            if not status then
                self.over = true
                print("error", err)
            end
        else
            self.over = true
        end
    end
end

--- 启动计时
function Timer:Start()
    if self.over then
        print("error", "You can't start a overed timer, try add a new one!")
    end
    if not self.started then
        self.left = self.delay
        self.started = true
    end
end

--- 暂停计时
function Timer:Pause()
    self.started = false
end

--- 恢复计时
function Timer:Resume()
    self.started = true
end

--- 停止计时
function Timer:Stop()
    self.left = 0
    self.once = false
    self.target.func = nil
    self.target.obj = nil
    self.unscaled = false
    self.started = false
    self.over = true
end

--- 复位：如果计时器是启动的，并不会停止，只是刷新倒计时
function Timer:Reset()
    self.left = self.delay
end

--- 是否已经完成计时
function Timer:IsOver()
    -- 计时器初始化时一定会有回调函数，没有则认为已完成
    if self.target.func == nil then
        return true
    end
    -- 计时器初始化时有回传对象，但回调函数为空，说明回调函数已执行完毕，认为已完成
    if self.obj_not_nil and self.target.func == nil then
        return true
    end
    -- 已完成标识符
    return self.over
end