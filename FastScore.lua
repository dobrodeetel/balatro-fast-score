-- Fast Score (Быстрый подсчёт)
-- Skips the long hand-scoring animation without changing the game.
--
-- How it works. When you play a hand the game computes the score at once, but almost
-- everything you then see is a queue of events (G.E_MANAGER): "+1.5 Mult" popups, the
-- count-up, money from jokers, DNA copying a card, cards flying to the discard pile.
-- Some of those events also change the game (money is added inside its event, for
-- example), so they must not be thrown away. A skip therefore does not delete anything:
-- it runs the same queue to the end as fast as the computer can, moving the game clock
-- forward so every delay is already over. Every effect happens, in the same order, with
-- the same result; only the waiting is gone.
--
-- The skip only works while a played hand is being scored (G.STATE == HAND_PLAYED) and
-- stops as soon as the game leaves that state, so drawing the next hand, the end of the
-- round and the shop look as usual.

local MOD = SMODS.current_mod

FastScore = FastScore or {}
local FS = FastScore

-- choices in the Config tab
FS.BUTTON_DELAYS = { false, 0, 1, 2, 3, 5, 10 }      -- index = MOD.config.button
FS.AUTO_DELAYS = { false, 0, 2, 3, 5, 10, 20, 30 }   -- index = MOD.config.auto

-- per-frame time budget for a skip, in seconds (keeps the window responsive)
FS.BUDGET = 0.012

-- how far the game clock moves per pass, in seconds (longer than almost any single delay;
-- a longer one just takes another pass)
FS.STEP = 10

-- In a Balatro Duo co-op run a skipped hand still takes at least this long, in seconds,
-- from Play to the score landing (see coop_wait below)
FS.COOP_MIN = 1.0

FS.skipping = false  -- a skip was asked for this hand
FS.landed = false    -- this hand's score has started to land
FS.hold = 0          -- frames to sit out before skipping on
FS.waited = false    -- the co-op wait was considered for this hand
FS.play_t = 0        -- real time this hand started being scored
FS.bursting = false  -- events are being run right now by the skip
FS.timer = 0         -- seconds this hand has been counting (game not paused)
FS.stats = { skips = 0, events = 0, frames = 0, max_ms = 0 }

local function ru()
  return G.SETTINGS and G.SETTINGS.language == 'ru'
end

local function L(en, ru_text)
  return ru() and ru_text or en
end

local function cfg_delay(list, i)
  local v = list[i or 1]
  if v == nil then return false end
  return v
end

-- the base queue is where all scoring events go
local function base_queue()
  return G.E_MANAGER and G.E_MANAGER.queues and G.E_MANAGER.queues.base
end

local function scoring()
  return G.STATE == G.STATES.HAND_PLAYED and G.STAGE == G.STAGES.RUN
end

-- something is still being counted: a blocking event in the base queue (some mods keep a
-- non-blocking event there all the time, that one does not count)
local function something_to_skip()
  local q = base_queue()
  if not q then return false end
  for _, ev in ipairs(q) do
    if ev.blocking ~= false then return true end
  end
  return false
end

-- Skip button -----------------------------------------------------------------------------

local function remove_button()
  if FS.button then
    FS.button:remove()
    FS.button = nil
  end
end

local function show_button()
  if FS.button or not G.play then return end
  FS.button = UIBox {
    definition = { n = G.UIT.ROOT, config = { align = 'cm', colour = G.C.CLEAR }, nodes = {
      { n = G.UIT.C, config = {
          id = 'fscore_skip_button', align = 'cm', minw = 2.2, minh = 0.9, padding = 0.1, r = 0.1,
          colour = G.C.ORANGE, hover = true, shadow = true, button = 'fscore_skip',
        }, nodes = {
          { n = G.UIT.T, config = { text = L('Skip', 'Пропустить'), scale = 0.45, colour = G.C.UI.TEXT_LIGHT } },
        } },
    } },
    -- to the right of the played cards: that spot is always free while a hand is scored
    config = { align = 'cr', offset = { x = 0.4, y = 0 }, major = G.play, bond = 'Weak' },
  }
end

G.FUNCS.fscore_skip = function(e)
  FS.request_skip('button')
end

function FS.request_skip(why)
  if FS.skipping or not scoring() then return end
  FS.skipping = true
  FS.stats.skips = FS.stats.skips + 1
  remove_button()
  if MOD.config.mute ~= false then play_sound('whoosh2', 1.3, 0.5) end
  if sendDebugMessage then sendDebugMessage('skip (' .. tostring(why) .. ')', 'FastScore') end
end

-- The skip itself -------------------------------------------------------------------------

