
function OnActorOperationChanged(actor)
    if not actor then
        return
    end
    
    if not actor.isMasterMode then
        local uiSystem = GetSys("UISystem")
        if uiSystem ~= nil then
            -- 使用 UI 系统打开踢出提示面板，并设置层级为 100
            uiSystem:OpenUI("Panel_Kick", 100)
        end
        setTimeout(function() 
            DouyinApplication.Quit()
        end, 3000)
    end
end

