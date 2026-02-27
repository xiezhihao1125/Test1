---@class Buff_Translate:Buff_Base
Buff_Translate = BaseClass:DefineClass("Buff_Translate", Buff_Base)

--- 构造函数
function Buff_Translate:__init(actorID, buffId, buffInstanceID, jsonData)
    Buff_Base.__init(self, actorID, buffId, buffInstanceID, jsonData)
end

--- 当添加Buff调用
function Buff_Translate:OnAdd()
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil then
        self:RemoveBuff()
        return
    end

    self.runtimeData.startPoint = UnityEngine.Vector3(self.extData.StartPointX,
        self.extData.StartPointY, self.extData.StartPointZ)
    self.runtimeData.endPoint = UnityEngine.Vector3(self.extData.EndPointX, self.extData.EndPointY,
        self.extData.EndPointZ)
    local rotation = self.runtimeData.endPoint - self.runtimeData.startPoint
    rotation.y = 0
    actor.rotation = UnityEngine.Quaternion.LookRotation(rotation)

    if actor.isBindMode then
        NetworkBuffManager.AddBuff(self.actorID,6)
    end
    
    local distance = UnityEngine.Vector3.Distance(self.runtimeData.startPoint,self.runtimeData.endPoint)
    local totalTime = distance/(self.configData.Data.speed * 30)
    self.runtimeData.progress = (DouyinUtility.GetServerUnixTime()-self.expiredTime)/totalTime
    print("Buff_Translate:OnAdd",self.actorID,distance,totalTime, self.runtimeData.progress)
end

--- 当删除Buff调用
function Buff_Translate:OnRemove()
    print("Buff_Translate:OnRemove")
    Buff_Base.OnRemove(self)
    -- TODO：
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil then
        return
    end
    if actor.isBindMode then
        NetworkBuffManager.RemoveBuff(self.actorID,6)
    end
    actor.position = self.runtimeData.endPoint
    local direction = self.runtimeData.endPoint - self.runtimeData.startPoint;
    actor:LaunchCharacter(direction.normalized * self.configData.Data.speed)
end

function Buff_Translate:OnPlayerJoined(douyinPlayer)

end
function Buff_Translate:OnUpdate()
    
end
--- 当更新Buff调用
function Buff_Translate:OnLateUpdate()
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor == nil then
        return
    end
    if self.runtimeData.progress <= 1 then
        actor.position = UnityEngine.Vector3.Lerp(self.runtimeData.startPoint, self.runtimeData.endPoint, self.runtimeData.progress)
        self.runtimeData.progress = self.runtimeData.progress + UnityEngine.Time.deltaTime * self.configData.Data.speed
    else
        if self:HasOwnership() then
            self:RemoveBuff()
        end
    end
end
