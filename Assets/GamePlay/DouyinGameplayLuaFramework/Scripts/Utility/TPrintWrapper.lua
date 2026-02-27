--[[
TPrint 包装器
用途：将 tprint 函数封装为工具对象

注意：tprint 原始文件应该在此之前加载
]]

-- 创建包装对象（假设 tprint 已经加载）
TPrintUtil = {}

-- 包装 tprint 函数
TPrintUtil.Print = tprint
TPrintUtil.TPrint = tprint  -- 别名

