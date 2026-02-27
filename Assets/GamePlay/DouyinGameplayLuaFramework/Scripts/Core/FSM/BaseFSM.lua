---@class BaseFSM : IBaseFSM 明确实现IBaseFSM接口
BaseFSM = BaseClass:DefineClass("BaseFSM")

-- 复制接口方法到BaseFSM（绑定接口契约，未实现的方法会触发报错）
for method_name, method_func in pairs(IBaseFSM) do
    if method_name ~= "__cname" and method_name ~= "__ctype" then
        BaseFSM[method_name] = method_func
    end
end

--- 构造函数（内部初始化，对应接口的Initialize）
function BaseFSM:__init()
    self:Initialize() -- 调用接口方法，统一初始化入口
end

--- 析构函数（内部释放，对应接口的Release）
function BaseFSM:__delete()
    self:Release() -- 调用接口方法，统一释放入口
end

--=====================================
-- 实现IBaseFSM接口方法（复用原有逻辑）
--=====================================

--- 接口实现：初始化状态机
function BaseFSM:Initialize()
    ---@type table<any, IBaseFSMState> 兼容接口类型
    self.states = {}
    ---@type IBaseFSMState 兼容接口类型
    self.currentState = nil
end

--- 接口实现：释放状态机资源
function BaseFSM:Release()
    self.states = nil
    self.currentState = nil
end

--- 接口实现：添加状态（映射原有Add方法）
---@param fsmState IBaseFSMState 状态实例（需实现IBaseFSMState接口）
---@return boolean
function BaseFSM:AddState(fsmState)
    -- 复用原有Add方法的逻辑，参数类型自动兼容（BaseFSMState实现了IBaseFSMState）
    return self:Add(fsmState)
end

--- 原有添加状态方法（供接口方法调用）
---@param fsmState BaseFSMState
---@return boolean
function BaseFSM:Add(fsmState)
    if fsmState == nil or fsmState.stateId == nil then
        return false
    end
    if self.states[fsmState.stateId] ~= nil then
        return false
    end
    self.states[fsmState.stateId] = fsmState
    return true
end

--- 接口实现：启动状态机（直接复用原有逻辑）
---@param stateId any
---@return boolean
function BaseFSM:Start(stateId)
    local startState = self.states[stateId]
    if startState == nil then
        return false
    end
    self.currentState = startState
    self.currentState:OnEnter()
    return true
end

--- 接口实现：切换状态（映射原有Change方法）
---@param stateId any
---@return boolean
function BaseFSM:ChangeState(stateId)
    -- 复用原有Change方法的逻辑
    return self:Change(stateId)
end

--- 原有切换状态方法（供接口方法调用）
---@param stateId any
---@return boolean
function BaseFSM:Change(stateId)
    local targetState = self.states[stateId]
    if targetState == nil then
        return false
    end
    if self.currentState == targetState then
        return false
    end
    if not targetState:CheckEntryCondition() then
        return false
    end
    if self.currentState ~= nil then
        self.currentState:OnExit()
    end
    self.currentState = targetState
    self.currentState:OnEnter()
    return true
end

--- 接口实现：状态机轮询（直接复用原有逻辑）
function BaseFSM:Update()
    if self.currentState ~= nil then
        self.currentState:OnUpdate()
    end
end