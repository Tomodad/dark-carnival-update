return function(scope)
local side=scope.side
local function length(x,y) return math.sqrt(x*x+y*y) end
local function dot(x,y,u,v) return x*u+y*v end

-- Keep ownership local to a mounted round. Restore the user's setting on
-- pause, death, dismount, reload and exit, including when a tick fails.
local helper
function side.release_globe()
	if helper then
		local w=helper
		helper=nil
		pcall(w.Set,w,true)
	end
	local g=side.globe
	if g then g.pilot=nil end
end

local function take_control()
	if helper or not Menu or not Menu.Find then return true end
	for _,tab in ipairs({"Main",""}) do
		local ok,w=pcall(Menu.Find,"Miscellaneous","Other","Dark Carnival",tab,"Minigames Helpers","Rolling Globe Helper")
		if ok and w and w.Get and w.Set then
			if w:Get() then
				w:Set(false)
				if w:Get() then return false end
				helper=w
			end
			break
		end
	end
	return true
end

-- CP0 follows the falling object. Do not extrapolate horizontal drift from
-- the initial creation point or chase a prize after its landing window.
function side.sample_drop(r,p,t)
	local prev=r.sample
	if prev then
		local dt=t-prev.t
		if dt<0.035 then return end
		if dt<=0.55 then
			local vx,vy,vz=(p.x-prev.x)/dt,(p.y-prev.y)/dt,(prev.z-p.z)/dt
			if length(vx,vy)<1100 and vz>140 and vz<900 then
				r.vx,r.vy,r.fall=vx,vy,vz
			end
		end
	end
	r.sample={x=p.x,y=p.y,z=p.z,t=t}
end

