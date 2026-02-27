-- 1. 加载工具管理器
require "UtilsManager"

-- 2. 加载工具文件（这些文件会直接执行并定义全局变量）
require "Json"
require "JsonWrapper"  -- 包装 Json 方法
require "ObjectPool"
require "LuaUtility"
require "TableUtility"
require "tprint"
require "UnityUtility"
require "LuaUtilWrapper"
require "TableUtilWrapper"
require "TPrintWrapper"
require "UnityUtilWrapper"
require "GameObjectPool"

-- 3. 注册所有工具到 UtilManager
if UtilManager then
    if Json then
        UtilManager:RegisterUtil("Json", Json)
    end
    if ObjectPool then
        UtilManager:RegisterUtil("ObjectPool", ObjectPool)
    end
    if LuaUtil then
        UtilManager:RegisterUtil("LuaUtil", LuaUtil)
    end
    if TableUtil then
        UtilManager:RegisterUtil("TableUtil", TableUtil)
    end
    if TPrintUtil then
        UtilManager:RegisterUtil("TPrintUtil", TPrintUtil)
    end
    if UnityUtil then
        UtilManager:RegisterUtil("UnityUtil", UnityUtil)
    end
    if GameObjectPool then
        UtilManager:RegisterUtil("GameObjectPool", GameObjectPool)
    end
    
    print("[UtilsInit] 所有工具注册完成")
end