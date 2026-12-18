return function()
local I = {zones={}}
local next_scan, generation = 0,0

-- Infest on a player lasts up to three seconds but the host may be
-- released earlier. Use the actual modifier rather than a countdown.
local function active_host(unit)
	for _,mod in ipairs(NPC.GetModifiers(unit) or {}) do
		local name=(Modifier.GetName(mod) or ""):lower()
		if name:find("infest",1,true) and not name:find("cooldown",1,true)
			and not name:find("ready",1,true) and not name:find("intrinsic",1,true)
			and not name:find("immunity",1,true) and not name:find("counter",1,true) then
			return true
		end
	end
	return false
end

function I.dirty()
	next_scan=0
end

function I.reset()
	next_scan,I.zones=0,{}
end

-- A healthy player avoids each host. When we are the host, every other
-- teammate is an exclusion zone, even if they stand on opposite sides.
function I.scan(active,hero,t,shared)
	if t<next_scan and next_scan-t<=0.25 then return end
	local stage=tostring(shared.run_stage or "")
	local boss=tostring(shared.boss_active_name or "")
	local encounter=stage:find("life_stealer",1,true) or boss:find("life_stealer",1,true)
	local mine=active_host(hero)
	local team=Entity.GetTeamNum(hero)
	generation=generation+1
	local zones=I.zones
	local seen=false
	for _,mate in ipairs(Heroes.GetAll() or {}) do
		if mate~=hero and Entity.IsEntity(mate) and Entity.IsAlive(mate)
			and not Entity.IsDormant(mate) and Entity.GetTeamNum(mate)==team and not NPC.IsIllusion(mate)
			and not NPC.HasState(mate,Enum.ModifierState.MODIFIER_STATE_OUT_OF_GAME)
			and (mine or active_host(mate)) then
			local p=Entity.GetAbsOrigin(mate)
			local id="infest_party:"..Entity.GetIndex(mate)
			local z=zones[id] or {id=id,layer="cast",sh="zone",t=3,guarded=true,
				infest=true,cc=true,bkb=true,ability_name="dark_carnival_life_stealer_automaton_infest"}
			-- 450 explosion radius + 50 margin. The solver adds our hull.
			z.x,z.y,z.z,z.r=p.x,p.y,p.z or 0,500
			z.src_ent,z.t0,z.t_exp=mate,t,t+0.35
			z.self_host,z.generation=mine,generation
			z.label=mine and "ls_infest_self" or "ls_infest_ally"
			z.dt,z.dmax=mine and "none" or "magic",mine and 0 or 750
			zones[id],active[id],seen=z,z,true
		end
	end
	for id,z in pairs(zones) do
		if z.generation~=generation then active[id],zones[id]=nil,nil end
	end
	next_scan=t+((mine or seen or encounter) and 0.045 or 0.24)
end

-- Intersect a candidate ray with all overlapping exclusion circles.
-- Walk far enough to clear the last one, not only the nearest ally.
function I.exits(add,x,y,hull,cosines,sines)
	for i=1,#cosines do
		local dx,dy=cosines[i],sines[i]
		local leave=0
		for _,z in pairs(I.zones) do
			local rx,ry=x-z.x,y-z.y
			local r=z.r+hull+32
			local c=rx*rx+ry*ry-r*r
			if c<0 then
				local dot=rx*dx+ry*dy
				leave=math.max(leave,math.sqrt(dot*dot-c)-dot)
			end
		end
		if leave>0 and leave<=1050 then
			add(x+dx*leave,y+dy*leave,600)
		end
	end
end

return I
end
