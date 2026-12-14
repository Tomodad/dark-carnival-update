return function(scope)
local has, B_TOGGLE, mark, sent = scope.has, scope.B_TOGGLE, scope.mark, scope.sent
local fight, optional, origin, SILENCED = scope.fight, scope.optional, scope.origin, scope.SILENCED
local HEXED, dist, B_NO_TARGET, B_POINT = scope.HEXED, scope.dist, scope.B_NO_TARGET, scope.B_POINT
local B_UNIT, ready, TEAM_ENEMY_BIT, cast_route_ok = scope.B_UNIT, scope.ready, scope.TEAM_ENEMY_BIT, scope.cast_route_ok
local cast_point, special, RADIUS_KEYS = scope.cast_point, scope.special, scope.RADIUS_KEYS

--#region Largo: Amphibian Rhapsody brain
-- Largo's ultimate swaps his bar for three songs, and a song only WORKS when strummed on the
-- 1-second beat (0.4 s grace). The generic caster skips these abilities entirely; this brain
-- owns them. It keeps a simple 1 s metronome and picks the note by the moment:
--   1) Island Elixir (heal)   when our or an ally's HP is low
--   2) Hotfeet Hustle (speed) while we are kiting / fleeing
--   3) Bullbelly Blitz (dmg)  otherwise - it stacks Groovin' (armour + cheaper songs) and
--      turns on everyone's spell amplification
-- Entering the Rhapsody is gated like any ultimate: a boss or an enemy hero is in the fight,
-- or a crowd that is not already dying stands around us. Songs themselves are kept rolling on
-- the beat all fight long, creeps included - so the ability bar never sits idle - and Largo
-- steps out of song mode once there is nothing worth singing to, so he can attack again.
local largo_mem = {
	next_beat = 0, on = false, leave_at = nil, last_seen = 0,
	toggled_on_at = 0, last_toggle = 0, song_since = nil,
	ult_mode = nil, pending_toggle = nil,
	beat_t0 = nil, last_beat_idx = 0, last_prev_tick = 0, last_strum_at = 0, last_hit_fx_t = 0, using_pt = false,
	phase_off = -0.05, phase_locked = false, phase_seq_idx = 1,
	phase_seq = {-0.05, 0.00, -0.10, 0.05, -0.15, 0.11, -0.20, 0.18, 0.30, 0.44, 0.58, 0.72},
	last_groovin_stacks = 0, last_groovin_die = 0, check_hit_at = 0, miss_streak = 0,
	last_song_kind = nil, heal_streak = 0,
}

local function largo_kit(hero)
	local ult, blitz, hustle, elixir, frog, lick, croak
	for i = 0, 25 do
		local ab = NPC.GetAbilityByIndex(hero, i)
		if ab then
			local n = (Ability.GetName(ab) or ""):lower()
			if n ~= "" and not n:find("^special_bonus") then
				if not blitz and (n:find("bullbelly", 1, true) or n:find("blitz", 1, true) or n:find("fight_song", 1, true) or (n:find("largo", 1, true) and n:find("song_1", 1, true))) then
					blitz = ab
				elseif not hustle and (n:find("hotfeet", 1, true) or n:find("hustle", 1, true) or n:find("speed_song", 1, true) or n:find("double_time", 1, true) or (n:find("largo", 1, true) and n:find("song_2", 1, true))) then
					hustle = ab
				elseif not elixir and (n:find("island", 1, true) or n:find("elixir", 1, true) or n:find("good_vibrations", 1, true) or n:find("vibrat", 1, true) or n:find("healing_song", 1, true) or n:find("heal_song", 1, true) or (n:find("largo", 1, true) and n:find("song_3", 1, true))) then
					elixir = ab
				elseif not ult and (n:find("amphibian", 1, true) or n:find("rhapsody", 1, true))
					and not n:find("song", 1, true) and not n:find("end", 1, true) and not n:find("stop", 1, true) then
					ult = ab
				elseif not frog and n:find("frogstomp", 1, true) then
					frog = ab
				elseif not lick and (n:find("catchy_lick", 1, true) or (n:find("largo", 1, true) and n:find("lick", 1, true))) then
					lick = ab
				elseif not croak and (n:find("croak_of_genius", 1, true) or (n:find("largo", 1, true) and n:find("croak", 1, true))) then
					croak = ab
				end
			end
		end
	end
	-- Slot fallback while singing: Amphibian Rhapsody always swaps slots 0/1/2 (Q/W/E) to the 3 song buttons!
	if not blitz or not hustle or not elixir then
		local q, w, e = NPC.GetAbilityByIndex(hero, 0), NPC.GetAbilityByIndex(hero, 1), NPC.GetAbilityByIndex(hero, 2)
		local function is_song_slot(ab)
			if not ab or Ability.IsHidden(ab) then return false end
			local n = (Ability.GetName(ab) or ""):lower()
			return n:find("song", 1, true) ~= nil or (n:find("largo", 1, true) ~= nil
				and not n:find("frogstomp", 1, true) and not n:find("lick", 1, true)
				and not n:find("croak", 1, true) and not n:find("amphibian", 1, true) and not n:find("rhapsody", 1, true))
		end
		if not blitz and is_song_slot(q) then blitz = q end
		if not hustle and is_song_slot(w) then hustle = w end
		if not elixir and is_song_slot(e) then elixir = e end
	end
	if ult and not blitz and not hustle and not elixir and not largo_mem.diag and Log and Log.Write then
		largo_mem.diag = true
		for i = 0, 25 do
			local ab = NPC.GetAbilityByIndex(hero, i)
			if ab then
				local n = Ability.GetName(ab) or "?"
				if n:lower():find("largo", 1, true) then Log.Write("[DC-Largo] способность: " .. n) end
			end
		end
	end
	return ult, blitz, hustle, elixir, frog, lick, croak
end

local function largo_log(fmt, ...)
	if Log and Log.Write then Log.Write("[DC-Largo] " .. string.format(fmt, ...)) end
end

