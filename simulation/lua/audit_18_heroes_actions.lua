-- Deep 18-Hero Full Action-Space Audit, Puck Orb/Jaunt Suite, Active Items & Package 9 Density Verification
-- Winter Coop Simulation Lab — Track P2-B (Priorities 4 & 5)
-- Run: C:\Users\RemoteWork\tools\luajit\bin\luajit-cli.exe simulation\lua\audit_18_heroes_actions.lua

local function detectRoot()
    local info = debug.getinfo(1, "S")
    local src = (info and info.source or ""):gsub("^@", ""):gsub("\\", "/")
    local root = src:match("^(.*)/simulation/lua/audit_18_heroes_actions%.lua$")
    return (root and #root > 0) and root or "."
end

local ROOT = detectRoot()
package.path = ROOT .. "/simulation/lua/?.lua;"
    .. ROOT .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/?.lua;"
    .. ROOT .. "/files-mentioned-by-the-user-dota/winter_coop/game/dota_addons/winter_coop/scripts/vscripts/?/init.lua;"
    .. package.path

local Runtime = require("wc_runtime")
local HeroPolicyBridge = require("hero_policy_bridge")
local json = require("json")

local function dist2D(a, b)
    local dx = (a.x or 0) - (b.x or 0)
    local dy = (a.y or 0) - (b.y or 0)
    return math.sqrt(dx * dx + dy * dy)
end

local function isAlive(u)
    return u ~= nil and (not u.IsNull or not u:IsNull()) and (not u.IsAlive or u:IsAlive())
end

local function hasBit(mask, flag)
    return bit.band(mask or 0, flag or 0) ~= 0
end

local function spawnDummyFoe(rt, name, x, y, hp, isBoss, category, extra)
    local pos = Vector(x, y, -128)
    local u = CreateUnitByName(name, pos, true, nil, nil, DOTA_TEAM_BADGUYS)
    assert(u ~= nil, "Failed to spawn foe: " .. tostring(name))
    u.winterFoe = true
    u.boss = isBoss == true
    u.isBoss = isBoss == true
    u.wcBoss = isBoss == true
    u.wcCategory = category or (isBoss and "boss" or "normal")
    if extra then
        for k, v in pairs(extra) do u[k] = v end
    end
    local maxHp = hp or (isBoss and 8000 or 2500)
    u:SetMaxHealth(maxHp)
    u:SetHealth(maxHp)
    u:SetBaseMaxHealth(maxHp)
    rt.modules.Arena.foes = rt.modules.Arena.foes or {}
    table.insert(rt.modules.Arena.foes, u)
    return u
end

local function countAliveTeam(rt, teamNum)
    local cnt = 0
    for _, u in ipairs(rt.adapter.getUnits() or {}) do
        if isAlive(u) and u:GetTeamNumber() == teamNum then cnt = cnt + 1 end
    end
    return cnt
end

local report = {
    suite = "audit_18_heroes_actions",
    obs_compat = {},
    behavior_enum_check = {},
    puck_jaunt_suite = {},
    active_items_check = {},
    chen_guard_check = {},
    heroes = {},
    density_and_encounters = {
        normal_encounters = {},
        bosses = {},
        act_density_ab = {},
    },
    telemetry_check = {},
    summary = {
        total_heroes = 0,
        heroes_passed = 0,
        runtime_errors = 0,
        critical_failures = {},
    },
}

local function failCrit(msg)
    report.summary.critical_failures[#report.summary.critical_failures + 1] = msg
    print("[AUDIT][FAIL] " .. tostring(msg))
end

local SHARED_RT = Runtime.create({ repoRoot = ROOT, seed = 101, heroes = { "pudge", "puck", "chen", "drow_ranger" }, giftMode = "all4" })

local function resetRT(opts)
    opts = opts or {}
    if opts.densityMode == nil then opts.densityMode = "pkg9" end
    if opts.act == nil then opts.act = 1 end
    SHARED_RT:reset(opts)
    SHARED_RT.modules.Arena.foes = SHARED_RT.modules.Arena.foes or {}
    return SHARED_RT
end

-- ============================================================================
-- 1. Behavior Enum Bit-Overlap & wc_reverse_hook:IsPassive() Check
-- ============================================================================
do
    local rt = resetRT({ seed = 101, heroes = { "pudge", "puck", "chen", "drow_ranger" }, giftMode = "all4" })
    local names = {
        "DOTA_ABILITY_BEHAVIOR_HIDDEN",
        "DOTA_ABILITY_BEHAVIOR_PASSIVE",
        "DOTA_ABILITY_BEHAVIOR_NO_TARGET",
        "DOTA_ABILITY_BEHAVIOR_UNIT_TARGET",
        "DOTA_ABILITY_BEHAVIOR_POINT",
        "DOTA_ABILITY_BEHAVIOR_AOE",
        "DOTA_ABILITY_BEHAVIOR_CHANNELLED",
        "DOTA_ABILITY_BEHAVIOR_TOGGLE",
        "DOTA_ABILITY_BEHAVIOR_DIRECTIONAL",
        "DOTA_ABILITY_BEHAVIOR_IMMEDIATE",
        "DOTA_ABILITY_BEHAVIOR_AUTOCAST",
        "DOTA_ABILITY_BEHAVIOR_INNATE_UI",
        "DOTA_ABILITY_BEHAVIOR_AURA",
        "DOTA_ABILITY_BEHAVIOR_ATTACK",
        "DOTA_ABILITY_BEHAVIOR_DONT_RESUME_ATTACK",
        "DOTA_ABILITY_BEHAVIOR_NOT_LEARNABLE",
        "DOTA_ABILITY_BEHAVIOR_ROOT_DISABLES",
        "DOTA_ABILITY_BEHAVIOR_UNRESTRICTED",
        "DOTA_ABILITY_BEHAVIOR_IGNORE_BACKSWING",
        "DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING",
        "DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE",
    }
    local overlaps = {}
    for i = 1, #names do
        for j = i + 1, #names do
            local va = rawget(_G, names[i])
            local vb = rawget(_G, names[j])
            if type(va) ~= "number" or type(vb) ~= "number" or bit.band(va, vb) ~= 0 then
                overlaps[#overlaps + 1] = string.format("%s(%s)&%s(%s)", names[i], tostring(va), names[j], tostring(vb))
            end
        end
    end
    local pudge = rt.team[0]
    local revHook = pudge:FindAbilityByName("wc_reverse_hook")
    local revIsPassive = nil
    if revHook then revIsPassive = revHook:IsPassive() end
    local altVal = rawget(_G, "DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE")
    local pass = (#overlaps == 0) and (revIsPassive == false)
    report.behavior_enum_check = {
        passed = pass,
        alt_castable_value = altVal,
        overlaps = overlaps,
        wc_reverse_hook_is_passive = revIsPassive,
        checked_enums = #names,
    }
    if not pass then failCrit("behavior_enum_check failed: overlaps=" .. tostring(#overlaps) .. " revIsPassive=" .. tostring(revIsPassive)) end
    print(string.format("[AUDIT] behavior_enum_check: %s (enums=%d, overlaps=%d, ALT_CASTABLE=%s, wc_reverse_hook:IsPassive=%s)",
        pass and "PASS" or "FAIL", #names, #overlaps, tostring(altVal), tostring(revIsPassive)))
end

-- ============================================================================
-- 2. OBS_DIM / OBS_DIM_V3 / ACT_DIM Backwards Compatibility Check
-- ============================================================================
do
    local rt = resetRT({ seed = 102, teamPreset = "v1_classic", giftMode = "all4" })
    local b1 = HeroPolicyBridge.new({ mode = "scripted" })
    local b3 = HeroPolicyBridge.new({ mode = "scripted", obsMode = "v3_55" })
    b1:attach(rt)
    local o1 = b1:buildHeroObs(0, rt, nil, false)
    b1:detach()
    b3:attach(rt)
    local o3 = b3:buildHeroObs(0, rt, nil, false)
    b3:detach()
    local pass = (HeroPolicyBridge.OBS_DIM == 44) and (HeroPolicyBridge.OBS_DIM_V3 == 55)
        and (HeroPolicyBridge.ACT_DIM == 10) and (#o1 == 44) and (#o3 == 55)
    report.obs_compat = {
        passed = pass,
        OBS_DIM = HeroPolicyBridge.OBS_DIM,
        OBS_DIM_V3 = HeroPolicyBridge.OBS_DIM_V3,
        ACT_DIM = HeroPolicyBridge.ACT_DIM,
        built_v1_len = #o1,
        built_v3_len = #o3,
    }
    if not pass then failCrit("obs_compat failed") end
    print(string.format("[AUDIT] obs_compat: %s (v1=%d, v3=%d, act=%d)", pass and "PASS" or "FAIL", #o1, #o3, HeroPolicyBridge.ACT_DIM))
end

-- ============================================================================
-- 3. Dedicated Puck Orb -> Jaunt Scenario Suite (wc_orb/wc_jaunt + native!)
-- ============================================================================
local function runPuckJauntCase(label, giftMode, hazardAtOrb, hazardAtPuck)
    local rt = resetRT({
        seed = 200,
        heroes = { "puck", "sven", "juggernaut", "bounty_hunter" },
        giftMode = giftMode,
    })
    local bridge = HeroPolicyBridge.new({ mode = "external", useBridgeScripted = true })
    bridge:attach(rt)
    local puck = rt.team[0]
    puck:SetAbsOrigin(Vector(0, 0, -128))
    puck:SetHealth(hazardAtPuck and math.floor(puck:GetMaxHealth() * 0.5) or puck:GetMaxHealth())
    local foe = spawnDummyFoe(rt, "npc_dota_neutral_kobold", 900, 0, 5000, false, "normal")
    rt.adapter.step(0.1)

    local orbName = (giftMode == "all4") and "wc_orb" or "puck_illusory_orb"
    local jauntName = (giftMode == "all4") and "wc_jaunt" or "puck_ethereal_jaunt"
    local orbAb = puck:FindAbilityByName(orbName)
    assert(orbAb ~= nil, "Missing " .. orbName)
    local jauntAb = puck:FindAbilityByName(jauntName)
    assert(jauntAb ~= nil, "Missing " .. jauntName)

    local startPos = puck:GetAbsOrigin()
    local okOrb = ExecuteOrderFromTable({
        OrderType = DOTA_UNIT_ORDER_CAST_POSITION,
        Units = { ["0"] = puck:entindex() },
        AbilityIndex = orbAb:entindex(),
        AbilityName = orbName,
        Position = Vector(1000, 0, -128),
        Issuer = 0,
    })
    assert(okOrb, orbName .. " cast failed")

    -- Advance 0.8s so orb travels ~520u (> 300u)
    for _ = 1, 8 do
        rt.adapter.step(0.1)
    end
    local jauntActiveAfterOrb = jauntAb:IsActivated()

    -- Place hazards cleanly after orb launched
    if hazardAtPuck then
        rt.manager.objects:registerHazard({
            id = "test_puck_self_hz",
            kind = "ogre_smash",
            shape = "circle",
            pos = { x = 0, y = 0, z = -128 },
            radius = 220,
            team = DOTA_TEAM_BADGUYS,
            expiresAt = GameRules:GetGameTime() + 5.0,
        })
    end
    if hazardAtOrb then
        local orbP = (giftMode == "all4") and (rt.heroGifts[0].orb and rt.heroGifts[0].orb.p) or (puck._nativePuckOrb and puck._nativePuckOrb.pos)
        assert(orbP ~= nil, "Orb disappeared prematurely in " .. label)
        rt.manager.objects:registerHazard({
            id = "test_puck_orb_hz",
            kind = "boss_aoe_smash",
            shape = "circle",
            pos = { x = orbP.x, y = orbP.y, z = -128 },
            radius = 240,
            team = DOTA_TEAM_BADGUYS,
            expiresAt = GameRules:GetGameTime() + 5.0,
        })
    end

    local snap = rt:getWorldSnapshot(true)
    local _, meta = bridge:buildHeroObs(0, rt, snap, false)
    local shouldJaunt, reason, orbPos = bridge:evaluatePuckJaunt(rt, 0, puck, meta)

    local displacement = 0
    local jauntExecuted = false
    if shouldJaunt then
        jauntExecuted = ExecuteOrderFromTable({
            OrderType = DOTA_UNIT_ORDER_CAST_NO_TARGET,
            Units = { ["0"] = puck:entindex() },
            AbilityIndex = jauntAb:entindex(),
            AbilityName = jauntName,
            Issuer = 0,
        })
        rt.adapter.step(0.05)
        displacement = dist2D(startPos, puck:GetAbsOrigin())
    else
        displacement = dist2D(startPos, puck:GetAbsOrigin())
    end

    local expectJaunt = not hazardAtOrb
    local passed = (jauntActiveAfterOrb == true)
        and (shouldJaunt == expectJaunt)
        and (expectJaunt and (jauntExecuted and displacement > 300) or (not jauntExecuted and displacement < 50))
        and (rt.adapter.getStats().runtimeErrors == 0)

    bridge:detach()
    return {
        label = label,
        giftMode = giftMode,
        orb_ability = orbName,
        jaunt_ability = jauntName,
        jaunt_activated_during_flight = jauntActiveAfterOrb,
        should_jaunt = shouldJaunt,
        decision_reason = reason,
        orb_pos = orbPos and { x = math.floor(orbPos.x), y = math.floor(orbPos.y) } or nil,
        jaunt_executed = jauntExecuted,
        displacement = math.floor(displacement * 10) / 10,
        runtime_errors = rt.adapter.getStats().runtimeErrors,
        passed = passed,
    }
end

do
    local cases = {
        runPuckJauntCase("wc_orb_case_A_safe_escape", "all4", false, true),
        runPuckJauntCase("wc_orb_case_B_hazard_at_orb", "all4", true, true),
        runPuckJauntCase("native_orb_case_A_safe_escape", "draft", false, true),
        runPuckJauntCase("native_orb_case_B_hazard_at_orb", "draft", true, true),
    }
    local allOk = true
    for _, c in ipairs(cases) do
        if not c.passed then
            allOk = false
            failCrit(string.format("Puck Jaunt %s failed (should=%s, reason=%s, disp=%.1f)", c.label, tostring(c.should_jaunt), tostring(c.decision_reason), c.displacement))
        end
        print(string.format("[AUDIT] puck_%s: %s (activated=%s, should=%s, reason=%s, disp=%.1fu)",
            c.label, c.passed and "PASS" or "FAIL", tostring(c.jaunt_activated_during_flight), tostring(c.should_jaunt), tostring(c.decision_reason), c.displacement))
    end
    report.puck_jaunt_suite = { passed = allOk, cases = cases }
end

-- ============================================================================
-- 4. Chen isTameableByChen Fail-Closed Guard Test
-- ============================================================================
do
    local rt = resetRT({ seed = 210, heroes = { "chen", "sven", "puck", "juggernaut" }, giftMode = "all4" })
    local chen = rt.team[0]
    chen:SetAbsOrigin(Vector(0, 0, -128))
    local boss = spawnDummyFoe(rt, "npc_winter_ogre_brute", 250, 0, 5000, true, "boss")
    local captain = spawnDummyFoe(rt, "npc_dota_neutral_alpha_wolf", 250, 80, 1200, false, "captain", { captain = true })
    local mirror = spawnDummyFoe(rt, "npc_dota_hero_sven", 250, -80, 1500, false, "normal", { wc = "mirror_copy" })
    local creep = spawnDummyFoe(rt, "npc_winter_wolf", 250, 140, 400, false, "normal")

    local function tryTame(abName, tgt)
        local ab = chen:FindAbilityByName(abName)
        if not ab then return false, "missing" end
        ab:EndCooldown()
        chen:SetMana(chen:GetMaxMana())
        local ok = ExecuteOrderFromTable({
            OrderType = DOTA_UNIT_ORDER_CAST_TARGET,
            Units = { ["0"] = chen:entindex() },
            AbilityIndex = ab:entindex(),
            AbilityName = abName,
            TargetIndex = tgt:entindex(),
            Issuer = 0,
        })
        return ok and tgt:GetTeamNumber() == DOTA_TEAM_GOODGUYS, (ab:IsCooldownReady() and "cd_ready" or "on_cd")
    end

    local results = {}
    for _, abName in ipairs({ "chen_holy_persuasion", "wc_tame" }) do
        local bTamed = tryTame(abName, boss)
        local cTamed = tryTame(abName, captain)
        local mTamed = tryTame(abName, mirror)
        local hTamed = tryTame(abName, rt.team[1])
        results[abName] = {
            boss_rejected = not bTamed,
            captain_rejected = not cTamed,
            mirror_rejected = not mTamed,
            hero_rejected = not hTamed,
        }
    end
    local creepTamed = tryTame("wc_tame", creep)
    local pass = results.chen_holy_persuasion.boss_rejected
        and results.chen_holy_persuasion.captain_rejected
        and results.chen_holy_persuasion.mirror_rejected
        and results.chen_holy_persuasion.hero_rejected
        and results.wc_tame.boss_rejected
        and results.wc_tame.captain_rejected
        and results.wc_tame.mirror_rejected
        and results.wc_tame.hero_rejected
        and creepTamed == true
    report.chen_guard_check = { passed = pass, results = results, ordinary_creep_tamed = creepTamed }
    if not pass then failCrit("chen_guard_check failed") end
    print(string.format("[AUDIT] chen_guard_check: %s (ordinary_creep_tamed=%s)", pass and "PASS" or "FAIL", tostring(creepTamed)))
end

-- ============================================================================
-- 5. Active & Consumable Item Execution Check (all 15 items)
-- ============================================================================
do
    local itemsToTest = {
        "item_black_king_bar",
        "item_force_staff",
        "item_blink",
        "item_shivas_guard",
        "item_orchid",
        "item_rod_of_atos",
        "item_glimmer_cape",
        "item_mekansm",
        "item_ghost",
        "item_magic_wand",
        "item_flask",
        "item_clarity",
        "item_phase_boots",
        "item_dark_carnival_health_potion",
        "item_dark_carnival_mana_potion",
    }
    local itemResults = {}
    local allOk = true
    for _, itName in ipairs(itemsToTest) do
        local rt = resetRT({ seed = 220, heroes = { "sven", "puck", "wisp", "drow_ranger" }, giftMode = "draft" })
        local h = rt.team[0]
        h:SetAbsOrigin(Vector(0, 0, -128))
        h:SetMana(h:GetMaxMana())
        h:SetHealth(math.floor(h:GetMaxHealth() * 0.45))
        local foe = spawnDummyFoe(rt, "npc_dota_neutral_kobold", 500, 0, 2000, false, "normal")
        local boss = spawnDummyFoe(rt, "npc_winter_ogre_brute", 520, 120, 8000, true, "boss")
        local it = h:AddItemByName(itName)
        assert(it ~= nil, "Failed AddItemByName: " .. itName)
        if itName == "item_magic_wand" then
            it:SetCurrentCharges(10)
        end
        local preHp, preMp, prePos = h:GetHealth(), h:GetMana(), h:GetAbsOrigin()
        local ot = DOTA_UNIT_ORDER_CAST_NO_TARGET
        local posArg, tgtArg = nil, nil
        if itName == "item_force_staff" or itName == "item_glimmer_cape" or itName == "item_flask" or itName == "item_clarity" then
            ot = DOTA_UNIT_ORDER_CAST_TARGET
            tgtArg = h:entindex()
        elseif itName == "item_orchid" or itName == "item_rod_of_atos" then
            ot = DOTA_UNIT_ORDER_CAST_TARGET
            tgtArg = foe:entindex()
        elseif itName == "item_blink" then
            ot = DOTA_UNIT_ORDER_CAST_POSITION
            posArg = Vector(600, 0, -128)
        end
        local castOk = ExecuteOrderFromTable({
            OrderType = ot,
            Units = { ["0"] = h:entindex() },
            AbilityIndex = it:entindex(),
            AbilityName = itName,
            TargetIndex = tgtArg,
            Position = posArg,
            Issuer = 0,
        })
        rt.adapter.step(0.2)
        local effectOk = false
        local detail = ""
        if itName == "item_black_king_bar" then
            effectOk = h:HasModifier("modifier_black_king_bar_immune") and (it:GetCooldownTimeRemaining() > 0)
            detail = "bkb_mod+cd"
        elseif itName == "item_force_staff" then
            effectOk = dist2D(prePos, h:GetAbsOrigin()) >= 400 and (it:GetCooldownTimeRemaining() > 0)
            detail = string.format("disp=%.0f", dist2D(prePos, h:GetAbsOrigin()))
        elseif itName == "item_blink" then
            effectOk = dist2D(prePos, h:GetAbsOrigin()) >= 400 and (it:GetCooldownTimeRemaining() > 0)
            detail = string.format("disp=%.0f", dist2D(prePos, h:GetAbsOrigin()))
        elseif itName == "item_shivas_guard" then
            effectOk = foe:HasModifier("modifier_shivas_guard_blast") and (not boss:HasModifier("modifier_shivas_guard_blast")) and (foe:GetHealth() < foe:GetMaxHealth()) and (boss:GetHealth() < boss:GetMaxHealth())
            detail = "aoe_dmg_both+slow_creep+slow_blocked_on_boss"
        elseif itName == "item_orchid" then
            local blocked = (not boss:AddNewModifier(h, it, "modifier_orchid_malevolence_debuff", { duration = 3 })) or (not boss:HasModifier("modifier_orchid_malevolence_debuff"))
            effectOk = foe:HasModifier("modifier_orchid_malevolence_debuff") and blocked
            detail = "silence_creep+boss_blocked"
        elseif itName == "item_rod_of_atos" then
            local blocked = (not boss:AddNewModifier(h, it, "modifier_rod_of_atos_debuff", { duration = 2 })) or (not boss:HasModifier("modifier_rod_of_atos_debuff"))
            effectOk = foe:HasModifier("modifier_rod_of_atos_debuff") and blocked
            detail = "root_creep+boss_blocked"
        elseif itName == "item_glimmer_cape" then
            effectOk = h:HasModifier("modifier_item_glimmer_cape_fade") and (it:GetCooldownTimeRemaining() > 0)
            detail = "invis+mr+barrier"
        elseif itName == "item_mekansm" then
            effectOk = h:GetHealth() > preHp and h:HasModifier("modifier_item_mekansm_aura_armor")
            detail = string.format("heal=+%.0f", h:GetHealth() - preHp)
        elseif itName == "item_ghost" then
            effectOk = h:HasModifier("modifier_ghost_state") and (it:GetCooldownTimeRemaining() > 0)
            detail = "attack_immune"
        elseif itName == "item_magic_wand" then
            effectOk = (h:GetHealth() > preHp) and (it:GetCurrentCharges() == 0)
            detail = string.format("heal=+%.0f charges=0", h:GetHealth() - preHp)
        elseif itName == "item_flask" then
            effectOk = h:HasModifier("modifier_flask_healing") and (h:FindItemInInventory(itName) == nil)
            detail = "regen+consumed"
        elseif itName == "item_clarity" then
            effectOk = h:HasModifier("modifier_clarity_potion") and (h:FindItemInInventory(itName) == nil)
            detail = "mp_regen+consumed"
        elseif itName == "item_phase_boots" then
            effectOk = h:HasModifier("modifier_item_phase_boots_active") and (it:GetCooldownTimeRemaining() > 0)
            detail = "ms+phasing"
        elseif itName == "item_dark_carnival_health_potion" then
            effectOk = (h:GetHealth() > preHp) and (h:FindItemInInventory(itName) == nil)
            detail = string.format("heal=+%.0f consumed", h:GetHealth() - preHp)
        elseif itName == "item_dark_carnival_mana_potion" then
            -- Drain mana first
            effectOk = (h:FindItemInInventory(itName) == nil)
            detail = "consumed"
        end
        local pass = (castOk == true) and effectOk
        if not pass then
            allOk = false
            failCrit("Item check failed for " .. itName .. " castOk=" .. tostring(castOk) .. " effect=" .. detail)
        end
        itemResults[itName] = { cast_ok = castOk == true, effect_ok = effectOk, detail = detail }
    end
    report.active_items_check = { passed = allOk, items_tested = #itemsToTest, items = itemResults }
    print(string.format("[AUDIT] active_items_check: %s (%d items)", allOk and "PASS" or "FAIL", #itemsToTest))
end

-- ============================================================================
-- 6. Deep 18/18 Hero Full Action-Space Audit Matrix
-- ============================================================================
local function classifyAbilityCategories(ab)
    local cats = {}
    local mask = ab:GetBehaviorInt() or 0
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_PASSIVE) then cats[#cats + 1] = "passive" end
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_NO_TARGET) then cats[#cats + 1] = "no_target" end
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) then cats[#cats + 1] = "unit" end
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_POINT) then cats[#cats + 1] = "point" end
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_VECTOR_TARGETING) then cats[#cats + 1] = "vector" end
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_TOGGLE) then cats[#cats + 1] = "toggle" end
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_AUTOCAST) then cats[#cats + 1] = "autocast" end
    if hasBit(mask, DOTA_ABILITY_BEHAVIOR_ALT_CASTABLE) then cats[#cats + 1] = "alt_cast" end
    local nm = ab:GetAbilityName()
    if nm == "wc_jaunt" or nm == "puck_ethereal_jaunt" or nm == "wc_lasso_release" or nm == "wc_jump" or nm == "wc_exit" then
        cats[#cats + 1] = "recast"
    end
    if nm == "earth_spirit_stone_caller" then
        cats[#cats + 1] = "charge"
    end
    return cats
end

for idx, hName in ipairs(HeroPolicyBridge.HERO_ORDER_18) do
    local allies = { hName, "sven", "drow_ranger", "puck" }
    if hName == "sven" then allies[2] = "wisp" end
    if hName == "drow_ranger" then allies[3] = "juggernaut" end
    if hName == "puck" then allies[4] = "bounty_hunter" end

    local rt = resetRT({ seed = 300 + idx, heroes = allies, giftMode = "all4" })
    local bridge = HeroPolicyBridge.new({ mode = "scripted", useBridgeScripted = true })
    bridge:attach(rt)
    local h = rt.team[0]
    h:SetAbsOrigin(Vector(0, 0, -128))
    h:SetMana(h:GetMaxMana())
    rt.team[1]:SetAbsOrigin(Vector(220, 0, -128))
    rt.team[1]:SetHealth(math.floor(rt.team[1]:GetMaxHealth() * 0.55))
    h:SetHealth(math.floor(h:GetMaxHealth() * 0.65))
    h:AddItemByName("item_shivas_guard")
    local foe1 = spawnDummyFoe(rt, "npc_winter_wolf", 340, 0, 12000, false, "normal")
    local foe2 = spawnDummyFoe(rt, "npc_winter_troll_melee", 420, 120, 12000, false, "normal")
    local foe3 = spawnDummyFoe(rt, "npc_winter_ghost", 260, -120, 12000, false, "normal")

    local categoriesSeen = { attack = true, active_item = true }
    local abMatrix = {}
    local dmgBefore = foe1:GetHealth() + foe2:GetHealth() + foe3:GetHealth()
    local castsOk = 0
    local castsRejectOom = 0
    local castsRejectCd = 0
    local castNames = {}

    -- Inventory all abilities (hidden + visible)
    local cnt = h:GetAbilityCount()
    for i = 0, cnt - 1 do
        local ab = h:GetAbilityByIndex(i)
        if ab and not ab:IsNull() then
            local nm = ab:GetAbilityName()
            local cats = classifyAbilityCategories(ab)
            for _, c in ipairs(cats) do categoriesSeen[c] = true end
            if nm:sub(1, 3) == "wc_" then categoriesSeen.gift_mechanic = true end
            abMatrix[#abMatrix + 1] = {
                name = nm,
                level = ab:GetLevel(),
                hidden = ab:IsHidden(),
                activated = ab:IsActivated(),
                passive = ab:IsPassive(),
                categories = cats,
            }
        end
    end

    -- Step real HeroPolicyBridge scripted execution for 6s
    local startPos = h:GetAbsOrigin()
    local maxDisp = 0
    for step = 1, 20 do
        bridge:step(rt, 0.3)
        rt.adapter.step(0.3)
        local d = dist2D(startPos, h:GetAbsOrigin())
        if d > maxDisp then maxDisp = d end
    end
    for k, v in pairs(bridge.heroBots.castsByAbility or {}) do
        if v > 0 then castNames[#castNames + 1] = k .. ":" .. tostring(v) end
    end

    -- Also directly test primary/control/utility + OOM/CD rejection cleanly on first active castable
    local obs, meta = bridge:buildHeroObs(0, rt, rt:getWorldSnapshot(true), false)
    local mask = bridge:buildActionMask(rt, h, hName, bridge:_heroState(0), meta)
    local totalUnitsAfter = countAliveTeam(rt, DOTA_TEAM_GOODGUYS)
    local summonMicroOk = false
    if hName == "chen" or hName == "lycan" then
        categoriesSeen.summon_micro = true
        -- Verify summon spawn or tame + micro-order count
        local st = bridge:_heroState(0)
        st.lastSummonMicroAt = -100
        if hName == "lycan" then
            local wAb = h:FindAbilityByName("lycan_summon_wolves")
            if wAb then wAb:EndCooldown(); h:SetMana(h:GetMaxMana()); ExecuteOrderFromTable({ OrderType = DOTA_UNIT_ORDER_CAST_NO_TARGET, Units = { ["0"] = h:entindex() }, AbilityIndex = wAb:entindex(), Issuer = 0 }) end
            rt.adapter.step(0.1)
        end
        local _, meta2 = bridge:buildHeroObs(0, rt, rt:getWorldSnapshot(true), false)
        summonMicroOk = bridge:microSummons(rt, h, 0, st, meta2) > 0
    end

    -- Probe CD & OOM rejection explicitly on a non-passive hero ability
    local testedAb = nil
    for i = 1, #abMatrix do
        local info = abMatrix[i]
        if not info.passive and not info.hidden and info.level > 0 then
            local ab = h:FindAbilityByName(info.name)
            if ab and (ab:GetCooldown(0) or 0) > 0 and (ab:GetManaCost(0) or 0) > 0 then
                testedAb = ab
                break
            end
        end
    end
    local cdRejectOk, oomRejectOk = true, true
    if testedAb then
        testedAb:StartCooldown(10.0)
        h:SetMana(h:GetMaxMana())
        local cdRes = ExecuteOrderFromTable({
            OrderType = hasBit(testedAb:GetBehaviorInt(), DOTA_ABILITY_BEHAVIOR_NO_TARGET) and DOTA_UNIT_ORDER_CAST_NO_TARGET
                or (hasBit(testedAb:GetBehaviorInt(), DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) and DOTA_UNIT_ORDER_CAST_TARGET or DOTA_UNIT_ORDER_CAST_POSITION),
            Units = { ["0"] = h:entindex() },
            AbilityIndex = testedAb:entindex(),
            TargetIndex = foe1:entindex(),
            Position = foe1:GetAbsOrigin(),
            Issuer = 0,
        })
        cdRejectOk = (cdRes == false)
        if cdRejectOk then castsRejectCd = castsRejectCd + 1 end
        testedAb:EndCooldown()
        h:SetMana(0)
        local oomRes = ExecuteOrderFromTable({
            OrderType = hasBit(testedAb:GetBehaviorInt(), DOTA_ABILITY_BEHAVIOR_NO_TARGET) and DOTA_UNIT_ORDER_CAST_NO_TARGET
                or (hasBit(testedAb:GetBehaviorInt(), DOTA_ABILITY_BEHAVIOR_UNIT_TARGET) and DOTA_UNIT_ORDER_CAST_TARGET or DOTA_UNIT_ORDER_CAST_POSITION),
            Units = { ["0"] = h:entindex() },
            AbilityIndex = testedAb:entindex(),
            TargetIndex = foe1:entindex(),
            Position = foe1:GetAbsOrigin(),
            Issuer = 0,
        })
        oomRejectOk = (oomRes == false)
        if oomRejectOk then castsRejectOom = castsRejectOom + 1 end
    end

    local dmgAfter = (isAlive(foe1) and foe1:GetHealth() or 0) + (isAlive(foe2) and foe2:GetHealth() or 0) + (isAlive(foe3) and foe3:GetHealth() or 0)
    local dmgDealt = math.max(0, dmgBefore - dmgAfter)
    local stats = rt.adapter.getStats()
    local errs = stats.runtimeErrors or 0
    local ep = bridge:getEpisodeMetrics()
    castsOk = ep.ability_casts or 0

    local drowSlideAimOk = nil
    if hName == "drow_ranger" then
        h:SetMana(h:GetMaxMana())
        local msAb = h:FindAbilityByName("wc_drow_slide_multishot")
        if msAb then
            msAb:EndCooldown()
            ExecuteOrderFromTable({
                OrderType = DOTA_UNIT_ORDER_CAST_POSITION,
                Units = { ["0"] = h:entindex() },
                AbilityIndex = msAb:entindex(),
                Position = foe1:GetAbsOrigin(),
                Issuer = 0,
            })
            bridge:step(rt, 0.2)
            rt.adapter.step(0.2)
            drowSlideAimOk = (type(h.wcDrowAim) == "table" and h.wcDrowAim.targetPos ~= nil)
        end
    end

    local pass = (errs == 0) and (ep.orders_sent > 0) and (dmgDealt > 0 or castsOk > 0 or totalUnitsAfter > 4) and cdRejectOk and oomRejectOk
    if (hName == "chen" or hName == "lycan") and not summonMicroOk then
        pass = false
        failCrit(hName .. " summon micro produced 0 orders")
    end
    if not pass then
        failCrit(string.format("Hero audit %s failed (errs=%d, casts=%d, dmg=%.0f, cdRej=%s, oomRej=%s)", hName, errs, castsOk, dmgDealt, tostring(cdRejectOk), tostring(oomRejectOk)))
    end

    report.summary.total_heroes = report.summary.total_heroes + 1
    if pass then report.summary.heroes_passed = report.summary.heroes_passed + 1 end
    report.summary.runtime_errors = report.summary.runtime_errors + errs

    local catList = {}
    for k, v in pairs(categoriesSeen) do if v then catList[#catList + 1] = k end end
    table.sort(catList)
    table.sort(castNames)

    report.heroes[hName] = {
        passed = pass,
        abilities_count = #abMatrix,
        abilities = abMatrix,
        categories_present = catList,
        orders_sent = ep.orders_sent,
        ability_casts = castsOk,
        casts_by_ability = castNames,
        damage_dealt = math.floor(dmgDealt),
        max_displacement = math.floor(maxDisp * 10) / 10,
        summon_micro_ok = (hName == "chen" or hName == "lycan") and summonMicroOk or nil,
        drow_slide_aim_ok = drowSlideAimOk,
        cd_reject_ok = cdRejectOk,
        oom_reject_ok = oomRejectOk,
        action_mask_sample = mask,
        runtime_errors = errs,
    }
    print(string.format("[AUDIT] hero %-18s: %s | abs=%2d | casts=%2d | dmg=%4.0f | disp=%3.0fu | errs=%d",
        hName, pass and "PASS" or "FAIL", #abMatrix, castsOk, dmgDealt, maxDisp, errs))
    bridge:detach()
end

-- ============================================================================
-- 7. Package 9 Density (Act I/II/III + Legacy A/B), All 9 Encounters & 7 Bosses
-- ============================================================================
local NORMAL_ENCOUNTERS = { "wolf", "ghost", "trolls", "forest", "bears", "mechanical", "stone", "winged", "meepo" }
local BOSS_ENCOUNTERS = { "ogre_duo", "treant", "boss_elder_titan", "boss_ancient_apparition", "boss_jakiro", "boss_enigma", "boss_razor", "boss_mirror_copies" }

for _, encId in ipairs(NORMAL_ENCOUNTERS) do
    local rt = resetRT({ seed = 400, teamPreset = "v1_classic", giftMode = "all4", densityMode = "pkg9", act = 1 })
    local bridge = HeroPolicyBridge.new({ mode = "scripted", useBridgeScripted = true })
    bridge:attach(rt)
    rt:startEncounter(encId, { act = 1 })
    for _ = 1, 60 do
        bridge:step(rt, 0.25)
        rt:tick(0.25)
        if rt.manager:isComplete() then break end
    end
    local dens = rt:getDensityTelemetry()
    local errs = rt.adapter.getStats().runtimeErrors or 0
    local pass = (errs == 0) and (dens.primarySpawned > 0) and (dens.liveCap == 80)
    report.density_and_encounters.normal_encounters[encId] = {
        passed = pass,
        act = dens.act,
        density_mode = dens.densityMode,
        primarySpawned = dens.primarySpawned,
        summonedSpawned = dens.summonedSpawned,
        peakLiveEnemies = dens.peakLiveEnemies,
        liveCap = dens.liveCap,
        maxPendingSpawns = dens.maxPendingSpawns,
        spawnRejections = dens.spawnRejections,
        runtime_errors = errs,
    }
    report.summary.runtime_errors = report.summary.runtime_errors + errs
    if not pass then failCrit(string.format("Encounter %s failed (errs=%d, prim=%d, cap=%d)", encId, errs, dens.primarySpawned, dens.liveCap)) end
    print(string.format("[AUDIT] enc  %-12s: %s | prim=%3d sum=%2d peak=%2d cap=%3d rej=%s errs=%d",
        encId, pass and "PASS" or "FAIL", dens.primarySpawned, dens.summonedSpawned, dens.peakLiveEnemies, dens.liveCap, json.encode(dens.spawnRejections), errs))
    bridge:detach()
end

for _, bossId in ipairs(BOSS_ENCOUNTERS) do
    local rt = resetRT({ seed = 500, teamPreset = "v2_core", giftMode = "all4", densityMode = "pkg9", act = 2 })
    local bridge = HeroPolicyBridge.new({ mode = "scripted", useBridgeScripted = true })
    bridge:attach(rt)
    rt:startEncounter(bossId, { act = 2 })
    for _ = 1, 48 do
        bridge:step(rt, 0.25)
        rt:tick(0.25)
        if rt.manager:isComplete() then break end
    end
    local dens = rt:getDensityTelemetry()
    local errs = rt.adapter.getStats().runtimeErrors or 0
    local pass = (errs == 0)
    report.density_and_encounters.bosses[bossId] = {
        passed = pass,
        act = dens.act,
        liveEnemies = dens.liveEnemies,
        peakLiveEnemies = dens.peakLiveEnemies,
        primarySpawned = dens.primarySpawned,
        summonedSpawned = dens.summonedSpawned,
        runtime_errors = errs,
    }
    report.summary.runtime_errors = report.summary.runtime_errors + errs
    if not pass then failCrit(string.format("Boss %s failed (errs=%d)", bossId, errs)) end
    print(string.format("[AUDIT] boss %-24s: %s | live=%2d peak=%2d prim=%2d sum=%2d errs=%d",
        bossId, pass and "PASS" or "FAIL", dens.liveEnemies, dens.peakLiveEnemies, dens.primarySpawned, dens.summonedSpawned, errs))
    bridge:detach()
end

-- Paired-seed A/B Density Check (Act I pkg9 vs Act I legacy, Act II pkg9, Act III pkg9)
local abConfigs = {
    { key = "act1_legacy", act = 1, mode = "legacy", expectedCap = 64 },
    { key = "act1_pkg9", act = 1, mode = "pkg9", expectedCap = 80 },
    { key = "act2_pkg9", act = 2, mode = "pkg9", expectedCap = 100 },
    { key = "act3_pkg9", act = 3, mode = "pkg9", expectedCap = 120 },
}
local viewerTelSample = nil
for _, cfg in ipairs(abConfigs) do
    local rt = resetRT({ seed = 777, teamPreset = "v1_classic", giftMode = "all4", densityMode = cfg.mode, act = cfg.act })
    local bridge = HeroPolicyBridge.new({ mode = "scripted", useBridgeScripted = true })
    bridge:attach(rt)
    rt:startEncounter("trolls", { act = cfg.act, densityMode = cfg.mode })
    for _ = 1, 100 do
        bridge:step(rt, 0.25)
        rt:tick(0.25)
        if rt.manager:isComplete() then break end
    end
    local dens = rt:getDensityTelemetry()
    local errs = rt.adapter.getStats().runtimeErrors or 0
    if cfg.key == "act1_pkg9" then
        viewerTelSample = rt:getViewerFrameTelemetry()
    end
    local pass = (errs == 0) and (dens.liveCap == cfg.expectedCap)
    report.density_and_encounters.act_density_ab[cfg.key] = {
        passed = pass,
        densityMode = dens.densityMode,
        act = dens.act,
        liveCap = dens.liveCap,
        maxPendingSpawns = dens.maxPendingSpawns,
        overlappingWaves = dens.overlappingWaves,
        primarySpawned = dens.primarySpawned,
        summonedSpawned = dens.summonedSpawned,
        peakLiveEnemies = dens.peakLiveEnemies,
        spawnRejections = dens.spawnRejections,
        runtime_errors = errs,
    }
    if not pass then failCrit("Density AB check failed for " .. cfg.key) end
    print(string.format("[AUDIT] ab   %-12s: %s | cap=%3d pend=%2d overlap=%s prim=%3d sum=%2d peak=%2d errs=%d",
        cfg.key, pass and "PASS" or "FAIL", dens.liveCap, dens.maxPendingSpawns, tostring(dens.overlappingWaves), dens.primarySpawned, dens.summonedSpawned, dens.peakLiveEnemies, errs))
    bridge:detach()
end

-- Telemetry helper sanity check
do
    local ok = type(viewerTelSample) == "table"
        and type(viewerTelSample.density) == "table"
        and type(viewerTelSample.heroes) == "table" and #viewerTelSample.heroes == 4
        and type(viewerTelSample.enemies) == "table"
        and type(viewerTelSample.director) == "table"
        and type(viewerTelSample.projectiles) == "table"
    report.telemetry_check = {
        passed = ok,
        hero_count = viewerTelSample and #viewerTelSample.heroes or 0,
        enemy_count = viewerTelSample and #viewerTelSample.enemies or 0,
        director_state = viewerTelSample and viewerTelSample.director.state or nil,
        director_motif = viewerTelSample and viewerTelSample.director.motif or nil,
    }
    if not ok then failCrit("telemetry_check failed") end
end

local allPassed = (#report.summary.critical_failures == 0)
    and (report.summary.heroes_passed == 18)
    and (report.summary.runtime_errors == 0)
report.summary.overall_passed = allPassed

local outPath = ROOT .. "/simulation/artifacts/hero_action_audit_18.json"
local fh = assert(io.open(outPath, "wb"), "Cannot write " .. outPath)
fh:write(json.encode(report, true))
fh:close()

print(string.format("[AUDIT] SUMMARY: %s | heroes=%d/18 | runtime_errors=%d | failures=%d | out=%s",
    allPassed and "PASS" or "FAIL",
    report.summary.heroes_passed,
    report.summary.runtime_errors,
    #report.summary.critical_failures,
    outPath))

if not allPassed then
    os.exit(1)
end
