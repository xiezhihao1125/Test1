---@class Buff_Base
Buff_Base = BaseClass:DefineClass("Buff_Base")
--- 构造函数
---@param actorID number
---@param buffId number
---@param duration number
function Buff_Base:__init(actorID, buffId, buffInstanceID, jsonData)
    print("Buff_Base._init",actorID)
    ---@type number
    self.actorID = actorID
    ---@type number
    self.buffId = buffId
    ---@type number
    self.buffInstanceID = buffInstanceID
    ---@type table buff的状态数据等
    self.configData = BuffConfig[buffId] -- 配置数据
    ---@type boolean
    self.AutoUpdate = true
    self.delayRemoveBuf = false
    self.valid = false


    self:OnDataUpdate(jsonData)
    self.runtimeData = {} -- 运行时数据
end

--- 析构函数
function Buff_Base:__delete()
    self.actorID = nil
    self.buffId = nil
    self.buffInstanceID = nil
    self.configData = nil
    self.AutoUpdate = false
    self.expiredTime = nil
    self.extData = nil
    self.runtimeData = {}
end

--- 当添加Buff调用
function Buff_Base:OnAdd()
end

--- 当更新Buff数据时调用
--- 子类可通过 Buff_Base.OnDataUpdate(self, jsonData) 继承基类的实现
function Buff_Base:OnDataUpdate(jsonData)
    local buffJsonData = Json.decode(jsonData)
    self.expiredTime = buffJsonData.expiredTime
    self.extData = buffJsonData.extData -- 扩展数据
end

--- 当删除Buff调用
function Buff_Base:OnRemove()
    self.AutoUpdate = false
    -- self.valid = false
end

--- 当存在时效Buff调用，注：如果不是时效Buff，则需要在子类中继承OnUpdate方法
function Buff_Base:OnUpdate()
    if self:HasOwnership() then
        if self.delayRemoveBuf then
            self:RemoveBuff()
            self.delayRemoveBuf = false
        end
        if self.expiredTime < DouyinUtility.GetServerUnixTime() then
            self.delayRemoveBuf = true
        end
    end
end
function Buff_Base:OnLateUpdate()
    
end
function Buff_Base:OnFixedUpdate()
    
end

function Buff_Base:OnControllershipLost()

end

function Buff_Base:OnControllershipGain()

end
------====Douyin Message====--------
function Buff_Base:OnPlayerJoined(douyinPlayer)

end

function Buff_Base:OnPlayerLeft(douyinPlayer)

end


function Buff_Base:OnActorRespawn(actor)

end

function Buff_Base:OnActorLoaded(actor)
end
function Buff_Base:OnActorOperationChanged(actor)
end

------====NetworkBuffManager API====--------

---移除当前buff接口
function Buff_Base:RemoveBuff()
    if self:HasOwnership() then
        NetworkBuffManager.RemoveBuffInstance(self.actorID, self.buffInstanceID)
    end
end

---是否拥有主权
function Buff_Base:HasOwnership()
    local actor = CS.DouyinActorService.GetActorById(self.actorID)
    if actor ~= nil and actor.isLocal then
        return true
    end
    return false
end
