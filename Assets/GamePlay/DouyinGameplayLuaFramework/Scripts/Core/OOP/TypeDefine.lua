--[[
OOP 类型定义（TypeDefine）
用途：为 OOP 系统统一约束 3 种类型的常量标识。

使用说明：
1. BaseClass 定义的类，其表上会带有 __ctype = ClassType.class。
2. 通过类 New 创建的实例，实例表会带有 __ctype = ClassType.instance。
3. 接口表（如 IBaseClass）会带有 __ctype = ClassType.interface。
   这些标识仅用于断言与类型判断，实际运行时不影响行为。
]]
-- OOP自定义类型枚举（与IBaseClass共用，确保类型标识统一）
ClassType = {
    class = 1,       -- 类类型（如Player、NPC）
    instance = 2,    -- 实例类型（如player1、npc01）
    interface = 3    -- 接口类型（如IBaseClass）
}