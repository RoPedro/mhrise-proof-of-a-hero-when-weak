-- Behaviour tests: runs the mod against a fake REFramework + fake game managers.
-- Usage (from the repo root): lua5.4 tests/run.lua [path/to/ProofOfAHeroWhenWeak.lua]

local SCRIPT = arg[1] or "reframework/autorun/ProofOfAHeroWhenWeak.lua"
local BGM_QUEST_GROUP, BGM_QUEST_SILENCE = 2936766446, 3041563226
local SKIP = "SKIP_ORIGINAL"

-- ---------------------------------------------------------------- fake world
local function new_world(cfg_file)
    local W = {
        hooks = {}, states = {}, triggers = {}, calls = {}, log = {},
        enemies = {}, quest = { play = false, endwait = false, qtype = 0 },
    }

    -- music manager: get...State(n) returns a state param whose group is the method name and state is n
    local function param(group, id)
        return { call = function(_, n)
            if n == "get_StateGroupId" then return group end
            if n == "get_StateId" then return id end
        end }
    end
    W.mm = {
        fields = {
            _SettingsData = { get_field = function(_, k) return k end }, -- trigger id = field name
            _Container = { call = function(_, _, id) table.insert(W.triggers, id) end },
            _PlayingFight = true,
            _PlayingQuestMusic = true,
        },
        get_field = function(self, k) return self.fields[k] end,
        call = function(_, name, a)
            table.insert(W.calls, name)
            if name:find("State", 1, true) then return param(name, a) end
        end,
    }
    W.qm = { call = function(_, n)
        if n == "isPlayQuest" then return W.quest.play end
        if n == "isEndWait" then return W.quest.endwait end
        if n == "getQuestType" then return W.quest.qtype end
    end }
    W.em = { call = function(_, n, i)
        if n == "getBossEnemyCount" then return #W.enemies end
        if n == "getBossEnemy" then return W.enemies[i + 1] end
    end }

    local next_addr = 0x1000
    function W.add_enemy(props)
        next_addr = next_addr + 0x10
        local e = { addr = next_addr, name = "EmTest", hp = 1.0, capture_vital = false, limping = false,
                    capturable = true, mr = false, dead = false, captured = false }
        for k, v in pairs(props or {}) do e[k] = v end
        function e.get_address(self) return self.addr end
        function e.get_type_definition(self) return { get_name = function() return self.name end } end
        function e.call(self, n)
            local map = { checkDie = self.dead, isCapture = self.captured, getHpVitalRate = self.hp,
                          isEnableCaptureVital = self.capture_vital, isDyingWhenBlockMove = self.limping,
                          isEnableCapture = self.capturable, get_IsMasterRank = self.mr }
            return map[n]
        end
        table.insert(W.enemies, e)
        return e
    end

    -- REFramework globals
    sdk = {
        find_type_definition = function(name)
            return { name = name, get_method = function(_, m) return { name = m } end }
        end,
        hook = function(meth, pre) W.hooks[meth.name] = pre end,
        get_native_singleton = function(n) return { native = n } end,
        call_native_func = function(_, _, _, g, s) W.states[g] = s end,
        get_managed_singleton = function(n)
            if n == "snow.wwise.WwiseMusicManager" then return W.mm end
            if n == "snow.QuestManager" then return W.qm end
            if n == "snow.enemy.EnemyManager" then return W.em end
        end,
        to_managed_object = function(x) return x end,
        PreHookResult = { SKIP_ORIGINAL = SKIP },
    }
    json = { load_file = function() return cfg_file end, dump_file = function(_, t) W.saved = t end }
    log = { info = function(s) table.insert(W.log, s) end }
    re = { on_draw_ui = function(fn) W.ui = fn end }
    imgui = {
        tree_node = function() return true end, tree_pop = function() end,
        checkbox = function(_, v) return false, v end,
        slider_float = function(_, v) return false, v end,
        text = function() end, button = function() return false end, same_line = function() end,
    }

    dofile(SCRIPT)
    assert(W.hooks.update, "mod did not hook WwiseMusicManager.update")

    -- the mod acts every 10th update call: one "tick" = 10 calls (~1/6 s in game)
    function W.ticks(n) for _ = 1, n * 10 do W.hooks.update({}) end end
    function W.fired(id) for _, t in ipairs(W.triggers) do if t == id then return true end end return false end
    function W.called(name) for _, c in ipairs(W.calls) do if c == name then return true end end return false end
    function W.reset_log() W.triggers = {}; W.calls = {} end
    function W.call_hook(name) return W.hooks[name]({ nil, W.mm }) end
    return W
