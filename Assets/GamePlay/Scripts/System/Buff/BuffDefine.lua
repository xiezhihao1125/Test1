---@class BuffType 流程类型
BuffType = {
    None = 0,
    Fly = 1,
    HandInHand = 2,
    PersonInteraction = 3,
    Swimming = 4,
    SpeedUp = 5,
    Inoperable = 6,
    Translate = 7,
    Seat = 8,
    Sitout = 9,         --观战buff
    Grab = 10,          --抓捕buff
    Flee = 11,          --躲藏buff
    FleeCamera = 12,    ---自由相机buff

    -- SpecificCode
    Aircraft = 100,         --飞行器buff
    FlyingPartner = 101,    --飞行伙伴buff
    GameEntry = 102,        --进入关卡状态
}
