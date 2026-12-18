-- Proof of a Hero When Weak
-- https://github.com/RoPedro/mhrise-proof-of-a-hero-when-weak  (MIT License)
--
-- When a large monster becomes weak (capture threshold, or limping away - covers Elder Dragons),
-- the quest music switches to Proof of a Hero:
--   low / high rank monster  -> Rise edition     (Rampage "Climax" music)
--   master rank / anomaly    -> Sunbreak edition (Gaismagorm phase 2 music)
-- Normal music comes back when no weak monster is left alive (captured / slain).
-- Rampage quests are left untouched.

local VERSION = "0.5.0"
local CFG_FILE = "ProofOfAHeroWhenWeak.json"
local cfg = { enabled = true, elder_hp_fallback = 0.20 }
do
    local f = json.load_file(CFG_FILE)
    if f then for k, v in pairs(f) do if cfg[k] ~= nil then cfg[k] = v end end end
end
local function save_cfg() json.dump_file(CFG_FILE, cfg) end

local function try(fn, ...)
    local ok, r = pcall(fn, ...)
    if ok then return r end
    return nil
end

-- ---------------------------------------------------------------- sound helpers
local wm_td = sdk.find_type_definition("via.wwise.WwiseManager")
local function set_state(g, s)
    local wm = sdk.get_native_singleton("via.wwise.WwiseManager")
    if wm then sdk.call_native_func(wm, wm_td, "setStateWithSave(System.UInt32, System.UInt32)", g, s) end
end
local function set_param(p)
    if p then set_state(p:call("get_StateGroupId"), p:call("get_StateId")) end
end
local BGM_QUEST_GROUP   = 2936766446 -- Wwise state group "BGM_quest"
local BGM_QUEST_SILENCE = 3041563226 -- its "Silence" value

local function trigger(m, field)
    local id = m:get_field("_SettingsData"):get_field(field)
    m:get_field("_Container"):call("trigger(System.UInt32)", id)
end

local playing = nil -- nil / "rise" / "sb"
local last_event = "-"

local function start_music(m, edition)
    -- the game's own quest track keeps running, just muted: its clear fanfare plays on it later
    try(set_state, BGM_QUEST_GROUP, BGM_QUEST_SILENCE)
    if edition == "rise" then
        try(function() set_param(m:call("getHyakuryuAreaState", 2)) end)        -- Field
        try(function() set_param(m:call("getHyakuryuVolumeTypeState", 2)) end)  -- VolMax
        try(function() set_param(m:call("getHyakuryuBattleFlowState", 2)) end)  -- Climax
        try(trigger, m, "_HyakuryuQuestTrigger")
    else
        try(function() set_param(m:call("getLastBossQuestAreaState_MR", 3)) end) -- Field
        try(function() set_param(m:call("getLastBossQuestState_MR", 3)) end)     -- Fase2
        try(trigger, m, "_LastBossQuestTrigger_MR")
    end
    playing = edition
    log.info("[PoaH] start " .. edition)
end

-- Stop Proof of a Hero and un-mute the game's quest track (set it back to the battle / exploration
-- state the game believes it is in). With restart_if_needed, restart the quest track if it was stopped.
local function stop_music(m, restart_if_needed)
    if playing == "rise" then
        try(trigger, m, "_HyakuryuQuestStopTrigger")
        try(function() set_param(m:call("getHyakuryuBattleFlowState", 0)) end)
    elseif playing == "sb" then
        try(trigger, m, "_LastBossQuestStopTrigger_MR")
        try(function() set_param(m:call("getLastBossQuestState_MR", 1)) end)
    end
    if not playing then return end
    playing = nil
    local fighting = try(function() return m:get_field("_PlayingFight") end)
    try(function() set_param(m:call("getQuestSceneState", fighting and 2 or 1)) end)
    if restart_if_needed and not try(function() return m:get_field("_PlayingQuestMusic") end) then
        try(function() m:call("startToPlayQestMusic") end)
    end
    log.info("[PoaH] stop")
end

-- hold: while set, the mod plays nothing ("quest_over" until you leave the quest, "cart" until revival)
local hold = nil

local MM = sdk.find_type_definition("snow.wwise.WwiseMusicManager")
local function hook_mm(name, pre)
    local meth = MM:get_method(name)
    if meth then sdk.hook(meth, pre, nil) else log.info("[PoaH] missing method " .. name) end
end

-- Quest end (clear / fail): stop our track BEFORE the game starts its own fanfare,
-- then let the game do everything else untouched.
for _, name in ipairs({ "startToPlayQuestSucceedMusic", "startToPlayQuestFailMusic", "questResult" }) do
    hook_mm(name, function(args)
        hold = "quest_over"
        if playing then
            local m = sdk.to_managed_object(args[2])
            if m then stop_music(m, false) end
            log.info("[PoaH] quest end via " .. name)
        end
    end)
end

-- Carted: let the game play its own music, resume after revival if a monster is still weak
hook_mm("startToPlayPlayerDieMusic", function(args)
    hold = "cart"
    if playing then
        local m = sdk.to_managed_object(args[2])
        if m then stop_music(m, false) end
    end
end)
hook_mm("startToPlayPlayerRevivalMusic", function(args)
    if hold == "cart" then hold = nil end
end)