local function largo_rhapsody_mod(hero, since_t)
	local best, best_ct = nil, -1
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if (mn:find("amphibian_rhapsody", 1, true) or mn:find("largo_rhapsody", 1, true))
			and not mn:find("cooldown", 1, true) and not mn:find("groovin", 1, true)
			and not mn:find("passive", 1, true)
			and not mn:find("intrinsic", 1, true) and not mn:find("aura", 1, true) then
			local ct = Modifier.GetCreationTime(m) or 0
			if (not since_t or since_t <= 0 or ct >= since_t - 2.0) and ct > best_ct then
				best, best_ct = m, ct
			end
		end
	end
	return best
end

local function largo_groovin_state(hero)
	local stacks, die, applied = 0, 0, 0
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		if mn:find("groovin", 1, true) or mn:find("fight_song", 1, true) or mn:find("bullbelly", 1, true)
			or mn:find("healing_song", 1, true) or mn:find("island_elixir", 1, true)
			or mn:find("good_vibrations", 1, true) or mn:find("vibrat", 1, true)
			or mn:find("double_time", 1, true) or mn:find("hotfeet", 1, true) then
			local sc = Modifier.GetStackCount(m) or 0
			local dt = Modifier.GetDieTime(m) or 0
			local ap = (Modifier.GetLastAppliedTime and Modifier.GetLastAppliedTime(m)) or 0
			if sc > stacks then stacks = sc end
			if dt > die then die = dt end
			if ap > applied then applied = ap end
		end
	end
	return stacks, die, applied
end

local function performing(ult,blitz,hustle,elixir)
	-- Slots may be missing while the game swaps the bar, including slot one.
	if (blitz and not Ability.IsHidden(blitz)) or (hustle and not Ability.IsHidden(hustle))
		or (elixir and not Ability.IsHidden(elixir)) then return true end
	if not ult then return false end
	local ok,on=pcall(Ability.GetToggleState,ult)
	return ok and on==true
end

local function largo_is_singing(hero,ult,blitz,hustle,elixir,t)
	if performing(ult,blitz,hustle,elixir) then return true end
	local p=largo_mem.pending_toggle
	return p~=nil and p.hero==hero and p.want and t>=p.at and t-p.at<0.35
end

function fight.largo_active(hero)
	if not hero then return false end
	local name=NPC.GetUnitName(hero)
	if name~="npc_dota_hero_largo" and name~="npc_dota_hero_largo_dc" then return false end
	local ult,blitz,hustle,elixir=largo_kit(hero)
	return largo_is_singing(hero,ult,blitz,hustle,elixir,GameRules.GetGameTime())
end

local function largo_beat_interval(hero, ult, rmod)
	-- 1) If the active Rhapsody modifier has an explicit server ThinkInterval in [0.45..2.0], trust it!
	if rmod and Modifier.GetThinkInterval then
		local ok_ti, ti = pcall(Modifier.GetThinkInterval, rmod)
		if ok_ti and type(ti) == "number" and ti >= 0.45 and ti <= 2.0 then
			return ti
		end
	end
	if ult then
		local lvl = Ability.GetLevel(ult)
		if lvl and lvl > 0 then
			for _, k in ipairs({"rhythm_interval", "beat_interval", "song_interval", "beat_period", "rhythm_period", "interval", "tempo"}) do
				local ok, v = pcall(Ability.GetLevelSpecialValueFor, ult, k)
				if ok and type(v) == "number" and v >= 0.45 and v <= 2.0 then
					return v
				end
			end
		end
	end
	-- Standard Amphibian Rhapsody tempo is 1.00s (60 BPM); note that largo_song_double_time is the W move-speed song, NOT 2x tempo!
	return 1.00
end

-- Auto-adapt Toggle vs CastNoTarget for Amphibian Rhapsody; use push=false so order callbacks never block instant songs/toggle!
local function largo_switch_ult(hero, ult, push, tag, want_on, t)
	local target_ab = ult
	-- When turning OFF, check if a dedicated visible end/stop/cancel sub-ability appeared
	if not want_on then
		for i = 0, 25 do
			local ab = NPC.GetAbilityByIndex(hero, i)
			if ab and ab ~= ult and not Ability.IsHidden(ab) and Ability.IsActivated(ab) then
				local n = (Ability.GetName(ab) or ""):lower()
				if (n:find("rhapsody", 1, true) or n:find("amphibian", 1, true))
					and (n:find("end", 1, true) or n:find("stop", 1, true) or n:find("cancel", 1, true) or n:find("off", 1, true)) then
					target_ab = ab
					break
				end
			end
		end
	end
	if not want_on and (Ability.IsHidden(target_ab) or (Ability.GetCooldown(target_ab) or 0)>0) then return false end
	local uflags = Ability.GetBehavior(target_ab, false) or Ability.GetBehavior(target_ab, true) or 0
	if not largo_mem.ult_mode then
		largo_mem.ult_mode = has(uflags, B_TOGGLE) and "toggle" or "cast"
	end
	local mode = (target_ab ~= ult) and "cast" or largo_mem.ult_mode
	local ok_c, err_c
	if mode == "toggle" then
		ok_c, err_c = pcall(Ability.Toggle, target_ab, false, false, true, tag)
	else
		ok_c, err_c = pcall(Ability.CastNoTarget, target_ab, false, false, true, tag)
	end
	if not ok_c or err_c==false then
		largo_log("ошибка переключения ульта (%s): %s", mode, tostring(err_c))
		return false
	end
	mark(target_ab)
	largo_mem.last_toggle = t
	largo_mem.pending_toggle = {hero = hero, want = want_on, at = t, mode = mode, uflags = uflags, name = Ability.GetName(target_ab) or "?"}
	return true
end

local function largo_note_ready(hero, s)
	if not s or Ability.IsHidden(s) then return false end
	local idx = Entity.GetIndex(s)
	local last = sent[idx]
	if last then
		local dt = GameRules.GetGameTime() - last
		if dt < 0 then sent[idx] = nil elseif dt < 0.22 then return false end
	end
	local mana = NPC.GetMana(hero) or 0
	if Ability.IsCastable(s, mana) then return true end
	-- Fallback for swapped Rhapsody sub-abilities whose static level may report 0 while activated!
	if Ability.IsActivated(s) and (Ability.GetCooldown(s) or 0) <= 0.05 and mana >= (Ability.GetManaCost(s) or 0) then
		return true
	end
	return false
end

