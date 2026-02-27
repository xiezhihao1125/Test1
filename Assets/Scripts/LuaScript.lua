---@var light:UnityEngine.GameObject
---@end

function SwitchLight()
    if light.activeSelf then
        light:SetActive(false)
    else
        light:SetActive(true)
        
    end
end