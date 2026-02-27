--[[
Json 工具包装器
用途：将 json 小写方法包装为大写方法
]]

-- 注意：Json 原始文件应该在此之前加载
-- 确保 Json 对象有正确的方法名（小写 -> 大写映射）
if Json then
    -- Json 对象的方法是小写（json.encode, json.decode）
    -- 映射为大写方法（Json.Encode, Json.Decode）
    if type(Json.encode) == "function" then
        Json.Encode = Json.encode
    end
    if type(Json.decode) == "function" then
        Json.Decode = Json.decode
    end
    
    print("[JsonWrapper] Json 方法包装完成")
else
    print("[JsonWrapper] 警告：Json 对象未加载")
end