-- a cheap fingerprint of the queues, to notice when nothing moves any more
-- (for example an event waiting for the co-op partner)
local function fingerprint()
  local n, first = 0, nil
  for _, q in pairs(G.E_MANAGER.queues) do
    n = n + #q
    if q == base_queue() then first = q[1] end
  end
  return n, first
end

-- The next event in line (the first blocking one in the base queue).
local function next_event()
  for _, ev in ipairs(base_queue()) do
    if ev.blocking ~= false then return ev end
  end
end

-- the count-up of the hand's score into the round score (an 'ease' event on G.GAME.chips)
local function is_score_count(ev)
  return ev and ev.trigger == 'ease' and ev.ease and ev.ease.ref_table == G.GAME and ev.ease.ref_value == 'chips'
end

-- The count-up event of this hand, if it is queued, and whether it is reached: the game
-- writes the score with a NON-blocking ease event (functions/state_events.lua, evaluate_play),
-- which starts as soon as no blocking event is ahead of it and then runs alongside the rest.
local function score_count()
  local blocked = false
  for _, ev in ipairs(base_queue()) do
    if is_score_count(ev) then return ev, not blocked end
    if ev.blocking ~= false then blocked = true end
  end
end

-- The hand's score has started to land in the round score.
local function score_landing()
  local ev = score_count()
  return ev ~= nil and ev.ease.start_time ~= nil
end

local function duo_coop()
  local ok, on = pcall(function() return DUO and DUO.coop and DUO.coop() end)
  return ok and on
end

-- Balatro Duo: when a hand wins the round, Duo ends it unless the partner has said "I'm
-- playing a hand". That message takes a moment to arrive, and an unskipped hand always
-- takes longer than that. A hand skipped at once did not (bot run: the partner's message
-- came 0.4 s after Play, the round was already over, its points were lost: 388 vs 416).
-- So in co-op a skipped hand waits until FS.COOP_MIN seconds after Play before its score
-- lands. The wait is a blocking event put at the front of the queue just before the
-- count-up would start, so nothing else changes.
local function coop_wait()
  if FS.waited or not duo_coop() then return end
  local ev, reached = score_count()
  if not (ev and reached and ev.ease.start_time == nil) then return end
  FS.waited = true
  local until_t = FS.play_t + FS.COOP_MIN
  if love.timer.getTime() >= until_t then return end
  local wait = Event({
    trigger = 'immediate',
    func = function() return love.timer.getTime() >= until_t or not scoring() end,
  })
  wait.fscore_wait = true
  G.E_MANAGER:add_event(wait, 'base', true)
end

local function dbg(fmt, ...)
  if MOD.config.debug and sendDebugMessage then
    sendDebugMessage(string.format('%.3f ', love.timer.getTime()) .. string.format(fmt, ...), 'FastScore')
  end
end

