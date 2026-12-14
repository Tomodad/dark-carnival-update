return function(scope)
local fight, hb, has, dist, origin = scope.fight, scope.hb, scope.has, scope.dist, scope.origin
local shapes = {enemy=scope.B_UNIT, ally=scope.B_UNIT, point=scope.B_POINT, self=scope.B_NO_TARGET, toggle=scope.B_TOGGLE}
local profiles = {}

-- Only take ownership of an ability when its runtime shape matches a known variant.
-- Unrecognised upgrades remain available to the ordinary caster.
local function matches(ab, kind)
	local flags = hb.ab_beh(ab)
	if not has(flags, shapes[kind]) then return false end
	if kind == "enemy" or kind == "ally" then
		local team = Ability.GetTargetTeam(ab) or 0
		return team == 0 or has(team,kind=="enemy" and scope.TEAM_ENEMY_BIT or scope.TEAM_FRIENDLY_BIT)
	end
	return true
end

function fight.profile_managed(ab, ctx)
	local list = profiles[ctx.hero_key]
	if not list then return false end
	local kind = list[(Ability.GetName(ab) or ""):gsub("_dc$","")]
	return kind and matches(ab,kind)
end

function hb.profile(key, skills, decide)
	local list = {}
	for suffix,kind in pairs(skills) do list[key.."_"..suffix] = kind end
	profiles[key] = list
	hb.DISPATCH[key] = function(hero, ctx, allow)
		local hx,hy = origin(hero)
		local function skill(suffix)
			local name = key.."_"..suffix
			for _,id in ipairs({name.."_dc",name}) do
				local ab = NPC.GetAbility(hero,id)
				if hb.valid_ab(ab) and matches(ab,list[name]) and hb.ready_ok(hero,ab,ctx)
					and (not allow or allow(ab) ~= false) then return ab end
			end
		end
		local function pick(ab, rng, bounce, physical)
			local reach = hb.ab_range(hero,ab,rng)
			return fight.best_unit(hx,hy,ctx.units,reach,bounce or 0,ctx.focus,not physical)
		end
		local function circle(ab, rng, radius, delay)
			local r = scope.special(ab,{"radius","aoe_radius"})
			if r < 100 or r > 1000 then r=radius end
			local cp = Ability.GetCastPoint(ab,false) or 0
			return fight.best_circle(hx,hy,ctx.units,r,hb.ab_range(hero,ab,rng),cp+(delay or 0),ctx.focus)
		end
		return decide(hero,ctx,skill,pick,circle,hx,hy)
	end
end

function hb.toggle(ab, wanted, ctx)
	if not ab or Ability.GetToggleState(ab)==wanted then return false end
	if Ability.Toggle(ab,false,ctx.push==true,true,ctx.tag)==false then return false end
	scope.mark(ab)
	ctx.cast_name = Ability.GetName(ab)
	return true,0,true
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
