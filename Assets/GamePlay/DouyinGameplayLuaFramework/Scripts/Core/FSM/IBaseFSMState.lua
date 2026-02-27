--[[
-- 接口类：IBaseFSMState
-- 作用：定义状态机状态的核心能力契约，规范状态的初始化、条件管理、生命周期回调
-- 依赖：需加载TypeDefine（获取ClassType.interface标识）
-- 说明：所有状态机状态类（如BaseFSMState）需实现此接口
--]]

-- 定义接口类结构
IBaseFSMState = {
    __cname = "IBaseFSMState",          -- 接口名称
    __ctype = ClassType.interface,       -- 标记为接口类型（对应ClassType.interface=3）
}

--=========================================================================
-- 1. 初始化契约：对应BaseFSMState的__init，定义状态的初始化参数与逻辑
--=========================================================================
--- 初始化状态（接口核心契约）
---@param stateId any 状态唯一标识（如枚举、字符串）
---@param entryCondition function 进入状态的条件函数（返回boolean）
---@return void
function IBaseFSMState:Initialize(stateId, entryCondition)
    error(string.format("接口IBaseFSMState的Initialize方法未在类[%s]中实现", self.__cname or "未知类"))
end

--=========================================================================
-- 2. 进入条件管理契约：定义状态进入条件的设置与校验能力
--=========================================================================
--- 设置进入状态的条件函数（接口核心契约）
---@param condition function 条件函数（返回boolean，nil表示无条件）
---@return void
function IBaseFSMState:SetEntryCondition(condition)
    error(string.format("接口IBaseFSMState的SetEntryCondition方法未在类[%s]中实现", self.__cname or "未知类"))
end

--- 检查是否满足进入状态的条件（接口核心契约）
---@return boolean 满足条件返回true，否则返回false
function IBaseFSMState:CheckEntryCondition()
    error(string.format("接口IBaseFSMState的CheckEntryCondition方法未在类[%s]中实现", self.__cname or "未知类"))
end

--=========================================================================
-- 3. 状态生命周期契约：定义状态的进入、退出、轮询回调（状态机核心逻辑）
--=========================================================================
--- 状态进入时的回调（接口核心契约）
--- 作用：执行状态进入后的初始化逻辑（如开启计时器、注册事件）
---@return void
function IBaseFSMState:OnEnter()
    error(string.format("接口IBaseFSMState的OnEnter方法未在类[%s]中实现", self.__cname or "未知类"))
end

--- 状态退出时的回调（接口核心契约）
--- 作用：执行状态退出后的清理逻辑（如关闭计时器、解绑事件）
---@return void
function IBaseFSMState:OnExit()
    error(string.format("接口IBaseFSMState的OnExit方法未在类[%s]中实现", self.__cname or "未知类"))
end

--- 状态轮询时的回调（接口核心契约）
--- 作用：执行状态的帧更新逻辑（如状态切换判断、业务逻辑执行）
---@return void
function IBaseFSMState:OnUpdate()
    error(string.format("接口IBaseFSMState的OnUpdate方法未在类[%s]中实现", self.__cname or "未知类"))
end

--=========================================================================
-- 4. 资源释放契约：对应BaseFSMState的__delete，定义状态的资源清理逻辑
--=========================================================================
--- 释放状态资源（接口核心契约）
--- 作用：清理状态的成员变量、避免内存泄漏
---@return void
function IBaseFSMState:Release()
    error(string.format("接口IBaseFSMState的Release方法未在类[%s]中实现", self.__cname or "未知类"))
end

--=========================================================================
-- 接口辅助函数：校验类是否完整实现IBaseFSMState接口
--=========================================================================
--- 校验类是否实现了接口的所有方法
---@param class_type table 待校验的类（需为BaseClass创建的类，__ctype=ClassType.class）
---@return void 未完整实现则报错
function IBaseFSMState.CheckImplements(class_type)
    -- 第一步：校验输入是否为合法类
    assert(class_type and type(class_type) == "table", "校验失败：输入不是合法的类")
    assert(class_type.__ctype == ClassType.class, string.format("校验失败：[%s]不是普通类（__ctype=%s）",
            class_type.__cname or "未知类", class_type.__ctype))

    -- 第二步：遍历接口的所有方法，检查类是否实现
    local unimplemented = {}
    for method_name, _ in pairs(IBaseFSMState) do
        -- 跳过接口的元信息（__cname、__ctype），只校验方法
        if method_name ~= "__cname" and method_name ~= "__ctype" then
            -- 检查类是否有该方法，且方法类型为function
            if type(class_type[method_name]) ~= "function" then
                table.insert(unimplemented, method_name)
            end
        end
    end

    -- 第三步：若存在未实现的方法，报错提示
    if #unimplemented > 0 then
        error(string.format("类[%s]未完整实现IBaseFSMState接口，缺失方法：%s",
                class_type.__cname or "未知类", table.concat(unimplemented, ", ")))
    end

    print(string.format("类[%s]已完整实现IBaseFSMState接口", class_type.__cname or "未知类"))
end