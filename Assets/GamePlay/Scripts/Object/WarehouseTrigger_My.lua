
function OnActorTriggerEnter(actor)
    if actor == nil or not actor.isLocal then
        return
    end

    print("打开仓库UI");
end
function OnActorTriggerExit(actor)
    if actor == nil or not actor.isLocal then
        return
    end

    print("关闭仓库UI");
end