local function largo_dump_song_diag(hero, ult, blitz, hustle, elixir, t, rmod)
	if largo_mem.diag_song or not (Log and Log.Write) then return end
	largo_mem.diag_song = true
	local sn = {}
	local mana = NPC.GetMana(hero) or 0
	for _, s in ipairs({blitz, hustle, elixir}) do
		if s then
			sn[#sn + 1] = string.format("%s(h=%s,a=%s,l=%d,cd=%.2f,mc=%.0f,c=%s)",
				tostring(Ability.GetName(s)),
				tostring(Ability.IsHidden(s)), tostring(Ability.IsActivated(s)),
				Ability.GetLevel(s) or 0, Ability.GetCooldown(s) or 0,
				Ability.GetManaCost(s) or 0, tostring(Ability.IsCastable(s, mana)))
		end
	end
	local rm_name = rmod and (Modifier.GetName(rmod) or "?") or "nil"
	local rm_ti = (rmod and Modifier.GetThinkInterval and select(2, pcall(Modifier.GetThinkInterval, rmod))) or 0
	local rm_pt = (rmod and Modifier.GetPreviousTick and select(2, pcall(Modifier.GetPreviousTick, rmod))) or 0
	local rm_ct = (rmod and Modifier.GetCreationTime(rmod)) or 0
	local mods_s = {}
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = Modifier.GetName(m) or ""
		if mn:lower():find("largo", 1, true) or mn:lower():find("rhapsody", 1, true) or mn:lower():find("groov", 1, true) or mn:lower():find("song", 1, true) then
			mods_s[#mods_s + 1] = string.format("%s(ct=%.2f,st=%d)", mn, Modifier.GetCreationTime(m) or 0, Modifier.GetStackCount(m) or 0)
		end
	end
	largo_log("вход в ноты: beat=%.2f rmod=%s(ct=%.2f,ti=%.2f,pt=%.2f) songs=[%s] mods=[%s]",
		largo_beat_interval(hero, ult, rmod), rm_name, rm_ct, tonumber(rm_ti) or 0, tonumber(rm_pt) or 0,
		table.concat(sn, ", "), table.concat(mods_s, ", "))
end

local function largo_has_buff(hero, pats)
	for _, m in ipairs(NPC.GetModifiers(hero) or {}) do
		local mn = (Modifier.GetName(m) or ""):lower()
		for _, p in ipairs(pats) do
			if mn:find(p, 1, true) then return true end
		end
	end
	return false
end

-- Capture rhythm beat particles on Largo if Dota 2 spawns one per beat
function fight.largo_on_particle(data)
	if not data or not data.name then return end
	local nm = data.name:lower()
	if not (nm:find("largo", 1, true) or nm:find("rhapsody", 1, true)) then return end
	local hero = Heroes.GetLocal()
	if not hero or not Entity.IsAlive(hero) then return end
	if data.entity and data.entity ~= hero and data.entityForModifiers and data.entityForModifiers ~= hero then return end
	if largo_mem.on then
		local t = GameRules.GetGameTime()
		-- Every successful on-beat note spawns song AoE/buff particles on Largo (authoritative HIT signal even at max stacks!)
		if nm:find("aoe", 1, true) or nm:find("buff_caster", 1, true) or nm:find("fightsong", 1, true)
			or nm:find("double_time", 1, true) or nm:find("good_vibrations", 1, true)
			or nm:find("vibrat", 1, true) or nm:find("heal", 1, true) or nm:find("speed", 1, true) then
			largo_mem.last_hit_fx_t = t
		end
		if nm:find("beat", 1, true) or nm:find("rhythm", 1, true) or nm:find("pulse", 1, true) or nm:find("tempo", 1, true) or nm:find("ring", 1, true) then
			if largo_mem.last_beat_fx and (t - largo_mem.last_beat_fx) >= 0.45 and (t - largo_mem.last_beat_fx) <= 2.0 then
				largo_mem.fx_beat_interval = t - largo_mem.last_beat_fx
			end
			largo_mem.last_beat_fx = t
		end
		largo_mem.fx_seen = largo_mem.fx_seen or {}
		if not largo_mem.fx_seen[nm] and (largo_mem.fx_seen_n or 0) < 4 then
			largo_mem.fx_seen[nm] = true
			largo_mem.fx_seen_n = (largo_mem.fx_seen_n or 0) + 1
			largo_log("fx: %s (dt=%.2f)", nm, t - (largo_mem.beat_t0 or t))
		end
	end
end

-- Scan ONLY real allied heroes actually inside Island Elixir's heal radius (excludes distant >780u teammates,
-- illusions, dormant units, and Tempest Doubles so Largo never gets permanently stuck spamming Heal!)
function largo_mem.heal_need(hero, elixir)
	local heal_r = 780
	if elixir and optional.specialValue then
		for _, k in ipairs({"radius", "aoe_radius", "song_radius", "aura_radius"}) do
			local ok_v, v = pcall(optional.specialValue, elixir, k)
			if ok_v and type(v) == "number" and v >= 450 and v <= 1050 then
				heal_r = v
				break
			end
		end
	end
	local hx, hy = origin(hero)
	local team = Entity.GetTeamNum(hero)
	local near = Heroes.InRadius and Heroes.InRadius(Vector(hx, hy, 0), heal_r, team, Enum.TeamType.TEAM_FRIEND, true, true) or {}
	local min_hp, hurt_cnt = 1.0, 0
	for _, u in ipairs(near) do
		if u ~= hero and Entity.IsAlive(u) and not Entity.IsDormant(u) and not NPC.IsIllusion(u) then
			local is_td = false
			if optional.isDouble then
				local ok_td, v_td = pcall(optional.isDouble, u)
				if ok_td and v_td then is_td = true end
			end
			if not is_td then
				local uhp = Entity.GetHealth(u) / math.max(1, Entity.GetMaxHealth(u))
				if uhp < min_hp then min_hp = uhp end
				if uhp < 0.76 then hurt_cnt = hurt_cnt + 1 end
			end
		end
	end
	return min_hp, hurt_cnt
end

