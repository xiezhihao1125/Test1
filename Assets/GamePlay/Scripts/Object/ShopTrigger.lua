
local handle = nil
function OnActorTriggerEnter(actor)
    if actor == nil or not actor.isLocal then
        return
    end
    local uiSystem = GetSys("UISystem")
    if uiSystem ~= nil then
        uiSystem:OpenUI("Shop", 10)
    end
    _G["NativeUI"] = CS.DouyinUIService.HideNativeUI()
end
function OnActorTriggerExit(actor)
    if actor == nil or not actor.isLocal then
        return
    end
    local uiSystem = GetSys("UISystem")
    if uiSystem ~= nil then
        uiSystem:CloseUI("Shop")
    end
    CS.DouyinUIService.ShowNativeUI(_G["NativeUI"])
end

