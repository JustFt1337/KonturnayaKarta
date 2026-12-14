local ok, result = pcall(function()
    local count = 0
    for _, size in ipairs({Vector2.new(1280,720),Vector2.new(740,360),Vector2.new(390,844)}) do
        window:SetViewport(size)
        for _, pair in ipairs({{1,1},{2,1},{2,2},{2,3},{3,1},{4,1}}) do
            window:Show(pair[1], pair[2])
            assert(window.current.key == pair[1] .. "/" .. pair[2])
            assert(#testGui:GetDescendants() > 0 and not testGui.Parent)
            count += 1
        end
    end
    assert(model.save("A") and model.preset("Quick"))
    assert(model.apply(http:JSONDecode(http:JSONEncode(model.export()))))
    assert(model.start() and model.advance(true))
    assert(model.read().queue.log.counts.Completed == 2)
    window:Show(1,1)
    window:Show(4,1)
    assert(model.stop() and model.restore("A"))
    return count
end)
window:Destroy()
assert(ok, tostring(result))
assert(model.read().app.state == "Destroyed")
return result
