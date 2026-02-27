--[[
-- 状态机状态基类：BaseFSMState（实现IBaseFSMState接口）
-- 作用：实现接口契约，提供状态机状态的基础逻辑，子类可基于此扩展
-- 依赖：需加载IBaseFSMState（接口）、BaseClass（基类）
--]]

-- 1. 创建BaseFSMState类（继承BaseClass，实现IBaseFSMState接口）
BaseFSMState = BaseClass:DefineClass("BaseFSMState")

-- 2. 复制IBaseFSMState接口的所有方法到BaseFSMState（绑定接口契约）
for method_name, method_func in pairs(IBaseFSMState) do
    if method_name ~= "__cname" and method_name ~= "__ctype" then
        BaseFSMState[method_name] = method_func
    end
end

--=========================================================================
-- 3. 覆盖实现IBaseFSMState接口的所有方法（保留原有逻辑）
--=========================================================================

--- 实现接口：Initialize（对应原__init）
---@param stateId any
---@param entryCondition function
function BaseFSMState:Initialize(stateId, entryCondition)
    -- 原有__init的逻辑：初始化状态标识和进入条件
    self.stateId = stateId
    self.entryCondition = entryCondition
end

--- 实现接口：SetEntryCondition（原逻辑不变）
---@param condition function
function BaseFSMState:SetEntryCondition(condition)
    self.entryCondition = condition
end

--- 实现接口：CheckEntryCondition（原逻辑不变）
---@return boolean
function BaseFSMState:CheckEntryCondition()
    if self.entryCondition ~= nil then
        return self.entryCondition()
    end
    return true -- 无条件时默认允许进入
end

--- 实现接口：OnEnter（原空实现保留，子类可重写）
function BaseFSMState:OnEnter()
    -- 空实现：留给子类扩展（如“玩家进入战斗状态时播放动画”）
end

--- 实现接口：OnExit（原空实现保留，子类可重写）
function BaseFSMState:OnExit()
    -- 空实现：留给子类扩展（如“玩家退出战斗状态时停止音效”）
end

--- 实现接口：OnUpdate（原空实现保留，子类可重写）
function BaseFSMState:OnUpdate()
    -- 空实现：留给子类扩展（如“战斗状态中每帧检测血量是否低于阈值”）
end

--- 实现接口：Release（对应原__delete）
function BaseFSMState:Release()
    -- 原有__delete的逻辑：清理资源
    self.stateId = nil
    self.entryCondition = nil
end

-- 构造函数 - 使用点号定义，会写入虚表
function BaseFSMState.__init(self, stateId, entryCondition)
    self.stateId = stateId
    self.entryCondition = entryCondition
end

-- 析构函数
function BaseFSMState:__delete()
    self:Release()
end