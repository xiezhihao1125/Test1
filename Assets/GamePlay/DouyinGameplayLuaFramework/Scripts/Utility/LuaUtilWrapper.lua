--[[
Lua Utility 包装器
用途：将 LuaUtility 中的全局函数封装为工具对象

注意：LuaUtility 原始文件应该在此之前加载
]]

-- 创建包装对象（假设 LuaUtility 已经加载）
LuaUtil = {}

-- 包装所有全局函数（如果在全局作用域存在）
LuaUtil.SafePack = SafePack
LuaUtil.SafeUnpack = SafeUnpack
LuaUtil.ConcatSafePack = ConcatSafePack
LuaUtil.Bind = Bind
LuaUtil.BindCallback = BindCallback
LuaUtil.ToBoolean = ToBoolean
LuaUtil.DeepCopy = DeepCopy
LuaUtil.Serialize = Serialize
LuaUtil.split = split
