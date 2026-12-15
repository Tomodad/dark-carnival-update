return function(scope)
local hb, origin, precious_ok, fight = scope.hb, scope.origin, scope.precious_ok, scope.fight
local dist, fighting_range, special = scope.dist, scope.fighting_range, scope.special

-- =============================================================================
-- SNAPFIRE: Lil' Shredder (boss armor shred!) -> Scatterblast ->
--           Safe Firesnap Cookie (+ Sugarsnaps!) -> Safe Mortimer Kisses (+ Autocannon!)
-- =============================================================================
-- Aim between targets as well as at them. Each predicted hit contributes
-- an angular interval. An overlap is maximal at one of its boundaries.
local function available(u)
	local n=u.npc
	return n and u.visible~=false and not (u.decoy or u.immune or u.attack_only or u.prio_destroy)
		and Entity.IsEntity(n) and Entity.IsAlive(n) and not Entity.IsDormant(n)
		and Entity.GetHealth(n)>0 and not NPC.HasState(n,Enum.ModifierState.MODIFIER_STATE_INVULNERABLE)
end

local function scatter_direction(hero,blast,ctx,hx,hy,units)
    local range=hb.ab_range(hero,blast,800)
    local function value(name,default)
        local n=special(blast,{name})
        return n and n>0 and n or default
    end
    local narrow,wide=value("blast_width_initial",100),value("blast_width_end",300)
    local speed,near=value("blast_speed",3000),value("point_blank_range",450)
    local delay=Ability.GetCastPoint(blast,false) or 0.2
    local targets={}
    for _,u in ipairs(units) do
        if (u.hp or 1)>0 then
            local x,y=u.x-hx,u.y-hy
            local t=delay+math.sqrt(x*x+y*y)/speed
            x,y=x+(u.vx or 0)*t,y+(u.vy or 0)*t
            local d=math.sqrt(x*x+y*y)
            if d>0 and d<=range then
                local width=narrow+(wide-narrow)*d/range
                local elite=fight.elite(u)
                local angle=math.atan(y,x)
                local half=math.atan(width/d)
                targets[#targets+1]={a=angle,half=half,elite=elite,
                    weight=1+(elite and 2 or 0)+(d<=near and 0.6 or 0)+(ctx.focus and u.npc==ctx.focus.npc and 0.2 or 0)}
            end
        end
    end
    local best,n,score=nil,0,0
    local function aim(a)
        local hits,total,priority=0,0,false
        for _,p in ipairs(targets) do
            local delta=math.abs((p.a-a+math.pi)%(2*math.pi)-math.pi)
            if delta<=p.half+1e-6 then
                hits,total=hits+1,total+p.weight-0.18*delta/p.half
                priority=priority or p.elite
            end
        end
        if (hits>=2 or priority) and (hits>n or (hits==n and total>score)) then
            best,n,score=a,hits,total
        end
    end
    for _,p in ipairs(targets) do
        aim(p.a)
        aim(p.a-p.half)
        aim(p.a+p.half)
    end
    if best then return hx+math.cos(best)*(range-1),hy+math.sin(best)*(range-1) end
end

