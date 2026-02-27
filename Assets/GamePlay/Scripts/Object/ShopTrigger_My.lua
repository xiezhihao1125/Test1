
function OnActorTriggerEnter(actor)
    if actor == nil or not actor.isLocal then
        return
    end

    print("打开商店UI");
end
function OnActorTriggerExit(actor)
    if actor == nil or not actor.isLocal then
        return
    end

    print("关闭商店UI");
end