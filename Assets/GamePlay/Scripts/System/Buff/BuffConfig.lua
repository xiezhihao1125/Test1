-- Buff 叠加/互斥规则 - 不同MutexID的Buff可以叠加, 相同MutexID的Buff不能叠加
-- Buff 优先级规则 - 相同MutexID的Buff，优先级高的Buff会覆盖优先级低的Buff


--BuffConfig ID:配置索引\  MutexID：互斥ID  \Type：对应BuffDefine索引
BuffConfig = {
    [1] = {
        ID = 1,
        MutexID = 100,
        Priority = 1,
        Type = BuffType.Fly,
        Duration = 0,
        Data = {
        },
        Description = "悬浮状态",
    },
    [2] = {
        ID = 2,
        MutexID = 200,
        Priority = 1,
        Type = BuffType.HandInHand,
        Duration = 0,
        Data = {
        },
        Description = "牵手状态",
    },
    [3] = {
        ID = 2,
        MutexID = 100,
        Priority = 1,
        Type = BuffType.PersonInteraction,
        Duration = 0,
        Data = {
        },
        Description = "双人交互状态",
    },
    [4] = {
        ID = 2,
        MutexID = 100,
        Priority = 1,
        Type = BuffType.Swimming,
        Duration = 0,
        Data = {
        },
        Description = "游泳状态",
    },
    [5] = {
        ID = 5,
        MutexID = 200,
        Priority = 1,
        Type = BuffType.SpeedUp,
        Duration = 5,
        Data = {
            speedBoost = 2,
            speedAnimBoost = 1.5,
            ParticleKey = "UseProp",
        },
        Description = "速度加成",
    },
    [6] = {
        ID = 6,
        MutexID = 200,
        Priority = 1,
        Type = BuffType.Inoperable,
        Duration = 6,
        Data = {},
        Description = "禁止移动",
    },
    [7] = {
        ID = 7,
        MutexID = 100,
        Priority = 10,
        Type = BuffType.Translate,
        Duration = 0,
        Data = {
            speed = 0.7,
            AnimationClipKey = "Ejector",
            ParticleKey = "Ejector",
            ParticleActorKey = "EjectorActor",
        },
        Description = "从一个点位过渡到另一个点位",
    },
    [8] = {
        ID = 8,
        MutexID = 100,
        Priority = 1,
        Type = BuffType.Seat,
        Duration = 0,
        Data = {
        },
        Description = "坐下状态",
    },
    ---------------------========= Custom Buff =========-----------------------
    [100] = {
        ID = 100,
        MutexID = 1000,
        Priority = 1,
        Type = BuffType.Aircraft,
        Duration = 0,
        Data = {},
        Description = "飞行器状态",
    },
    [101] = {
        ID = 101,
        MutexID = 1001,
        Priority = 1,
        Type = BuffType.FlyingPartner,
        Duration = 0,
        Data = {},
        Description = "飞行伙伴状态",
    },
    [200] = {
        ID = 200,
        MutexID = 2000,
        Priority = 1,
        Type = BuffType.GameEntry,
        Duration = 0,
        Data = {},
        Description = "进入关卡状态",
    },
}