-- Revalidate cached contacts before casting and between salvos.
function fight.kisses_aim(hero,units,ult,active)
	local hx,hy=origin(hero)
	local range=hb.ab_range(hero,ult,2400)
	local radius=special(ult,{"impact_radius","radius"})
	if not radius or radius<=0 then radius=300 end
	local attack=math.max(1,(NPC.GetMinDamage(hero) or 0)+(NPC.GetBonusDamage(hero) or 0))
	local pack,boss={},nil
	for _,u in ipairs(units) do
		local n=u.npc
		if available(u) then
			local hp=math.min(u.hp or math.huge,Entity.GetHealth(n))
			local x,y=origin(n)
			local d=dist(hx,hy,x,y)
			local lead=math.min(1.05,0.35+d/2600)
			x,y=x+(u.vx or 0)*lead,y+(u.vy or 0)*lead
			local ahead=dist(hx,hy,x,y)
			if hp>(active and 0 or attack) and d>=620 and ahead>=620 and ahead<=range then
				local p={x=x,y=y,vx=0,vy=0,hull=u.hull or 24,weight=u.weight or 1}
				pack[#pack+1]=p
				if u.big and hp>attack*4 and (scope.is_dc_boss_name(u.name or "") or NPC.IsBoss(n)) then boss=p end
			end
		end
	end
	local minimum=active and 2 or 5
	if #pack>=minimum then
		local x,y,_,hits=fight.best_circle(hx,hy,pack,radius,range,0,nil,true)
		if x and hits>=minimum and dist(hx,hy,x,y)>=620 then return x,y end
	end
	if boss then return boss.x,boss.y end
end

function hb.snapfire(hero, ctx, allow_fn)
	local hx, hy = origin(hero)
	-- A dodge can outlive the snapshot used to select the pack.
	local units = {}
	for _,u in ipairs(ctx.units) do
		if available(u) then
			local x,y=origin(u.npc)
			local live=u
			if x~=u.x or y~=u.y then
				live={}
				for k,v in pairs(u) do live[k]=v end
				live.x,live.y,live.hp=x,y,Entity.GetHealth(u.npc)
				if (x-u.x)^2+(y-u.y)^2>250^2 then live.vx,live.vy=0,0 end
			end
			units[#units+1]=live
		end
	end
	if #units==0 then return false end

	-- 1) Lil' Shredder (shreds boss armor + huge Spread Shooter AoE!)
	local shred = hb.find_ab(hero, {"snapfire_lil_shredder"}, allow_fn)
	if shred and hb.ready_ok(hero, shred, ctx) then
		if not ctx.kiting and not ctx.snap_volley and hb.enemies_in(units, hx, hy, fighting_range(ctx)-(ctx.snap_shot and 0 or 100)) >= 1 then
			return hb.cast_nt(shred, ctx)
		end
	end

	-- 2) Scatterblast
	if ctx.snap_shot or ctx.snap_volley or NPC.HasModifier(hero,"modifier_snapfire_lil_shredder_buff")
		or NPC.HasModifier(hero,"modifier_snapfire_lil_shredder_buff_dc") then return false end
	local blast = hb.find_ab(hero, {"snapfire_scatterblast","snapfire_scatterblast_dc"}, allow_fn)
	if blast and hb.ready_ok(hero, blast, ctx) then
		local x,y=scatter_direction(hero,blast,ctx,hx,hy,units)
		if x then
			return hb.cast_pos(blast, x, y, ctx)
		end
	end

	-- 3) Firesnap Cookie
	local cook = hb.find_ab(hero, {"snapfire_firesnap_cookie"}, allow_fn)
	if cook and hb.ready_ok(hero, cook, ctx) then
		local rng = hb.ab_range(hero, cook, 700)
		local sugar = hb.has_mod(hero, "modifier_item_dark_carnival_relic_sugarsnaps")
		if sugar and ctx.hp < 0.58 then
			local fx, fy = hb.hero_forward(hero)
			if fx and hb.enemies_in(units, hx + fx * 420, hy + fy * 420, 280) <= 1
				and fight.safe_dash(ctx,hx+fx*420,hy+fy*420,true) then
				return hb.cast_tgt(cook, hero, ctx)
			end
		end
		local ally = hb.best_ally(hero, rng, sugar and "hurt" or "frontline", units)
		if ally then
			local ax, ay = origin(ally)
			local fx,fy=hb.hero_forward(ally)
			local jump=scope.special(cook,{"jump_horizontal_distance","jump_distance"})
			if jump<=0 then jump=420 end
			if fx then
				local x,y=ax+fx*jump,ay+fy*jump
				local n,score=hb.future_hits(units,x,y,300,0.5)
				local healthy=Entity.GetHealth(ally)>=Entity.GetMaxHealth(ally)*0.45
				if healthy and (n>=2 or score>=2.8) and (not ctx.danger_fn or (ctx.danger_fn(x,y) or 0)<=0.25) then
					return hb.cast_tgt(cook,ally,ctx)
				end
			end
		end
	end

	-- 4) Safe Mortimer Kisses (Autocannon souvenir fires rapid volleys -> eager on bosses too!)
	local ult = hb.find_ab(hero, {"snapfire_mortimer_kisses","snapfire_mortimer_kisses_dc"}, allow_fn)
	local autocan = hb.has_mod(hero, "modifier_item_dark_carnival_relic_autocannon")
	if not ctx.snap_in_range and ult and hb.ready_ok(hero, ult, ctx) and not ctx.kiting and ctx.hp >= 0.48 and (precious_ok(ctx) or autocan) then
		if hb.can_channel(ctx,460) then
			local x,y=fight.kisses_aim(hero,units,ult,false)
			if x then
				return hb.cast_pos(ult, x, y, ctx)
			end
		end
	end
	return false
end

hb.DISPATCH.snapfire = hb.snapfire
end
