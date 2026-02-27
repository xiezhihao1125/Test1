--[[
Unity Utility 包装器
用途：将 UnityUtility 中的函数封装为工具对象

注意：UnityUtility 原始文件应该在此之前加载
]]

-- 创建包装对象（假设 UnityUtility 已经加载）
UnityUtil = {}

-- 包装 Unity 相关函数（根据实际内容调整）
if type(UnityRaycast) == "function" then
    UnityUtil.Raycast = UnityRaycast
end