-- While Proof of a Hero plays, keep the game's quest music logic from switching back
for _, name in ipairs({ "updateQuestMusic", "updateQuestExMusic", "updateOneAreaQuestMusic" }) do
    hook_mm(name, function(args)
        if playing then return sdk.PreHookResult.SKIP_ORIGINAL end
    end)
end

-- ---------------------------------------------------------------- weak detection
local weak_latch = {}  -- [enemy address] = reason; stays until the monster dies / is captured
local monitor = {}     -- lines for the UI
local force = nil      -- nil / "rise" / "sb" (test buttons)

local function quest_state()
    local qm = sdk.get_managed_singleton("snow.QuestManager")
    if not qm then return false, false end
    local in_quest = try(function() return qm:call("isPlayQuest") end) or false
    local ending = try(function() return qm:call("isEndWait") end) or false
    local qtype = try(function() return qm:call("getQuestType") end) or 0
    local rampage = (qtype & 256) ~= 0
    return in_quest and not ending, rampage
end

local function scan_monsters()
    local em = sdk.get_managed_singleton("snow.enemy.EnemyManager")
    if not em then return nil end
    local n = try(function() return em:call("getBossEnemyCount") end) or 0
    local want = nil
    local lines = {}
    local alive = {}
    for i = 0, n - 1 do
        local e = try(function() return em:call("getBossEnemy", i) end)
        if e then
            local addr = e:get_address()
            local name = e:get_type_definition():get_name()
            local dead = try(function() return e:call("checkDie") end)
            local captured = try(function() return e:call("isCapture") end)
            local rate = try(function() return e:call("getHpVitalRate") end)
            if dead or captured or (rate and rate <= 0) then
                weak_latch[addr] = nil
                table.insert(lines, name .. "  gone")
            else
                alive[addr] = true
                if not weak_latch[addr] then
                    if try(function() return e:call("isEnableCaptureVital") end) then
                        weak_latch[addr] = "capture icon"
                    elseif try(function() return e:call("isDyingWhenBlockMove") end) then
                        weak_latch[addr] = "limping away"
                    elseif cfg.elder_hp_fallback > 0 and rate and rate <= cfg.elder_hp_fallback
                        and try(function() return e:call("isEnableCapture") end) == false then
                        weak_latch[addr] = "low HP (can't be captured)"
                    end
                end
                local mr = try(function() return e:call("get_IsMasterRank") end)
                if weak_latch[addr] and not want then want = mr and "sb" or "rise" end
                table.insert(lines, string.format("%s  HP %s  %s  weak: %s", name,
                    rate and string.format("%.0f%%", rate * 100) or "?", mr and "MR" or "LR/HR",
                    weak_latch[addr] or "no"))
            end
        end
    end
    for addr in pairs(weak_latch) do if not alive[addr] then weak_latch[addr] = nil end end
    monitor = lines
    return want
end

local tick = 0
local grace = 0
sdk.hook(sdk.find_type_definition("snow.wwise.WwiseMusicManager"):get_method("update"), function(args)
    tick = tick + 1
    if tick % 10 ~= 0 then return end
    local m = sdk.get_managed_singleton("snow.wwise.WwiseMusicManager")
    if not m then return end

    local active, rampage = quest_state()
    local qm = sdk.get_managed_singleton("snow.QuestManager")
    local in_quest = qm and try(function() return qm:call("isPlayQuest") end)
    if not in_quest and hold == "quest_over" then hold = nil end

    local want = nil
    if active and not rampage then
        want = scan_monsters()
    else
        weak_latch = {}
        monitor = {}
    end
    if force then want = force end
    if not cfg.enabled and not force then want = nil end
    if hold then want = nil end

    -- weak monster just died / was captured: wait ~3 s before handing the music back, so a
    -- quest clear (game's fanfare) gets there first and the area theme never cuts in
    if playing and not want and not force then
        grace = grace + 1
        if grace < 18 then return end
    else
        grace = 0
    end

    if want ~= playing then
        if playing then
            stop_music(m, true)
            last_event = "stopped"
        end
        if want then
            start_music(m, want)
            last_event = "playing " .. (want == "rise" and "Rise edition" or "Sunbreak edition")
        end
    end
end, nil)

-- ---------------------------------------------------------------- UI
re.on_draw_ui(function()
    if not imgui.tree_node("Proof of a Hero When Weak  v" .. VERSION) then return end
    local c, v = imgui.checkbox("Enabled", cfg.enabled)
    if c then cfg.enabled = v; save_cfg() end
    c, v = imgui.slider_float("Low-HP trigger for monsters that can't be captured", cfg.elder_hp_fallback, 0, 0.5, "%.2f")
    if c then cfg.elder_hp_fallback = v; save_cfg() end
    imgui.text("Now: " .. (playing and (playing == "rise" and "Proof of a Hero (Rise)" or "Proof of a Hero (Sunbreak)") or "normal music"))
    imgui.text("Last change: " .. last_event .. (hold and ("   (paused: " .. hold .. ")") or ""))
    for _, l in ipairs(monitor) do imgui.text("  " .. l) end
    if imgui.tree_node("Test") then
        if imgui.button("Force Rise edition") then force = "rise" end
        imgui.same_line()
        if imgui.button("Force Sunbreak edition") then force = "sb" end
        imgui.same_line()
        if imgui.button("Stop forcing") then force = nil end
        imgui.tree_pop()
    end
    imgui.tree_pop()
end)
