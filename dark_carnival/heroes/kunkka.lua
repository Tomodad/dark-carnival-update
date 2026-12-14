return function(scope)
local fight, special, hb, origin = scope.fight, scope.special, scope.hb, scope.origin
local precious_ok = scope.precious_ok

local function value(ab,key,fallback)
	local n=special(ab,{key})
	return n>0 and n or fallback
end

-- Cache the live cone once per target selection. Cleave begins at the
-- attacked unit, not at Kunkka. Project both ends to the attack point.
function fight.tide_cone(hero,point)
	local ab=NPC.GetAbility(hero,"kunkka_tidebringer") or NPC.GetAbility(hero,"kunkka_tidebringer_dc")
	if not ab or Ability.GetLevel(ab)<1 or Ability.IsHidden(ab) or (Ability.GetCooldown(ab) or 0)>0 then return end
	local l=math.min(4,Ability.GetLevel(ab))
	return {delay=math.min(0.65,math.max(0,point or 0.3)),range=value(ab,"cleave_distance",525+125*l),
		first=value(ab,"cleave_starting_width",150),last=value(ab,"cleave_ending_width",450+50*l)}
end

function fight.cleave_score(cone,units,target,hx,hy)
	if not cone or target.attack_only or target.decoy or target.visible==false then return 0 end
	local t=cone.delay
	local x,y=target.x+(target.vx or 0)*t,target.y+(target.vy or 0)*t
	local dx,dy=x-hx,y-hy
	local len=math.sqrt(dx*dx+dy*dy)
	if len<1 then return 0 end
	dx,dy=dx/len,dy/len
	local count,major=0,0
	for _,u in ipairs(units) do
		if u~=target and u.visible~=false and not u.decoy and not u.attack_only and (u.hp or 1)>0 then
			local rx=u.x+(u.vx or 0)*t-x
			local ry=u.y+(u.vy or 0)*t-y
			local along=dx*rx+dy*ry
			if along>0 and along<=cone.range and math.abs(dx*ry-dy*rx)<=cone.first+(cone.last-cone.first)*along/cone.range then
				count=count+1
				if u.hero or u.big or fight.elite(u) then major=major+1 end
			end
		end
	end
	return count*7+major*8
end

local function torrent_delay(q)
	return (Ability.GetCastPoint(q,false) or 0.4)+value(q,"delay",1.6)
end

