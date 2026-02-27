--存档点
---@var TransferPoint :UnityEngine.Transform
--死亡特效
---@var ModelEffect :UnityEngine.GameObject
---进入音效
---@var EnterClip :UnityEngine.AudioClip
---出现音效
---@var ExitClip :UnityEngine.AudioClip
local _audioSource = nil
local effect

function OnActorTriggerEnter(actor)
    if actor == nil then
        return
    end

    local actorID=actor.actorID

    actor:SetVisible(false)
    actor:ShowNameplate(false)
    actor:Immobilize(true)
    CloneProEffect(actor)

    _audioSource = self.gameObject:GetComponent(typeof(UnityEngine.AudioSource))

    setTimeout(function()--传送
        actor=DouyinActorService.GetActorById(actorID)
        if not actor then return end

        if actor.isLocal then
            if TransferPoint then
                actor:Teleport(TransferPoint.position)
            else
                actor:Respawn()
            end
        end
    end,500)
    
    setTimeout(function()--显示
        actor=DouyinActorService.GetActorById(actorID)
        if not actor then return end

        actor:SetVisible(true)
        actor:ShowNameplate(true)
        actor:Immobilize(false)
        CloneProEffect(actor)

        if actor.isLocal then
            PlayAudioClip(ExitClip, actor.isLocal)
        end

    end, 1000)

    if actor.isLocal then
        PlayAudioClip(EnterClip, actor.isLocal)
    end
end

-- 播放按钮音效
function PlayAudioClip(clip, isLocal)
    if _audioSource and isLocal and clip then
        _audioSource.clip = clip
        _audioSource:Play()
    end
end

--展示传送特效
function CloneProEffect(actor)
    effect = UnityEngine.GameObject.Instantiate(ModelEffect)
    local pos = actor.position + UnityEngine.Vector3(0,0.3,0)
    effect.transform.position = pos
    setTimeout(function()
        if not effect or effect:IsNull() then return end
        UnityEngine.Object.Destroy(effect)
    end, 500)
end