--[[
-- 状态机接口类：IBaseFSM
-- 作用：定义状态机的核心能力契约，规范状态管理、切换、轮询等基础逻辑
-- 依赖：TypeDefine（获取接口类型标识）
--]]

IBaseFSM = {
    __cname = "IBaseFSM",
    __ctype = ClassType.interface
}

--- 初始化状态机（对应__init）
function IBaseFSM:Initialize()
    error(string.format("类[%s]未实现IBaseFSM:Initialize", self.__cname or "未知"))
end

--- 释放状态机资源（对应__delete）
function IBaseFSM:Release()
    error(string.format("类[%s]未实现IBaseFSM:Release", self.__cname or "未知"))
end

--- 添加状态
---@param fsmState IBaseFSMState 状态实例（需实现IBaseFSMState接口）
---@return boolean 添加成功返回true
function IBaseFSM:AddState(fsmState)
    error(string.format("类[%s]未实现IBaseFSM:AddState", self.__cname or "未知"))
end

--- 启动状态机（进入初始状态）
---@param stateId any 初始状态ID
---@return boolean 启动成功返回true
function IBaseFSM:Start(stateId)
    error(string.format("类[%s]未实现IBaseFSM:Start", self.__cname or "未知"))
end

--- 切换状态
---@param stateId any 目标状态ID
---@return boolean 切换成功返回true
function IBaseFSM:ChangeState(stateId)
    error(string.format("类[%s]未实现IBaseFSM:ChangeState", self.__cname or "未知"))
end

--- 状态机轮询（驱动当前状态更新）
function IBaseFSM:Update()
    error(string.format("类[%s]未实现IBaseFSM:Update", self.__cname or "未知"))
end

--- 校验类是否完整实现接口
---@param class_type table 待校验类
function IBaseFSM:CheckImplements(class_type)
    assert(class_type and class_type.__ctype == ClassType.class, "校验失败：输入非有效类")
    local unimplemented = {}
    for k, v in pairs(IBaseFSM) do
        if k ~= "__cname" and k ~= "__ctype" and type(class_type[k]) ~= "function" then
            table.insert(unimplemented, k)
        end
    end
    if #unimplemented > 0 then
        error(string.format("类[%s]未实现IBaseFSM接口方法：%s", class_type.__cname, table.concat(unimplemented, ",")))
    end
end