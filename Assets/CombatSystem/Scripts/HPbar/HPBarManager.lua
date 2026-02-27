--血条预制体
---@var HPBarItem:UnityEngine.GameObject
---@end

--当前所有血条
local allHPBar={}

local Vector3=UnityEngine.Vector3
local Distance=UnityEngine.Vector3.Distance

function Update()
    UpdateHPBarPos()
end

--更新血条位置及血量
function UpdateHPBarPos()
    for actorID, hpBar in pairs(allHPBar) do
        local actor=DouyinActorService.GetActorById(actorID)
        local player=DouyinPlayerService.GetLocalPlayer()
        if not player then
            return
        end
        local myActor=player:GetActor()
        if actor and myActor then
            local hpStr=actor:GetActorTag("HP")
            if hpStr==nil then return end
            local hp=tonumber(hpStr)
            if hp==nil then return end
            hp=math.floor(hp)
            local image=hpBar.transform:Find("Image"):GetComponent(typeof(UnityEngine.UI.Image));
            local number=hpBar.transform:Find("Number"):GetComponent(typeof(UnityEngine.UI.Text));
            image.fillAmount=hp/100
            number.text=hp.."/100"
            local camera=DouyinCameraService.GetCamera()
            if camera then
                local direct=-(camera.transform.position-hpBar.transform.position)
                hpBar.transform.forward=Vector3(direct.x,0,direct.z)
                hpBar.transform.position=actor.position+Vector3(0,0.8,0)
            end
            if actor.isLocal==false then
                local distance=Distance(actor.position,myActor.position)
                if hp<=0 then
                    if hpBar.activeSelf then hpBar:SetActive(false) end
                else
                    if distance>5 then
                        if hpBar.activeSelf then hpBar:SetActive(false) end
                    else
                        if not hpBar.activeSelf then hpBar:SetActive(true) end
                    end
                end
            end
        end
    end
end

--检查战斗中的玩家字典并生成或移除血条
function CheckCombatActorDic(combat_actor_dic)
    combat_actor_dic:ForEach(function(value,key)
        if allHPBar[key]==nil then
            AddHPBar(key)
        end
    end)
    for key, value in pairs(allHPBar) do
        if combat_actor_dic:ContainsKey(key)==false then
            RemoveHPBar(key)
        end
    end
end

--生成条血
function AddHPBar(actor_id)
    local actor=DouyinActorService.GetActorById(actor_id)
    if actor==nil or actor:GetActorTag("Color")==nil then
        return
    end
    local hpBarItem=UnityEngine.GameObject.Instantiate(HPBarItem,self.transform)
    local colorStr=actor:GetActorTag("Color")
    local color=HexToColor(colorStr)
    hpBarItem.transform:GetChild(1):GetComponent(typeof(UnityEngine.UI.Image)).color=color
    allHPBar[actor_id]=hpBarItem
end

--十六进制转Color
function HexToColor(hex)
	local s
	s=string.sub(hex,1,2) --截取字符串  lua的索引是从1开始
	local r=tonumber(s,16)/255
	s=string.sub(hex,3,4)
	local g=tonumber(s,16)/255
	s=string.sub(hex,5,6)
	local b=tonumber(s,16)/255
	return UnityEngine.Color(r,g,b,1)
end

--移除血条
function RemoveHPBar(actor_id)
    local hpBarItem=allHPBar[actor_id]
    UnityEngine.GameObject.Destroy(hpBarItem)
    allHPBar[actor_id]=nil
end