-- Phase-locked beat strummer (called at full OnUpdate frame rate AND inside fight.largo_step!)
local function largo_strum_on_beat(hero, ult, blitz, hustle, elixir, ctx, t)
	if NPC.IsStunned(hero) or NPC.HasState(hero, SILENCED) or NPC.HasState(hero, HEXED) then return false end
	local rmod = largo_rhapsody_mod(hero, largo_mem.song_since or t)
	local beat = largo_mem.fx_beat_interval or largo_beat_interval(hero, ult, rmod)

	-- Auto-calibrate phase offset after EVERY strum (recognizes Groovin' stack gain, buff refresh, AND LastAppliedTime!)
	if largo_mem.check_hit_at and largo_mem.check_hit_at > 0 and t >= largo_mem.check_hit_at then
		largo_mem.check_hit_at = 0
		local st_now, die_now, app_now = largo_groovin_state(hero)
		local prev_st = largo_mem.last_groovin_stacks or 0
		local prev_die = largo_mem.last_groovin_die or 0
		local prev_app = largo_mem.last_groovin_app or 0
		local lost_stack = prev_st > 0 and st_now < prev_st
		local fx_hit = (largo_mem.last_hit_fx_t or 0) >= (largo_mem.last_strum_at or 0) - 0.02
		-- Max Groovin' stacks can cap at 3/4/5 depending on ult level/talents: holding >=3 stacks without dropping a stack IS a HIT!
		local hit = (st_now > prev_st)
			or fx_hit
			or (die_now > prev_die + 0.10)
			or (app_now > prev_app + 0.10)
			or (not lost_stack and prev_st >= 3 and st_now >= prev_st)
		if (largo_mem.strum_logs or 0) < 8 then
			largo_mem.strum_logs = (largo_mem.strum_logs or 0) + 1
			largo_log("нота %s #%d -> %s (st=%d->%d die=%.2f->%.2f fx=%s off=%.2f)",
				tostring(largo_mem.last_note_name or "?"), largo_mem.last_beat_idx or 0,
				hit and "HIT" or "MISS", prev_st, st_now, prev_die, die_now, tostring(fx_hit), largo_mem.phase_off or 0)
		end
		if hit then
			largo_mem.phase_locked = true
			largo_mem.miss_streak = 0
		else
			largo_mem.miss_streak = (largo_mem.miss_streak or 0) + 1
			-- Once phase is locked, ONLY recalibrate when we truly lost Groovin' stacks or stayed at 0 stacks twice in a row!
			local real_miss = lost_stack or (st_now == 0)
			if (not largo_mem.phase_locked and largo_mem.miss_streak >= 1)
				or (real_miss and largo_mem.miss_streak >= 2) then
				largo_mem.miss_streak = 0
				largo_mem.phase_locked = false
				local seq = largo_mem.phase_seq
				largo_mem.phase_seq_idx = ((largo_mem.phase_seq_idx or 1) % #seq) + 1
				largo_mem.phase_off = seq[largo_mem.phase_seq_idx]
				largo_mem.last_beat_idx = math.max(0, math.floor(((t - (largo_mem.beat_t0 or t) - largo_mem.phase_off) - 0.12) / beat))
			end
		end
	end

	-- Prefer the server modifier's live interval-think clock (GetPreviousTick) ONLY when rmod actually ticks at beat cadence;
	-- once aligned to server_pt (`using_pt`), keep beat_t0 stable between ticks (never oscillate back to CreationTime!).
	local server_pt = 0
	if rmod and Modifier.GetPreviousTick and Modifier.GetThinkInterval then
		local ok_ti, ti = pcall(Modifier.GetThinkInterval, rmod)
		if ok_ti and type(ti) == "number" and ti >= 0.45 and ti <= 2.0 then
			local ok_pt, pt = pcall(Modifier.GetPreviousTick, rmod)
			if ok_pt and type(pt) == "number" and pt > 0 and (t - pt) >= -0.05 and (t - pt) <= beat * 1.5 then
				server_pt = pt
			end
		end
	end
	local fallback_t0 = (rmod and Modifier.GetCreationTime(rmod))
		or largo_mem.beat_t0
		or ((largo_mem.song_since and largo_mem.song_since > 0) and largo_mem.song_since or nil)
		or t
	local t0 = largo_mem.using_pt and (largo_mem.beat_t0 or fallback_t0) or fallback_t0
	if server_pt > 0 and math.abs(server_pt - (largo_mem.last_prev_tick or 0)) > 0.25 then
		-- Align beat_t0 phase directly to the server's live beat tick (zero drift across pauses/lag!)
		local cur_t0 = largo_mem.beat_t0 or fallback_t0
		local k = math.max(0, math.floor((server_pt - cur_t0) / beat + 0.5))
		t0 = server_pt - k * beat
		largo_mem.last_prev_tick = server_pt
		largo_mem.using_pt = true
	end
	local off = largo_mem.phase_off or -0.05
	if not largo_mem.beat_t0 or math.abs(t0 - largo_mem.beat_t0) > 0.02 then
		largo_mem.beat_t0 = t0
		largo_mem.last_beat_idx = math.max(0, math.floor((t - t0 - off - 0.14) / beat))
	end
	local elapsed = t - largo_mem.beat_t0 - off
	if elapsed < beat * 0.72 then return false end
	local beat_idx = math.floor((elapsed + 0.05) / beat)
	if beat_idx < 1 or beat_idx <= (largo_mem.last_beat_idx or 0) then return false end
	local beat_t = largo_mem.beat_t0 + off + beat_idx * beat
	-- Fire centered on the server beat (with ping lead in `phase_off`), never way late (+0.22s+) where it misses!
	if t < beat_t - 0.015 then return false end
	if t > beat_t + 0.22 then
		-- Missed this window while stunned/silenced: skip cleanly to the next beat without strumming off-beat!
		largo_mem.last_beat_idx = beat_idx
		return false
	end

	local near_ahp = largo_mem.heal_need(hero, elixir)
	local min_hp = math.min(ctx.hp or 1, near_ahp)
	local hx, hy = origin(hero)
	local close_press = largo_mem.last_close_press == true
	if ctx.units and #ctx.units > 0 then
		close_press = false
		for _, u in ipairs(ctx.units) do
			if dist(hx, hy, u.x, u.y) <= 360 then close_press = true; break end
		end
	end
	local want_kite = ctx.kiting == true or largo_mem.last_kiting == true
	local need_speed_buff = hustle ~= nil and not largo_has_buff(hero, {"hotfeet", "hustle", "speed_song", "double_time"})
	local last_kind = largo_mem.last_song_kind
	local hstreak = largo_mem.heal_streak or 0
	local pref
	if min_hp < 0.46 then
		-- Critical HP in heal range: focus Island Elixir, weaving 1 buff beat after 3 consecutive heals when >= 30% HP
		if hstreak >= 3 and min_hp >= 0.30 then
			pref = (want_kite or close_press) and {hustle, blitz, elixir} or {blitz, hustle, elixir}
		else
			pref = {elixir, hustle, blitz}
		end
	elseif min_hp < 0.76 then
		-- Moderate team damage: NEVER get stuck on Heal! Alternate Island Elixir with Bullbelly Blitz / Hotfeet Hustle
		-- so the party keeps BOTH healing AND spell amp / movement speed rolling!
		if last_kind == "elixir" then
			if want_kite or close_press or need_speed_buff then
				pref = {hustle, blitz, elixir}
			else
				pref = {blitz, hustle, elixir}
			end
		else
			pref = {elixir, blitz, hustle}
		end
	elseif want_kite or (ctx.hp < 0.66 and close_press) then
		if last_kind == "hustle" and not close_press then
			pref = {blitz, hustle, elixir}
		else
			pref = {hustle, blitz, elixir}
		end
	elseif need_speed_buff and last_kind ~= "hustle" and (beat_idx % 3 == 2) then
		pref = {hustle, blitz, elixir}
	else
		pref = {blitz, hustle, elixir}
	end
	local note = nil
	for index=1,3 do
		local s=pref[index]
		if largo_note_ready(hero, s) then note = s; break end
	end
	if not note then
		if (largo_mem.noready_logs or 0) < 3 then
			largo_mem.noready_logs = (largo_mem.noready_logs or 0) + 1
			largo_dump_song_diag(hero, ult, blitz, hustle, elixir, t, rmod)
			largo_log("нет готовой ноты на бите #%d (mana=%.0f)", beat_idx, NPC.GetMana(hero) or 0)
		end
		return false
	end

	largo_mem.last_groovin_stacks, largo_mem.last_groovin_die, largo_mem.last_groovin_app = largo_groovin_state(hero)
	largo_mem.last_note_name = Ability.GetName(note) or "?"
	local note_kind = (note == elixir and "elixir") or (note == hustle and "hustle") or "blitz"
	largo_mem.last_song_kind = note_kind
	largo_mem.heal_streak = (note_kind == "elixir") and (hstreak + 1) or 0
	local function cast_song_ab(ab)
		local flags = Ability.GetBehavior(ab, false) or Ability.GetBehavior(ab, true) or 0
		-- Pass push=false for instant no-target songs so OnPrepareUnitOrders hooks never drop beat inputs!
		-- Check B_NO_TARGET FIRST so AoE no-target songs like largo_song_good_vibrations always fire via CastNoTarget!
		if has(flags, B_NO_TARGET) then
			Ability.CastNoTarget(ab, false, false, true, ctx.tag)
		elseif has(flags, B_POINT) then
			Ability.CastPosition(ab, Vector(hx, hy, Entity.GetAbsOrigin(hero).z), false, false, true, ctx.tag)
		elseif has(flags, B_UNIT) then
			Ability.CastTarget(ab, hero, false, false, true, ctx.tag)
		else
			Ability.CastNoTarget(ab, false, false, true, ctx.tag)
		end
		mark(ab)
	end
	cast_song_ab(note)
	-- Aghanim's Scepter lets Largo strum TWO different songs on the exact same beat!
	local has_scepter = (NPC.HasScepter and NPC.HasScepter(hero))
		or NPC.HasModifier(hero, "modifier_item_ultimate_scepter_consumed")
	if has_scepter then
		for index=1,3 do
			local s2=pref[index]
			if s2 and s2 ~= note and largo_note_ready(hero, s2) then
				cast_song_ab(s2)
				break
			end
		end
	end
	largo_mem.last_beat_idx = beat_idx
	largo_mem.last_strum_at = t
	largo_mem.check_hit_at = t + math.min(0.38, beat * 0.45)
	return true
end

---@return string|false|nil action, number? castPoint
function fight.largo_step(hero, ctx)
	local ult, blitz, hustle, elixir, frog, lick, croak = largo_kit(hero)
	if not ult and not frog and not lick and not croak then return nil end
	local t = GameRules.GetGameTime()
	if (largo_mem.last_seen or 0) > t + 30 then
		largo_mem.next_beat, largo_mem.on, largo_mem.leave_at, largo_mem.diag = 0, false, nil, false
		largo_mem.toggled_on_at, largo_mem.last_toggle, largo_mem.song_since = 0, 0, nil
		largo_mem.ult_mode, largo_mem.pending_toggle = nil, nil
		largo_mem.beat_t0, largo_mem.last_beat_idx, largo_mem.last_prev_tick, largo_mem.last_strum_at, largo_mem.using_pt = nil, 0, 0, 0, false
		largo_mem.phase_off, largo_mem.phase_locked, largo_mem.phase_seq_idx = -0.05, false, 1
		largo_mem.check_hit_at, largo_mem.miss_streak = 0, 0
		largo_mem.last_song_kind, largo_mem.heal_streak = nil, 0
	end
	largo_mem.last_seen = t

	local in_song = largo_is_singing(hero, ult, blitz, hustle, elixir, t)
	-- Verify whether our last ult toggle/cast actually switched Rhapsody; if not, flip mode (toggle <-> cast)!
	if largo_mem.pending_toggle and (t - largo_mem.pending_toggle.at) >= 0.45 then
		if in_song ~= largo_mem.pending_toggle.want then
			largo_mem.ult_mode = (largo_mem.pending_toggle.mode == "toggle") and "cast" or "toggle"
			local ok_ts, tv = pcall(Ability.GetToggleState, ult)
			largo_log("переключили режим ульта -> %s (ab=%s fl=%s ts=%s want=%s in=%s)",
				largo_mem.ult_mode, tostring(largo_mem.pending_toggle.name),
				tostring(largo_mem.pending_toggle.uflags), tostring(ok_ts and tv or "?"),
				tostring(largo_mem.pending_toggle.want), tostring(in_song))
		end
		largo_mem.pending_toggle = nil
	end
	local server_singing = performing(ult,blitz,hustle,elixir)
	if server_singing and not largo_mem.on then
		largo_mem.song_since = t
		local rmod = largo_rhapsody_mod(hero, t)
		largo_mem.beat_t0 = (rmod and Modifier.GetCreationTime(rmod)) or t
		largo_mem.last_beat_idx = 0
		largo_mem.last_prev_tick = 0
		largo_mem.using_pt = false
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
		largo_mem.last_song_kind = nil
		largo_mem.heal_streak = 0
		largo_dump_song_diag(hero, ult, blitz, hustle, elixir, t, rmod)
	elseif not in_song then
		largo_mem.song_since = nil
		largo_mem.leave_at = nil
		largo_mem.beat_t0 = nil
		largo_mem.last_beat_idx = 0
		largo_mem.last_prev_tick = 0
		largo_mem.using_pt = false
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
		largo_mem.last_song_kind = nil
		largo_mem.heal_streak = 0
	end
	largo_mem.on = server_singing

	local bossish, heavy = false, 0
	local hx, hy = origin(hero)
	local close_p = false
	for _, u in ipairs(ctx.units) do
		local d=dist(hx,hy,u.x,u.y)
		if d<=fight.engage_radius.largo then
			if u.big or u.hero then bossish=true
			elseif (u.hits_to_kill or 99)>1.4 then heavy=heavy+1 end
		end
		if d<=360 then close_p=true end
	end
	largo_mem.last_kiting = ctx.kiting == true
	largo_mem.last_close_press = close_p
	largo_mem.in_fight_until = (#ctx.units > 0) and (t + 2.0) or largo_mem.in_fight_until
	local ahp = largo_mem.heal_need(hero, elixir)
	local hurt_team = ctx.hp < 0.76 or ahp < 0.76
	local urgent_heal = ctx.hp < 0.55 or ahp < 0.55
	local has_songs = (blitz or hustle or elixir) ~= nil
	local silenced = NPC.HasState(hero, SILENCED)
	local cr_bonus = NPC.GetCastRangeBonus(hero) or 0
	local TEAM_FRIEND = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_FRIENDLY
	local TEAM_ENEMY = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_ENEMY
	local TEAM_BOTH = Enum.TargetTeam.DOTA_UNIT_TARGET_TEAM_BOTH

	local function spell_range(ab, fallback)
		local r = (Ability.GetCastRange(ab) or 0)
		if r <= 0 then return fallback or 900 end
		return r + cr_bonus
	end

	local function best_enemy_for(ab, fallback_r)
		local rng = spell_range(ab, fallback_r)
		local best_u, best_w = nil, -1
		for _, u in ipairs(ctx.units) do
			if not u.immune and u.visible ~= false then
				local d = dist(hx, hy, u.x, u.y)
				if d <= rng + (u.hull or 24) + 25 then
					local w = (u.weight or 1) + (u.hero and 20 or u.big and 10 or 0) - d * 0.001
					if ctx.focus and u.npc == ctx.focus.npc then w = w + 1.5 end
					if w > best_w then best_u, best_w = u, w end
				end
			end
		end
		return best_u
	end

	local function has_croak_buff(unit)
		for _, m in ipairs(NPC.GetModifiers(unit) or {}) do
			local mn = (Modifier.GetName(m) or ""):lower()
			if mn:find("croak", 1, true) then return true end
		end
		return false
	end

	if not in_song then
		-- 1) ALWAYS unload basic skills (Croak of Genius -> Frogstomp -> Catchy Lick) BEFORE entering Rhapsody!
		--    Return "basic" + cast_point so fight_step holds long enough for the cast animation to finish!
		if not ctx.dodge_only and not silenced and #ctx.units > 0 and not (urgent_heal and has_songs and ult and ready(hero, ult) and fight.cast_window(ult, ctx)) then
			-- 1a) Croak of Genius: friendly buff (mana cost reduction + bonus spell echo damage) or enemy cast if reworked
			if croak and ready(hero, croak) and fight.cast_window(croak, ctx) then
				local cflags = Ability.GetBehavior(croak, false) or Ability.GetBehavior(croak, true) or 0
				local cteam = Ability.GetTargetTeam(croak, false) or Ability.GetTargetTeam(croak, true) or 0
				local cp = Ability.GetCastPoint(croak, false) or Ability.GetCastPoint(croak, true) or 0.2
				local c_enemy_only = has(cteam, TEAM_ENEMY_BIT) and not has(cteam, TEAM_FRIEND)
				if has(cflags, B_NO_TARGET) then
					Ability.CastNoTarget(croak, false, ctx.push == true, true, ctx.tag)
					mark(croak)
					return "basic", cp
				elseif has(cflags, B_UNIT) and not c_enemy_only then
					local rng = spell_range(croak, 800)
					local ally_tgt = nil
					if not has_croak_buff(hero) then
						ally_tgt = hero
					else
						local team = Entity.GetTeamNum(hero)
						local best_ad = math.huge
						for _, a in ipairs(Heroes.InRadius(Entity.GetAbsOrigin(hero), rng + 40, team, Enum.TeamType.TEAM_FRIEND, true, true) or {}) do
							if a ~= hero and Entity.IsAlive(a) and not NPC.IsIllusion(a) and not has_croak_buff(a) then
								local ax, ay = origin(a)
								local ad = dist(hx, hy, ax, ay)
								if ad < best_ad then ally_tgt, best_ad = a, ad end
							end
						end
					end
					if ally_tgt then
						if not cast_route_ok(ctx.tag, croak, Entity.GetAbsOrigin(ally_tgt)) then return false end
						Ability.CastTarget(croak, ally_tgt, false, ctx.push == true, true, ctx.tag)
						mark(croak)
						return "basic", cp
					end
				elseif has(cflags, B_UNIT) and c_enemy_only then
					local et = best_enemy_for(croak, 900)
					if et then
						if not cast_route_ok(ctx.tag, croak, Entity.GetAbsOrigin(et.npc)) then return false end
						Ability.CastTarget(croak, et.npc, false, ctx.push == true, true, ctx.tag)
						mark(croak)
						return "basic", cp
					end
				elseif has(cflags, B_POINT) then
					local et = best_enemy_for(croak, 900)
					if et then
						if not cast_point(croak, et.x, et.y, ctx) then return false end
						return "basic", cp
					end
				end
			end

			-- 1b) Frogstomp: primary AoE clear + mini-stun zone
			if frog and ready(hero, frog) and fight.cast_window(frog, ctx) then
				local fflags = Ability.GetBehavior(frog, false) or Ability.GetBehavior(frog, true) or 0
				local cp = Ability.GetCastPoint(frog, false) or Ability.GetCastPoint(frog, true) or 0.25
				local radius = special(frog, RADIUS_KEYS) or 0
				if radius <= 0 then radius = 260 end
				if has(fflags, B_POINT) then
					local range = spell_range(frog, 950)
					local bx, by, score, hits = fight.best_circle(hx, hy, ctx.units, radius, range, cp, ctx.focus)
					if bx and hits >= 1 then
						if not cast_point(frog, bx, by, ctx) then return false end
						return "basic", cp
					end
				elseif has(fflags, B_NO_TARGET) then
					local near_f = 0
					for _, u in ipairs(ctx.units) do
						if not u.immune and dist(hx, hy, u.x + (u.vx or 0)*cp, u.y + (u.vy or 0)*cp) <= radius + (u.hull or 24)*0.5 then
							near_f = near_f + 1
						end
					end
					if near_f >= 1 then
						Ability.CastNoTarget(frog, false, ctx.push == true, true, ctx.tag)
						mark(frog)
						return "basic", cp
					end
				elseif has(fflags, B_UNIT) then
					local ft = best_enemy_for(frog, 950)
					if ft then
						if not cast_route_ok(ctx.tag, frog, Entity.GetAbsOrigin(ft.npc)) then return false end
						Ability.CastTarget(frog, ft.npc, false, ctx.push == true, true, ctx.tag)
						mark(frog)
						return "basic", cp
					end
				end
			end

			-- 1c) Catchy Lick: long-range rune lick (RUNE_TARGET!) -> Bottomless Gullet finisher -> best in-range enemy
			if lick and ready(hero, lick) and fight.cast_window(lick, ctx) then
				local lflags = Ability.GetBehavior(lick, false) or Ability.GetBehavior(lick, true) or 0
				local cp = Ability.GetCastPoint(lick, false) or Ability.GetCastPoint(lick, true) or 0.25
				local lrng = spell_range(lick, 750)
				if has(lflags, B_UNIT) and Runes and Runes.GetAll then
					local ok_r, rlist = pcall(Runes.GetAll)
					if ok_r and type(rlist) == "table" then
						for _, r in pairs(rlist) do
							if r and Entity.IsEntity(r) and not Entity.IsDormant(r) then
								local ro = Entity.GetAbsOrigin(r)
								if ro and dist(hx, hy, ro.x, ro.y) <= lrng then
									if not cast_route_ok(ctx.tag, lick, Entity.GetAbsOrigin(r)) then return false end
									-- Only some event builds accept a rune as a spell target.
									local ok_cast, accepted = pcall(Ability.CastTarget, lick, r, false, ctx.push == true, true, ctx.tag)
									if ok_cast and accepted ~= false then
										mark(lick)
										return "basic", cp
									end
								end
							end
						end
					end
				end
				local lt = nil
				if NPC.HasModifier(hero, "modifier_item_dark_carnival_relic_bottomless_gullet") then
					local low_hp = 520
					for _, u in ipairs(ctx.units) do
						if not u.immune and dist(hx, hy, u.x, u.y) <= lrng + 40 and (u.hp or 9999) <= low_hp then
							low_hp, lt = u.hp, u
						end
					end
				end
				lt = lt or best_enemy_for(lick, 750)
				if lt then
					if has(lflags, B_UNIT) then
						if not cast_route_ok(ctx.tag, lick, Entity.GetAbsOrigin(lt.npc)) then return false end
						Ability.CastTarget(lick, lt.npc, false, ctx.push == true, true, ctx.tag)
					elseif has(lflags, B_POINT) then
						if not cast_point(lick, lt.x, lt.y, ctx) then return false end
					else
						Ability.CastNoTarget(lick, false, ctx.push == true, true, ctx.tag)
					end
					mark(lick)
					return "basic", cp
				end
			end
		end

		-- 2) Enter Amphibian Rhapsody after basic skills are on cooldown (or immediately for urgent team healing!)
		local want_song = ((not ctx.dodge_only and (bossish or hurt_team or (#ctx.units >= 3 and heavy >= 2)))
			or (ctx.dodge_only and urgent_heal)) and ctx.mana >= 0.15
		if want_song and not ctx.physical_only and has_songs and ult and Ability.GetLevel(ult) > 0 and ready(hero, ult) and fight.cast_window(ult, ctx)
			and (t - (largo_mem.last_toggle or 0)) >= 1.8 then
			if not largo_switch_ult(hero, ult, ctx.push, ctx.tag, true, t) then return nil end
			-- Do NOT prematurely lock largo_mem.on / beat_t0 before the server actually enters Rhapsody:
			-- let frame-accurate largo_beat_tick capture the exact server activation tick & modifier CreationTime!
			largo_mem.toggled_on_at = t
			largo_mem.leave_at = nil
			largo_log("врубили ноты [r5] (boss=%s hp=%.2f ahp=%.2f)", tostring(bossish), ctx.hp, ahp)
			return "song"
		end
		return nil
	end

	-- Inside Amphibian Rhapsody: check if we should exit song mode (turning a toggle OFF costs 0 mana!)
	local can_toggle_off = ult and Ability.GetLevel(ult) > 0 and not silenced
		and (Ability.IsHidden(ult) or (Ability.GetCooldown(ult) or 0) <= 0) and (t - (largo_mem.last_toggle or 0)) >= 1.8
	if not ctx.physical_only and #ctx.units == 0 and ctx.hp > 0.76 and ahp > 0.76 then
		largo_mem.leave_at = largo_mem.leave_at or t
		if t - largo_mem.leave_at >= 1.2 and can_toggle_off then
			if not largo_switch_ult(hero, ult, ctx.push, ctx.tag, false, t) then return "songmode" end
			largo_mem.toggled_on_at = 0
			largo_mem.leave_at = nil
			largo_mem.check_hit_at = 0
			largo_mem.miss_streak = 0
			largo_log("ноты выключены (бой закончен)")
			return "song"
		end
		return "songmode"
	end
	largo_mem.leave_at = nil

	-- Wait for server confirmation if we just sent toggle-ON this tick (never strum while song slots are still hidden!)
	if not server_singing then
		return "songmode"
	end

	-- Strum on the exact phase-locked server beat FIRST so we never cut a beat short when cycling out!
	if largo_strum_on_beat(hero, ult, blitz, hustle, elixir, ctx, t) then
		return "song"
	end

	-- Exit Rhapsody if out of mana, or after >= 12.0s when team is healthy AND Frogstomp/Croak are back off cooldown
	-- AND we just played a beat (clean window > 0.25s before next beat, never right before a note!)
	local basic_back = ((frog and Ability.GetLevel(frog) > 0 and (Ability.GetCooldown(frog) or 99) <= 0.1)
		or (croak and Ability.GetLevel(croak) > 0 and (Ability.GetCooldown(croak) or 99) <= 0.1 and frog and (Ability.GetCooldown(frog) or 99) <= 1.5))
	local since_strum = t - (largo_mem.last_strum_at or 0)
	local clean_exit_win = (since_strum >= 0.08 and since_strum <= 0.45) or since_strum > 2.5
	local cycle_out = basic_back and #ctx.units > 0 and not urgent_heal and clean_exit_win
		and (t - (largo_mem.song_since or t)) >= 12.0 and ctx.mana >= 0.22
	local physical=ctx.physical_only==true
	for _,u in ipairs(ctx.units) do
		if u.prio_destroy or u.attack_only then physical=true; break end
	end
	local finish_creep=#ctx.units==1 and not bossish and not hurt_team and clean_exit_win
		and t-(largo_mem.song_since or t)>=2.0
	local need_attack=not ctx.dodge_only and not urgent_heal and not silenced and (physical or finish_creep)
	if can_toggle_off and (ctx.mana < 0.08 or cycle_out or need_attack) then
		if not largo_switch_ult(hero, ult, ctx.push, ctx.tag, false, t) then return "songmode" end
		largo_mem.toggled_on_at = 0
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
		largo_log(ctx.mana < 0.08 and "ноты выключены (мало маны)" or (need_attack and "выход из нот для атаки" or "выход из нот под Frogstomp/Croak"))
		return "song"
	end
	return "songmode"
end

-- Frame-accurate rhythm beat strummer (called directly from OnUpdate before the 0.1s think throttle!)
function fight.largo_beat_tick(hero, tag, push)
	if not hero or not Entity.IsAlive(hero) then return false end
	local ult, blitz, hustle, elixir, frog, lick, croak = largo_kit(hero)
	if not ult or not (blitz or hustle or elixir) then return false end
	local t = GameRules.GetGameTime()
	if (largo_mem.last_seen or 0) > t + 30 then
		largo_mem.on, largo_mem.song_since, largo_mem.beat_t0, largo_mem.last_beat_idx = false, nil, nil, 0
		largo_mem.last_prev_tick, largo_mem.last_strum_at, largo_mem.check_hit_at, largo_mem.miss_streak, largo_mem.using_pt = 0, 0, 0, 0, false
		largo_mem.phase_off, largo_mem.phase_locked, largo_mem.phase_seq_idx, largo_mem.diag_song = -0.05, false, 1, false
	end
	-- Wait for REAL server Rhapsody activation (song slots unhidden or ult toggle ON) — never lock beat_t0 on optimistic toggled_on_at!
	local in_song = performing(ult,blitz,hustle,elixir)
	if in_song and not largo_mem.on then
		-- Frame-accurate capture (±16ms) of the exact moment Amphibian Rhapsody activates (manual or auto!)
		largo_mem.on = true
		largo_mem.song_since = t
		local rmod = largo_rhapsody_mod(hero, t)
		largo_mem.beat_t0 = (rmod and Modifier.GetCreationTime(rmod)) or t
		largo_mem.last_beat_idx = 0
		largo_mem.last_prev_tick = 0
		largo_mem.using_pt = false
		largo_mem.check_hit_at = 0
		largo_mem.miss_streak = 0
		largo_mem.last_song_kind = nil
		largo_mem.heal_streak = 0
		largo_dump_song_diag(hero, ult, blitz, hustle, elixir, t, rmod)
	elseif not in_song then
		if largo_mem.on then
			largo_mem.on, largo_mem.song_since, largo_mem.beat_t0, largo_mem.last_beat_idx = false, nil, nil, 0
			largo_mem.last_prev_tick, largo_mem.check_hit_at, largo_mem.miss_streak, largo_mem.using_pt = 0, 0, 0, false
			largo_mem.last_song_kind, largo_mem.heal_streak = nil, 0
		end
		return false
	end
	local in_fight = largo_mem.in_fight_until and t <= largo_mem.in_fight_until
	local units = {}
	if not in_fight then
		units = fight.enemies(hero, Entity.GetAbsOrigin(hero), 1100)
		if #units > 0 then
			largo_mem.in_fight_until = t + 2.0
			in_fight = true
		end
	end
	local ctx = fight.context(hero, units, nil, tag, push)
	local ahp = largo_mem.heal_need(hero, elixir)
	if not in_fight and ctx.hp >= 0.76 and ahp >= 0.76 then return false end
	return largo_strum_on_beat(hero, ult, blitz, hustle, elixir, ctx, t)
end

-- Out-of-combat maintenance for Largo: heal injured team if already singing, or cleanly exit Rhapsody between waves
function fight.largo_idle(hero, tag, push)
	local ult, blitz, hustle, elixir = largo_kit(hero)
	if not ult then return false end
	local t = GameRules.GetGameTime()
	if not largo_is_singing(hero, ult, blitz, hustle, elixir, t) then
		largo_mem.on = false
		return false
	end
	-- NEVER treat Largo as idle/out-of-combat when called from sustain() inside combat_step or while enemies are nearby!
	if largo_mem.in_fight_until and t <= largo_mem.in_fight_until then
		return false
	end
	if #fight.enemies(hero, Entity.GetAbsOrigin(hero), 1200) > 0 then
		largo_mem.in_fight_until = t + 2.0
		return false
	end
	local ctx = fight.context(hero, {}, nil, tag, push)
	return fight.largo_step(hero, ctx) == "song"
end
--#endregion
end
