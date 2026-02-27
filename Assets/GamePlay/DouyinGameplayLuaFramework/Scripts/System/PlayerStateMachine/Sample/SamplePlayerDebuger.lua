---@var player:DouyinScript
---@var ownerText:UnityEngine.UI.Text
---@end

function Update()
    local text
    if self:HasOwnership() then
        text = string.format("<color=green>%s的Owner</color>", tostring(player.script.syncActorID:GetValue()))
    else
        text = ""
    end
    ownerText.text = text
end 