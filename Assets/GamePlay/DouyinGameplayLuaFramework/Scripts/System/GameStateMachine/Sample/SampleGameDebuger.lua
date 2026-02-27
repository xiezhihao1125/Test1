---@var ownerText:UnityEngine.UI.Text
---@end

function Update()
    local text
    if self:HasOwnership() then
        text = "<color=green>服务端</color>"
    else
        text = "客户端"
    end
    ownerText.text = text
end 