end

-- ---------------------------------------------------------------- test runner
local tests = {}
local function test(name, fn) table.insert(tests, { name = name, fn = fn }) end
local function check(cond, msg) if not cond then error(msg, 2) end end

local RISE, RISE_STOP = "_HyakuryuQuestTrigger", "_HyakuryuQuestStopTrigger"
local SB = "_LastBossQuestTrigger_MR"

local function weak_quest(props)
    local W = new_world()
    W.quest.play = true
    local e = W.add_enemy(props or { hp = 0.15, capture_vital = true })
    W.ticks(1)
    return W, e
end

-- ---------------------------------------------------------------- tests
test("nothing plays outside a quest", function()
    local W = new_world()
    W.add_enemy({ hp = 0.1, capture_vital = true })
    W.ticks(5)
    check(#W.triggers == 0, "a trigger fired outside a quest")
end)

test("healthy monster: normal music", function()
    local W = new_world()
    W.quest.play = true
    W.add_enemy({ hp = 0.8 })
    W.ticks(5)
    check(#W.triggers == 0, "a trigger fired with no weak monster")
end)

test("capture icon starts the Rise edition and mutes the quest music", function()
    local W = new_world()
    W.quest.play = true
    local e = W.add_enemy({ hp = 0.3 })
    W.ticks(1)
    check(not W.fired(RISE), "started too early")
    e.capture_vital = true
    W.ticks(1)
    check(W.fired(RISE), "Rise trigger not fired")
    check(W.states.getHyakuryuBattleFlowState == 2, "battle flow not set to Climax (2)")
    check(W.states[BGM_QUEST_GROUP] == BGM_QUEST_SILENCE, "quest music not muted")
    check(not W.called("stopToPlayQestMusic"), "quest track was stopped (breaks the clear fanfare)")
end)

test("Master Rank monster gets the Sunbreak edition", function()
    local W = weak_quest({ hp = 0.15, capture_vital = true, mr = true })
    check(W.fired(SB), "Sunbreak trigger not fired")
    check(not W.fired(RISE), "Rise trigger fired for a Master Rank monster")
    check(W.states.getLastBossQuestState_MR == 3, "Gaismagorm state not set to Fase2 (3)")
end)

test("limping away counts as weak (Elder Dragons)", function()
    local W = weak_quest({ hp = 0.25, capturable = false, limping = true })
    check(W.fired(RISE), "limping monster did not trigger")
end)

test("low-HP fallback only for monsters that can't be captured", function()
    local W = new_world()
    W.quest.play = true
    local e = W.add_enemy({ hp = 0.10, capturable = true })
    W.ticks(3)
    check(#W.triggers == 0, "capturable monster triggered on HP alone")
    e.capturable = false
    W.ticks(1)
    check(W.fired(RISE), "uncapturable monster at 10% HP did not trigger")
end)

test("fallback can be turned off in the settings", function()
    local W = new_world({ elder_hp_fallback = 0 })
    W.quest.play = true
    W.add_enemy({ hp = 0.05, capturable = false })
    W.ticks(3)
    check(#W.triggers == 0, "fallback triggered while set to 0")
end)

test("weak state stays after the capture icon goes away", function()
    local W, e = weak_quest()
    W.reset_log()
    e.capture_vital = false
    W.ticks(40)
    check(not W.fired(RISE_STOP), "music stopped while the weak monster is alive")
end)

test("normal music returns 18 ticks (~3 s) after the weak monster dies", function()
    local W, e = weak_quest()
    W.reset_log()
    e.dead = true
    W.ticks(17)
    check(not W.fired(RISE_STOP), "stopped before the grace period ended")
    W.ticks(1)
    check(W.fired(RISE_STOP), "did not stop after the grace period")
    check(W.states.getQuestSceneState == 2, "quest scene not restored to Battle (2)")
    check(not W.called("startToPlayQestMusic"), "restarted a quest track that was still running")
end)

test("quest track is restarted if the game had stopped it", function()
    local W, e = weak_quest()
    W.mm.fields._PlayingQuestMusic = false
    W.mm.fields._PlayingFight = false
    e.captured = true
    W.ticks(18)
    check(W.called("startToPlayQestMusic"), "quest track not restarted")
    check(W.states.getQuestSceneState == 1, "quest scene not restored to NonBattle (1)")
end)

test("music keeps playing while another weak monster is alive", function()
    local W = new_world()
    W.quest.play = true
    local a = W.add_enemy({ hp = 0.1, capture_vital = true })
    W.add_enemy({ hp = 0.2, capture_vital = true })
    W.ticks(1)
    W.reset_log()
    a.dead = true
    W.ticks(40)
    check(not W.fired(RISE_STOP), "stopped although a weak monster is still alive")
end)

test("quest clear: stops at once, no restart, stays off until the next quest", function()
    local W, e = weak_quest()
    W.reset_log()
    W.call_hook("startToPlayQuestSucceedMusic")
    check(W.fired(RISE_STOP), "did not stop on quest clear")
    check(not W.called("startToPlayQestMusic"), "restarted the quest track over the fanfare")
    W.ticks(40)
    check(not W.fired(RISE), "started again after the quest was cleared")
    -- next quest
    W.quest.play = false
    W.ticks(1)
    W.quest.play = true
    e.capture_vital = true
    W.ticks(1)
    check(W.fired(RISE), "did not work again in the next quest")
end)

test("quest fail also hands over to the game", function()
    local W = weak_quest()
    W.reset_log()
    W.call_hook("startToPlayQuestFailMusic")
    check(W.fired(RISE_STOP), "did not stop on quest fail")
end)

test("carting pauses the track, revival resumes it", function()
    local W = weak_quest()
    W.reset_log()
    W.call_hook("startToPlayPlayerDieMusic")
    check(W.fired(RISE_STOP), "did not stop on cart")
    W.ticks(10)
    check(not W.fired(RISE), "resumed while carted")
    W.call_hook("startToPlayPlayerRevivalMusic")
    W.ticks(1)
    check(W.fired(RISE), "did not resume after revival")
end)

test("game's quest-music update is skipped only while Proof of a Hero plays", function()
    local W = new_world()
    W.quest.play = true
    local e = W.add_enemy({ hp = 0.5 })
    W.ticks(1)
    check(W.hooks.updateQuestMusic({}) == nil, "skipped the game's update with nothing playing")
    e.capture_vital = true
    W.ticks(1)
    check(W.hooks.updateQuestMusic({}) == SKIP, "game's update not skipped while playing")
end)

test("Rampage quests are left alone", function()
    local W = new_world()
    W.quest.play = true
    W.quest.qtype = 256
    W.add_enemy({ hp = 0.1, capture_vital = true })
    W.ticks(5)
    check(#W.triggers == 0, "triggered in a Rampage quest")
end)

test("disabled in the settings: nothing plays", function()
    local W = new_world({ enabled = false })
    W.quest.play = true
    W.add_enemy({ hp = 0.1, capture_vital = true })
    W.ticks(5)
    check(#W.triggers == 0, "triggered while disabled")
end)

test("menu draws without errors", function()
    local W = weak_quest()
    W.ui()
end)

-- ---------------------------------------------------------------- run
local failed = 0
for _, t in ipairs(tests) do
    local ok, err = xpcall(t.fn, debug.traceback)
    if ok then
        print("ok    " .. t.name)
    else
        failed = failed + 1
        print("FAIL  " .. t.name .. "\n      " .. tostring(err):gsub("\n", "\n      "))
    end
end
print(string.format("\n%d passed, %d failed", #tests - failed, failed))
os.exit(failed == 0 and 0 or 1)
