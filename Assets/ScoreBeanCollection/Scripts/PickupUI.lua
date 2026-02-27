
--存活时间
local time=0

local selfTrans=self.transform
local Vector3=UnityEngine.Vector3
local Time=UnityEngine.Time

function Awake()
end

function Update()
    if time>0 then
        selfTrans.position=selfTrans.position+Vector3(0,Time.deltaTime*60,0)
        time=time-Time.deltaTime
        if time<=0 then
            Close()
        end
    end
end

function Open(pos)
    self.transform.position=pos
    time=0.5
    self.gameObject:SetActive(true)
end

function Close()
    self.gameObject:SetActive(false)
end