local function field(hero,center,t)
	local risks,prizes={},{}
	local function risk(p,r,from,until_t)
		if p and length(p.x-center.x,p.y-center.y)<2200 then
			risks[#risks+1]={x=p.x,y=p.y,r=r,from=from,stop=until_t}
		end
	end
	for _,a in ipairs(scope.fight.heroes()) do
		if a~=hero and Entity.IsAlive(a) and not Entity.IsDormant(a)
			and Entity.GetTeamNum(a)==Entity.GetTeamNum(hero)
			and NPC.HasModifier(a,"modifier_dark_carnival_rolling_globe_on_ball") then
			risk(Entity.GetAbsOrigin(a),215,0,1.5)
		end
	end
	for _,h in pairs(side.hazards) do
		if h.expires>t then risk(h.pos,math.max(310,h.r or 0),0,h.expires-t) end
	end
	for id,r in pairs(side.rewards) do
		if r.is_globe_drop and r.expires>t and r.pos and r.kind then
			local eta=math.max(0,(r.pos.z-center.z-250)/(r.fall or 400)-(r.sample and t-r.sample.t or 0))
			local p=r.land_pos
			if not p or length(p.x-center.x,p.y-center.y)>1900 then
				p={x=r.pos.x+(r.vx or 0)*eta,y=r.pos.y+(r.vy or 0)*eta}
			end
			if r.kind=="bomb" then
				risk(p,355,math.max(0,eta-0.65),eta+1)
			elseif not r.bad and eta<2.1 and length(p.x-center.x,p.y-center.y)<810 then
				prizes[#prizes+1]={x=p.x,y=p.y,id=id,eta=eta,val=r.val}
			end
		end
	end
	return risks,prizes
end

-- Integrate 300 u/s steering and unit drag over a short horizon. Score
-- the entire arc so a safe destination cannot hide a bomb on the way.
local function plan(s,p,c,risks,prizes)
	local best,choice
	local function candidate(ax,ay)
		local x,y,vx,vy=p.x,p.y,s.vx,s.vy
		local score=8*(1-dot(ax,ay,s.ax,s.ay))
		local best_gain,target=0,nil
		for i=1,10 do
			local dt=i*0.15
			vx=vx+(300*ax+s.wx-vx)*0.15
			vy=vy+(300*ay+s.wy-vy)*0.15
			x,y=x+vx*0.15,y+vy*0.15
			local d=length(x-c.x,y-c.y)
			score=score+(d/530)^2+math.max(0,d-660)^2/1150
			for _,h in ipairs(risks) do
				if dt>=h.from and dt<=h.stop then
					local gap=h.r-length(x-h.x,y-h.y)
					if gap>0 then score=score+90+gap*1.6 end
				end
			end
			for _,r in ipairs(prizes) do
				if math.abs(dt-r.eta)<0.42 then
					local gap=length(x-r.x,y-r.y)
					local gain=r.val*(1-math.min(1,gap/340))+(gap<125 and 30 or 0)
					if r.id==s.target and gain>0 then gain=gain+22 end
					if gain>best_gain or (gain==best_gain and target and tostring(r.id)<tostring(target)) then
						best_gain,target=gain,r.id
					end
				end
			end
		end
		score=score-best_gain+length(vx,vy)/70
		if not best or score<best then best,choice=score,{x=ax,y=ay,target=target} end
	end
	candidate(0,0)
	for i=0,15 do
		local a=i*math.pi/8
		candidate(math.cos(a),math.sin(a))
	end
	return choice
end

local function can_dash(hero,s,p,c,t,risks)
	local sample=side.globe.drift
	if not sample or not sample.confirmed or sample.hero~=hero or t<sample.t or t-sample.t>=0.16 then return false end
	local f=Entity.GetRotation(hero):GetForward()
	local x,y=c.x-p.x,c.y-p.y
	local d=length(x,y)
	if d<470 or dot(f.x,f.y,x,y)<0.8*d or dot(f.x,f.y,sample.fx,sample.fy)<0.94
		or dot(s.vx,s.vy,x,y)>-70*d then return false end
	for i=1,10 do
		local dt=i*0.15
		local travel=780*(dt-1+math.exp(-dt))
		local px,py=p.x+f.x*travel,p.y+f.y*travel
		if length(px-c.x,py-c.y)>math.max(850,d) then return false end
		for _,h in ipairs(risks) do
			if dt>=h.from and dt<=h.stop and length(px-h.x,py-h.y)<h.r then return false end
		end
	end
	return true
end

function side.drive_globe(hero,t,dash)
	local g=side.globe
	local p=Entity.GetAbsOrigin(hero)
	local s=g.pilot
	if not s or t<s.t or t-s.t>0.6 or length(p.x-s.x,p.y-s.y)>600 then
		local center=g.center or scope.sready.find_room_origin(hero,"globe")
		if not center or length(center.x-p.x,center.y-p.y)>2200 then g.center=nil side.release_globe() return end
		g.center=center
		if not take_control() then return end
		s={t=t,x=p.x,y=p.y,vx=0,vy=0,wx=0,wy=0,ax=0,ay=0}
		g.pilot=s
	end
	local dt=t-s.t
	if dt<0.09 and s.started then return end
	if dt>0 then
		local vx,vy=(p.x-s.x)/dt,(p.y-s.y)/dt
		if length(vx,vy)<1150 then
			if s.started then
				local wx=(vx-s.vx)/dt+vx-300*s.ax
				local wy=(vy-s.vy)/dt+vy-300*s.ay
				local k=math.min(1,700/math.max(1,length(wx,wy)))
				s.wx,s.wy=s.wx*0.7+wx*k*0.3,s.wy*0.7+wy*k*0.3
			end
			s.vx,s.vy=vx,vy
		end
	end
	s.t,s.x,s.y,s.started=t,p.x,p.y,true
	if NPC.IsStunned(hero) or NPC.HasModifier(hero,"modifier_dark_carnival_rolling_globe_mad_dash")
		or NPC.HasModifier(hero,"modifier_dark_carnival_rolling_globe_catch_breath") then return end
	local risks,prizes=field(hero,g.center,t)
	if dash and t>=(s.dash_after or 0) and can_dash(hero,s,p,g.center,t,risks)
		and Ability.IsCastable(dash,NPC.GetMana(hero)) then
		if scope.order(Enum.UnitOrder.DOTA_UNIT_ORDER_CAST_NO_TARGET,nil,nil,dash,true) then
			s.dash_after=t+2.5
			return
		end
	end
	local a=plan(s,p,g.center,risks,prizes)
	local change=length(a.x-s.ax,a.y-s.ay)
	if s.sent and change<0.2 and t-s.sent<0.42 then return end
	local goal=Vector(p.x+370*a.x,p.y+370*a.y,p.z)
	if scope.order(Enum.UnitOrder.DOTA_UNIT_ORDER_MOVE_TO_POSITION,nil,goal,nil,true) then
		s.ax,s.ay,s.target,s.sent=a.x,a.y,a.target,t
	end
end
end
