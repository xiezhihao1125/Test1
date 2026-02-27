-- 动态创建的网络对象，由NetworkObjectManager管理，主要为了解决杀端等异常情况下网络对象的销毁
---@var isBindActor : bool = false
---@varSync syncActorID : int = 0

local uid = nil

function OnNetSpawned()
    --为了拿到douyin脚本的id方便管理销毁
    _G.NetworkObjectManager.OnNetworkObjectSpawned(self)
    uid = self.douyinObject.UID
end

function OnDestroy()
    --正常情况下的销毁需要引用滞空
    _G.NetworkObjectManager.OnNetworkObjectDestroy(uid)
end

--1.如果当前是最后一个用户正常退出，因为房间留存导致的网络对象还存在房间里，需要新进房主权用户销毁
--2.如果某个网络对象进行杀端等异常退出，导致网络对象未销毁则需要其他主权用户销毁
function Update()
    if not self:HasOwnership() then
        return
    end
    local actorID = syncActorID:GetValue()
    if actorID == 0 then
        return
    end
    local actor = DouyinActorService.GetActorById(actorID)
    if actor == nil then
        DouyinObjectService.NetDestroy(self.gameObject)
    end
end