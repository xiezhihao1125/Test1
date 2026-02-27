--模型
---@var Model:UnityEngine.GameObject
--收集进度
---@var Progress :float
--重新生成时间
---@var ResetTime :float
--是否同步
---@var IsSync :bool
--是否关闭状态
---@varSync IsHide : bool
---@end

local delayTime=0
local Time=UnityEngine.Time

function Awake()
    if IsSync then
        IsHide:OnValueChange(function(isHide)
            if isHide then
                Hide()
            else
                Show()
            end
            print("ScoreBean IsHide "..tostring(isHide))
        end)
    end
end

function Start()
    if _G["_ScoreBeanManager"]==nil then
        logError("场景中缺少ScoreBeanManager预制件")
    end
end

function Update()
    if IsSync then
        if DouyinNetService.isNetworkSettled then
            if delayTime>=0 then
                delayTime=delayTime-Time.deltaTime
                if delayTime<0 and self:HasOwnership() and IsHide:GetValue() then
                    SetIsHide(false)
                end
            end
        end
    else
        if delayTime>=0 then
            delayTime=delayTime-Time.deltaTime
            if delayTime<0 then
                Show()
            end
        end
    end
end

function OnActorTriggerEnter(actor)
    if actor==nil or not Model.activeSelf then return end
    if actor.isLocal or actor.isObserverMode then
        if _G["_ScoreBeanManager"].GetProgress()<100 then
            _G["_ScoreBeanManager"].PickupScoreBean(actor,Progress)
            if ResetTime~=0 then
                if IsSync then
                    SetIsHide(true)
                else
                    Hide()
                end
            end
        end
    end
end

--隐藏自身
function Hide()
    Model:SetActive(false)
    if ResetTime>0 then
        delayTime=ResetTime
    end
end

--显示自身
function Show()
    if Model and not Model:IsNull() then
        Model:SetActive(true)
    end
end

--设置隐藏同步变量
function SetIsHide(value)
    if self:HasOwnership() then
        IsHide:SetValue(value)
    else
        self:RequestOwnership(function(isSuccess)
            if isSuccess then
                IsHide:SetValue(value)
            else
                print("RequestOwnershipFailure")
            end
        end)
    end
end