local function targets(ctx,dt,ship)
	local list={}
	for _,u in ipairs(ctx.units) do
		if not u.immune and not u.attack_only and not u.decoy and u.visible~=false and (u.hp or 1)>0 then
			local x,y=u.x+(u.vx or 0)*dt,u.y+(u.vy or 0)*dt
			-- A boss immune to control may keep moving through Torrent.
			local free=u.npc and NPC.HasModifier(u.npc,"modifier_absolute_no_cc")
			local gap=ship and math.max(0,ship.hit-GameRules.GetGameTime()-dt) or 0
			local ex,ey=x+(u.vx or 0)*gap,y+(u.vy or 0)*gap
			if not ship or ((x-ship.x)^2+(y-ship.y)^2<=ship.r^2 and
				(not free or (ex-ship.x)^2+(ey-ship.y)^2<=ship.r^2)) then
				list[#list+1]={x=x,y=y,vx=0,vy=0,hull=0,weight=u.weight or 1,unit=u}
			end
		end
	end
	return list
end

local function combo(hero,ctx,allow,hx,hy,tor)
	local now=GameRules.GetGameTime()
	local p=hb.ship
	if p and (p.hero~=hero or now<p.start or now>p.deadline or p.tor~=tor or p.tag~=ctx.tag) then
		hb.ship=nil
		p=nil
	end
	if p then
		if now<p.due then return false end
		-- An accepted order can still be interrupted during the cast point.
		if (Ability.GetCooldown(p.ab) or 0)<=0 then hb.ship=nil return false end
		if ctx.dodge_only or not hb.ready_ok(hero,tor,ctx) then return false end
		local near=targets(ctx,torrent_delay(tor),p)
		local x,y,_,hits=fight.best_circle(hx,hy,near,hb.radius(tor,250),hb.ab_range(hero,tor,1300),0,nil,true)
		if x and hits>0 and (x-p.x)^2+(y-p.y)^2<=p.r^2 then
			local ok,cp,inst=hb.cast_pos(tor,x,y,ctx)
			if ok then hb.ship=nil end
			return ok,cp,inst
		end
		return false
	end
	local ship=hb.find_ab(hero,{"kunkka_ghostship","kunkka_ghostship_dc"},allow)
	if not ship or not tor or ctx.kiting or ctx.exit_rush or ctx.dodge_pending or not precious_ok(ctx)
		or not hb.ready_ok(hero,ship,ctx) or not hb.ready_ok(hero,tor,ctx)
		or NPC.GetMana(hero)<(Ability.GetManaCost(ship) or 0)+(Ability.GetManaCost(tor) or 0) then return end
	local launch=Ability.GetCastPoint(ship,false) or 0.3
	local impact=launch+value(ship,"ghostship_distance",2000)/value(ship,"ghostship_speed",650)
	local stun=value(tor,"stun_duration",1.4)
	local lead=torrent_delay(tor)
	local wait=math.max(launch+0.12,impact-lead-stun*0.52)
	if wait+lead>impact-0.1 then return end
	local reach=math.min(hb.ab_range(hero,ship,1000),hb.ab_range(hero,tor,1300))
	local radius=math.min(hb.radius(tor,250),value(ship,"ghostship_width",450))
	local group=targets(ctx,wait+lead)
	local x,y,_,hits=fight.best_circle(hx,hy,group,radius,reach,0,nil,true)
	if not x or hits<1 then return end
	local r=value(ship,"ghostship_width",450)
	local good=0
	local important=false
	for _,v in ipairs(group) do
		local u=v.unit
		local gap=impact-wait-lead
		if (v.x-x)^2+(v.y-y)^2<=radius^2 and (not NPC.HasModifier(u.npc,"modifier_absolute_no_cc")
			or (v.x-x+(u.vx or 0)*gap)^2+(v.y-y+(u.vy or 0)*gap)^2<=r^2) then
			good=good+1
			important=important or u.big or u.hero or fight.elite(u)
		end
	end
	if good<3 and not important then return end
	local ok,cp,inst=hb.cast_pos(ship,x,y,ctx)
	if ok then
		hb.ship={hero=hero,tag=ctx.tag,ab=ship,tor=tor,start=now,due=now+wait,
			deadline=now+impact-lead-0.08,hit=now+impact,x=x,y=y,r=r}
	end
	return ok,cp,inst
end

function fight.ship_pending(hero,tag,window)
	local p=hb.ship
	if not p or p.hero~=hero or p.tag~=tag then return false end
	local t=GameRules.GetGameTime()
	return t>=p.start and t<=p.deadline and (not window or t+window>=p.due)
end

function hb.kunkka(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	local units = ctx.units

	local tor=hb.find_ab(hero,{"kunkka_torrent","kunkka_torrent_dc"},allow_fn)
	local fired,cp,instant=combo(hero,ctx,allow_fn,hx,hy,tor)
	if fired~=nil then return fired,cp,instant end

	-- Torrent Storm (Scepter AoE on big pack/boss)
	local ts = hb.find_ab(hero, {"kunkka_torrent_storm"}, allow_fn)
	if ts and hb.ready_ok(hero, ts, ctx) and precious_ok(ctx) then
		local x, y, sc, hits = fight.best_circle(hx, hy, units, 750, 1100, 0.5, ctx.focus)
		if x and (hits >= 4 or sc >= 3.8) then
			return hb.cast_pos(ts, x, y, ctx)
		end
	end

	-- Torrent (with Tiny Boat souvenir automatically sends a mini-Ghostship too!)
	if tor and hb.ready_ok(hero, tor, ctx) then
		local rng = hb.ab_range(hero, tor, 1300)
		local x, y, sc, hits = fight.best_circle(hx, hy, units,hb.radius(tor,250),rng,torrent_delay(tor),ctx.focus,false,2.4)
		if x and (hits >= 2 or sc >= 2.2 or ctx.mana >= 0.35) then
			return hb.cast_pos(tor, x, y, ctx)
		end
	end

	-- Tidal Wave (Shard knockback wave)
	local tw = hb.find_ab(hero, {"kunkka_tidal_wave"}, allow_fn)
	if tw and hb.ready_ok(hero, tw, ctx) then
		local x, y, sc, hits = fight.best_line(hx, hy, units, 550, 1100, 700, 0.2, ctx.focus)
		if x and (hits >= 2 or sc >= 2.4) then
			return hb.cast_pos(tw, x, y, ctx)
		end
	end

	-- X Marks the Spot (DC: NO_TARGET bonus MS + armor buff! With Sea Legs spawns Torrents every 300u walked!)
	local xm = hb.find_ab(hero, {"kunkka_x_marks_the_spot_dc"}, allow_fn)
	if xm and hb.ready_ok(hero, xm, ctx) then
		local sea = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sea_legs")
		if hb.enemies_in(units, hx, hy, 750) >= (sea and 1 or 2) or ctx.big or ctx.hp < 0.68 then
			return hb.cast_nt(xm, ctx)
		end
	end
	return false
end

hb.DISPATCH.axe              = hb.axe
hb.DISPATCH.legion_commander = hb.legion
hb.DISPATCH.mars             = hb.mars
hb.DISPATCH.dawnbreaker      = hb.dawnbreaker
hb.DISPATCH.spirit_breaker   = hb.spirit_breaker
hb.DISPATCH.kunkka           = hb.kunkka
--#endregion
end
