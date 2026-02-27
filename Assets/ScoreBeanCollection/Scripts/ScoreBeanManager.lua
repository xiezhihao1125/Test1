--进度条
---@var ProgressSlider :UnityEngine.UI.Slider
--进度文本
---@var ProgressText :UnityEngine.UI.Text
--完成界面
---@var ShowScorePanel :UnityEngine.GameObject
--完成收集图片组件
---@var ShowImg :UnityEngine.UI.Image
--关闭按钮
---@var CloseBut :UnityEngine.UI.Button
--拾取表现根节点
---@var PickupRoot :UnityEngine.Transform
--完成收集图片
---@var ShowSprite :UnityEngine.Sprite
---@end

--进度
local progress=0
--拾取表现索引
local pickupIndex=1
--完成收集事件
local CompleteEvent=event("CompleteEvent")

--拾取音效播放器
local pickupSource
--完成收集音效播放器
local completedSource
--积分豆Icon
local itemLogo

function Awake()
    _G["_ScoreBeanManager"] = self.script
    ShowImg.sprite=ShowSprite
    ShowImg.preserveAspect = true;
    ShowImg:SetNativeSize();
    CloseBut.onClick:AddListener(ClosePanel)
    pickupSource=self.transform:Find("PickupSource"):GetComponent(typeof(UnityEngine.AudioSource))
    completedSource=self.transform:Find("CompletedSource"):GetComponent(typeof(UnityEngine.AudioSource))
    itemLogo=self.transform:Find("Canvas/Panel/ProgressBackground/itemlogo")
end

function OnActorSpawned()
    ReadData()
end

--读取数据库数据
function ReadData()
    DATASTORE(function()
        local pet= DouyinPetService.GetLocalPet()
        if pet==nil then
            return
        end
        local ok, ScoreBeanData= DouyinDataService.GetDataStore("Common", pet.petOpenID.."ScoreBeanData")
        if ok==0 then
            local ok, data,info= ScoreBeanData:GetData("progress")
            if ok==0 then
                progress=data
                ProgressText.text=math.floor(progress).."%"
                ProgressSlider.value=progress/100
            else
                print("ErrorCode:"..ok.."  ErrorMSG:"..data)
            end
        else
            print("ErrorCode:"..ok.."  ErrorMSG:"..ScoreBeanData)
        end
    end)
end

--拾取积分豆
function PickupScoreBean(actor,number)
    if number<=0 then
        return
    end
    local new_progress=math.min(100,math.max(0,progress+number))
    if new_progress>=100 then
        progress=100
        completedSource:Play()
        CompleteEvent()
        ShowScorePanel:SetActive(true)
    else
        pickupSource:Play()
        progress=new_progress
    end
    
    if actor.isLocal then
        --存储积分
        DATASTORE(function()
            local pet= DouyinPetService.GetLocalPet()
            if pet==nil then
                return
            end
            local ok, ScoreBeanData= DouyinDataService.GetDataStore("Common", pet.petOpenID.."ScoreBeanData")
            if ok==0 then
                ScoreBeanData:SetData("progress",progress)
            else
                print("ErrorCode:"..ok.."  ErrorMSG:"..ScoreBeanData)
            end
        end)
        actor:SetActorTag("Progress",tostring(progress))
    end

    --更新UI
    local pickupScript=PickupRoot:Find("Pickup_"..pickupIndex):GetDouyinScript("PickupUI").script
    pickupScript.Open(itemLogo.position)
    pickupIndex = pickupIndex==10 and 1 or pickupIndex+1
    ProgressText.text=math.floor(progress).."%"
    ProgressSlider.value=progress/100
end

--添加收集完成时的事件
function AddCompleteEvent(event)
    CompleteEvent:AddListener(event)
end

--移除收集完成时的事件
function RemoveCompleteEvent(event)
    CompleteEvent:RemoveListener(event)
end

--获取当前进度
function GetProgress()
    return progress
end

--关闭面板
function ClosePanel()
    ShowScorePanel:SetActive(false)
end

function OnActorOperationChanged(actor)
    if actor==nil then return end
    if actor.isLocal or actor.isObserverMode then
        local progressTag=tonumber(actor:GetActorTag("Progress"))
        if progressTag then
            progress=progressTag
        end
    end
end
