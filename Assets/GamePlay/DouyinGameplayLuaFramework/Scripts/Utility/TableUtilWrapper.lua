--[[
Table Utility 包装器
用途：将 TableUtility 中的 table 扩展封装为工具对象

注意：TableUtility 原始文件应该在此之前加载
]]

-- 创建包装对象（假设 TableUtility 已经加载）
TableUtil = {}

-- 包装 table 扩展方法
TableUtil.TryGetValue = table.TryGetValue
TableUtil.TryRemoveValue = table.TryRemoveValue
TableUtil.TryGetKey = table.TryGetKey