-- Run the event queue forward until it is empty, the hand is over, nothing moves any
-- more or this frame's time budget is used up. Next frame goes on where this one stopped.
local function burst()
  if G.SETTINGS.paused then return end
  local why = 'empty'
  local t0 = love.timer.getTime()
  local em = G.E_MANAGER
  local still = 0
  FS.bursting = true
  FS.stats.frames = FS.stats.frames + 1
  local ok, err = pcall(function()
    while scoring() and something_to_skip() do
      coop_wait()
      local nx = next_event()
      if nx and nx.fscore_wait and not nx.func() then why = 'coop wait'; break end
      -- The hand's score has started to land in the round score: move the clock past
      -- the end of the count-up and sit out one frame, so the game lands the score itself
      -- in its own queue pass while the hand is still being played. Other mods look at that
      -- frame: Balatro Duo adds the partner's points there (when the skip landed the score
      -- and ended the hand in one go, a bot run lost them: host 171, guest 156).
      if score_landing() then
        G.TIMERS.TOTAL = G.TIMERS.TOTAL + FS.STEP
        FS.landed = true
        FS.hold = 1
        why = 'landing'
        break
      end
      local n0, f0 = fingerprint()
      -- every 'after' / 'ease' / 'before' delay counts against G.TIMERS.TOTAL:
      -- move it forward so the delays already started are over
      G.TIMERS.TOTAL = G.TIMERS.TOTAL + FS.STEP
      em:update(0, true)
      local n1, f1 = fingerprint()
      FS.stats.events = FS.stats.events + math.max(0, n0 - n1)
      if n1 == n0 and f1 == f0 then
        still = still + 1
        -- two passes with no change: an event is waiting for something outside the
        -- queue (the game's own state update, the network); let the frame run
        if still >= 2 then why = 'still'; break end
      else
        still = 0
      end
      if love.timer.getTime() - t0 > FS.BUDGET then why = 'budget'; break end
    end
    -- the count-up may be next in line now: the game's own queue pass next frame must
    -- not start it before the co-op wait is in place
    if scoring() then coop_wait() end
  end)
  FS.bursting = false
  dbg('burst end=%s state=%s chips=%s q=%d', why, tostring(G.STATE), tostring(G.GAME.chips), #base_queue())
  FS.stats.max_ms = math.max(FS.stats.max_ms, (love.timer.getTime() - t0) * 1000)
  if not ok and sendErrorMessage then sendErrorMessage('skip failed: ' .. tostring(err), 'FastScore') end
  if not ok then error(err, 0) end
end

-- no sound spam while a skip runs
local play_sound_ref = play_sound
function play_sound(...)
  if FS.bursting and MOD.config.mute ~= false then return end
  return play_sound_ref(...)
end

local game_update_ref = Game.update
function Game:update(dt)
  game_update_ref(self, dt)
  if FS.skipping then dbg('frame state=%s chips=%s landing=%s', tostring(G.STATE), tostring(G.GAME and G.GAME.chips), tostring(score_landing())) end

  if not scoring() then
    FS.skipping = false
    FS.landed = false
    FS.hold = 0
    FS.waited = false
    FS.play_t = love.timer.getTime()
    FS.timer = 0
    remove_button()
    return
  end

  if not something_to_skip() then
    -- nothing left to count (for example waiting for the co-op partner): no button
    remove_button()
    return
  end

  -- the score already landed without a skip: the little that is left runs as usual
  if not FS.landed and score_landing() then FS.landed = true end
  if FS.landed and not FS.skipping then
    remove_button()
    return
  end
  if FS.hold > 0 then
    FS.hold = FS.hold - 1
    return
  end

  if not G.SETTINGS.paused then FS.timer = FS.timer + dt end

  if not FS.skipping then
    local auto = cfg_delay(FS.AUTO_DELAYS, MOD.config.auto)
    if auto and FS.timer >= auto then
      FS.request_skip(auto == 0 and 'always' or 'timer')
    else
      local b = cfg_delay(FS.BUTTON_DELAYS, MOD.config.button)
      if b and FS.timer >= b then show_button() end
    end
  end

  if FS.skipping then burst() end
end

-- Config tab ---------------------------------------------------------------------------------

local function secs(n)
  return L(n .. ' s', n .. ' с')
end

local function cycle(field, label, names)
  local cb = 'fscore_set_' .. field
  G.FUNCS[cb] = function(args)
    MOD.config[field] = args.to_key
  end
  local cur = MOD.config[field]
  if type(cur) ~= 'number' or cur < 1 or cur > #names then cur = 1 end
  return { n = G.UIT.R, config = { align = 'cm', padding = 0.05 }, nodes = {
    create_option_cycle({
      label = label, options = names, current_option = cur, opt_callback = cb,
      w = 4.5, scale = 0.8, colour = G.C.RED,
    }),
  } }
end

local function toggle(field, label)
  return { n = G.UIT.R, config = { align = 'cm', padding = 0.05 }, nodes = {
    create_toggle({ label = label, ref_table = MOD.config, ref_value = field, w = 5 }),
  } }
end

local function note(text)
  return { n = G.UIT.R, config = { align = 'cm', padding = 0.03 }, nodes = {
    { n = G.UIT.T, config = { text = text, scale = 0.3, colour = G.C.UI.TEXT_LIGHT } },
  } }
end

local function delay_names(list, never, now)
  local t = {}
  for i, v in ipairs(list) do
    if v == false then t[i] = never
    elseif v == 0 then t[i] = now
    else t[i] = L('after ', 'через ') .. secs(v) end
  end
  return t
end

MOD.config_tab = function()
  return { n = G.UIT.ROOT, config = { align = 'cm', padding = 0.1, r = 0.1, colour = G.C.BLACK, minw = 8 }, nodes = {
    cycle('button', L('Skip button', 'Кнопка «Пропустить»'),
      delay_names(FS.BUTTON_DELAYS, L('Off', 'Нет'), L('Right away', 'Сразу'))),
    cycle('auto', L('Skip on its own', 'Пропускать само'),
      delay_names(FS.AUTO_DELAYS, L('Never', 'Никогда'), L('Always', 'Всегда'))),
    toggle('mute', L('No sounds while skipping', 'Без звуков при пропуске')),
    note(L('The button shows up after you play a hand, while it is being scored.',
      'Кнопка появляется после «Сыграть руку», пока идёт подсчёт.')),
    note(L('A skip only hurries the animation: money, DNA copies and every other',
      'Пропуск только ускоряет анимацию: деньги, копии от DNA и другие')),
    note(L('effect still happen, and the score is the same.',
      'эффекты всё равно срабатывают, и счёт тот же.')),
  } }
end
