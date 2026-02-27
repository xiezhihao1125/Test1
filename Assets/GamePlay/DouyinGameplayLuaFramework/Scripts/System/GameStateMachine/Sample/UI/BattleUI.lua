---@var battleButton:UnityEngine.UI.Button
---@var pointTextPrefab:UnityEngine.UI.Text
---@var pointTextContent:UnityEngine.Transform
---@end

local texts = {}
function OnEnable()
    -- 清理积分项
    for i = pointTextContent.childCount - 1, 1, -1 do
        UnityEngine.Object.Destroy(pointTextContent:GetChild(i).gameObject)
    end
    -- 创建积分项
    pointTextPrefab.gameObject:SetActive(true)
    SampleGame.syncActorPoints:ForEach(function(point, actorID)
        texts[actorID] = UnityEngine.GameObject.Instantiate(pointTextPrefab, pointTextContent)
    end)
    pointTextPrefab.gameObject:SetActive(false)

    -- 监听积分变化
    SampleGame.syncActorPoints:OnValueChange(OnPointsChange)
    -- 更新积分变化
    OnPointsChange()
end

function Start()
    -- 监听点击事件
    battleButton.onClick:AddListener(function()
        local actor = DouyinActorService.GetLocalActor()
        if actor ~= nil then
            SampleGame.OwnerSyncAddActorPoint(actor.actorID)
        end
    end)
end

function OnPointsChange()
    if texts == nil then return end
    SampleGame.syncActorPoints:ForEach(function(point, actorID)
        if texts[actorID] ~= nil then
            local actor = DouyinActorService.GetActorById(actorID)
            if actor == nil then
                texts[actorID].text = "已离开玩家：" .. tostring(point)
            else
                texts[actorID].text = actor.displayName .. "：" .. tostring(point)
            end
        end
    end)
end
