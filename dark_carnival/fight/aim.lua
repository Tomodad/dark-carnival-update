return function(scope)
local hb, dist, origin = scope.hb, scope.dist, scope.origin

-- Prefer a target that still needs a heal when the spell lands.
-- A strong dispel is worth using at full health if the upgrade is actually learned.
function hb.aid_target(hero,ctx,range,limit,dispel)
	local hx,hy=origin(hero)
	local team=Entity.GetTeamNum(hero)
	local best,rank,best_hp,cleanse
	local function consider(unit)
		if not Entity.IsAlive(unit) or Entity.IsDormant(unit) or Entity.GetTeamNum(unit)~=team
			or NPC.IsIllusion(unit) or NPC.HasState(unit,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME) then return end
		local x,y=origin(unit)
		if dist(hx,hy,x,y)>range then return end
		local hp=Entity.GetHealth(unit)/math.max(1,Entity.GetMaxHealth(unit))
		local m=Enum.ModifierState
		local cc=dispel and (NPC.IsStunned(unit) or NPC.HasState(unit,m.MODIFIER_STATE_HEXED)
			or (m.MODIFIER_STATE_ROOTED and NPC.HasState(unit,m.MODIFIER_STATE_ROOTED))
			or NPC.HasState(unit,m.MODIFIER_STATE_SILENCED))
		if hp>=limit and not cc then return end
		local pressure=hb.enemies_in(ctx.units,x,y,420)
		local score=(cc and 1 or 0)+(hp<0.25 and 1.5 or 0)+1-hp+math.min(pressure,3)*0.045
		if not rank or score>rank then best,rank,best_hp,cleanse=unit,score,hp,cc end
	end
	consider(hero)
	if not scope.fight.brawl then
		for _,ally in ipairs(scope.fight.heroes()) do if ally~=hero then consider(ally) end end
	end
	return best,best_hp,cleanse
end

-- Count predicted hits at the moment an effect starts. This also handles enemies
-- about to enter a field that takes time to form.
function hb.future_hits(units,x,y,radius,delay)
	local n,score=0,0
	for _,u in ipairs(units) do
		if u.visible~=false and not u.decoy and not u.attack_only then
			local dx,dy=u.x-x+(u.vx or 0)*delay,u.y-y+(u.vy or 0)*delay
			if dx*dx+dy*dy<=radius*radius then
				n,score=n+1,score+(u.weight or 1)
			end
		end
	end
	return n,score
end

-- Read the live special after upgrades, with a fallback for hidden values.
function hb.radius(ab,default)
	local r=scope.special(ab,{"radius","aoe_radius","damage_radius","leap_radius"})
	return r>=80 and r<=1600 and r or default
end

function hb.can_channel(ctx, clearance)
	if ctx.dodge_pending or ctx.dodge_only or ctx.kiting or ctx.trapped then return false end
	local x,y = origin(ctx.hero)
	if ctx.danger_fn and (ctx.danger_fn(x,y) or 0)>0.25 then return false end
	for _,u in ipairs(ctx.units) do
		if dist(x,y,u.x,u.y)<clearance or dist(x,y,u.x+(u.vx or 0)*0.45,u.y+(u.vy or 0)*0.45)<clearance then
			return false
		end
	end
	return true
end

-- Cache a placement only after the engine accepts it. A blocked order must not
-- create a phantom mine, Shrapnel zone or a follow-up at an unused position.
function hb.place(key,ab,x,y,ctx)
	local ok,cp,inst = hb.cast_pos(ab,x,y,ctx)
	if ok then
		hb[key.."_x"],hb[key.."_y"],hb[key.."_t"] = x,y,GameRules.GetGameTime()
	end
	return ok,cp,inst
end

function hb.line_hits(ctx, x, y, width, delay, speed)
	local hx,hy = origin(ctx.hero)
	local length = dist(hx,hy,x,y)
	if length < 1 then return 0 end
	local nx,ny = (x-hx)/length,(y-hy)/length
	local count, first, closest = 0,nil,math.huge
	for _,u in ipairs(ctx.units) do
		local dx,dy = u.x-hx,u.y-hy
		local lead = math.min(1.5,delay+math.max(0,dx*nx+dy*ny)/speed)
		dx,dy = dx+(u.vx or 0)*lead,dy+(u.vy or 0)*lead
		local along = dx*nx+dy*ny
		local radius = width+(u.hull or 0)*0.5
		if along > 0 and along <= length+radius and math.abs(dx*ny-dy*nx)<=radius then
			count = count+1
			if along < closest then first,closest = u,along end
		end
	end
	return count,first
end
end
