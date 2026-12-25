local function tick()
    return 0.05
end

function Activate()
    LinkLuaModifier("modifier_wc_fixture_armor", "modifier_wc_fixture_armor", LUA_MODIFIER_MOTION_NONE)
    local tt = {}
    for _, provider in ipairs({"winter.fixture_test_tools"}) do
        local ok, err = pcall(function() require(provider).init(tt) end)
        if not ok then print("[WC] ERROR registering " .. provider .. " " .. tostring(err)) end
    end
    local mode = GameRules:GetGameModeEntity()
    mode:SetContextThink("winter_director", tick, 0.25)
end
