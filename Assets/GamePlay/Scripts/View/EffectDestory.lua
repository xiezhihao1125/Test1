--特效脚本

---@var destoryTime:float
---end

-- Start is called before the first frame update
function Start()
    if not self or not self.gameObject then
        return
    end

    -- 将特效挂到本地Actor下，确保跟随
    local localActor = CS.DouyinActorService.GetLocalActor()
    if localActor and localActor.gameObject and localActor.gameObject.transform then
        self.gameObject.transform:SetParent(localActor.gameObject.transform)
    else
        print("[EffectDestory] 警告：无法获取本地 Actor，特效将保持原父节点")
    end

    -- 使用Unity的Destroy方法，第二个参数是延迟销毁时间（秒）
    CS.UnityEngine.Object.Destroy(self.gameObject, destoryTime or 0)
end
