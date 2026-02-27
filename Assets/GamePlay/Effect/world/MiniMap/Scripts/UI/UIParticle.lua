---@var autoPlay:bool=true
---@var scale:Vector3
---@end

uiParticle = nil
materials = nil

function Awake()
    uiParticle = self.gameObject:AddComponent(typeof(CS.Coffee.UIExtensions.UIParticle))
    if uiParticle ~= nil then
        uiParticle.scale3D = scale

        materials = {}
        local uiParticleRenderers = self.gameObject:GetComponentsInChildren(typeof(CS.Coffee.UIExtensions.UIParticleRenderer))
        for i = 0, uiParticleRenderers.Length - 1 do
            local r = uiParticleRenderers[i]
            if r ~= nil then
                table.insert(materials, r.material)
            end
        end

        uiParticle:RefreshParticles()
    end
end

function OnEnable()
    if autoPlay then
        Play()
    end
end

function Play()
    if uiParticle == nil then
        return
    end

    uiParticle:Play()
end

function SetColor(color)
    if uiParticle == nil or materials == nil then
        return
    end

    for i = 0, #materials do
        local m = materials[i]
        if m ~= nil then
            --m.color = color
            m:SetColor("_Color", color)
        end
    end
    uiParticle:RefreshParticles()
end