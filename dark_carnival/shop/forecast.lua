return function(scope)
local B,ui,P,items=scope.B,scope.ui,scope.PAGES,scope.ITEM_DATA
local shared=scope.use("assets.dc_shared")
local cfg=scope.Config
local function tr(ru,en) return P.is_ru and ru or en end
local group=P.group(P.shop,"Build plan")
group:ForceLocalization(tr("План сборки","Build plan"))
local names={item_greater_crit="Daedalus",item_ultimate_scepter="Aghanim's Scepter",item_lesser_crit="Crystalys",item_assault="Assault Cuirass"}
local function title(id)
	return names[id] or (id:gsub("^item_",""):gsub("^dc_",""):gsub("_"," "):gsub("%f[%a]%a",string.upper))
end
local keys,choices,ids={},{},{}
for id,d in pairs(items) do
	if d.c and d.c>0 and not id:find("^item_recipe_") and not id:find("^item_dark_carnival_") then keys[#keys+1]=id end
end
table.sort(keys)
for _,id in ipairs(keys) do
	local text=title(id)
	if ids[text] then text=text.." (DC)" end
	ids[text]=id
	choices[#choices+1]={text,"panorama/images/items/"..id:sub(6).."_png.vtex_c",false}
end
local function toggle(id,label,value)
	local a=group:Find(id) or group:Switch(id,value)
	a:ForceLocalization(label)
	return a
end
ui.adaptive=toggle("Adaptive Build",tr("Адаптивная сборка","Adaptive build"),true)
ui.meta=toggle("Battlepass hero builds",tr("Мета Battlepass.ru","Battlepass.ru builds"),true)
ui.meta:ToolTip(tr("Автообновление сборок «Безумия» с GitHub. Смена плана по сувенирам и примочкам. Помятыш может предложить улучшение. Нужна адаптивная сборка.",
	"Insanity builds, updated from GitHub. Adapts to souvenirs and augments, including Crumpy's upgrades. Requires Adaptive build."))
ui.history=toggle("Local build history",tr("Личная статистика на ПК","Local build history"),true)
ui.history:ToolTip(tr("Учитываются только ваши завершённые матчи с подтверждённым результатом. Отключение останавливает запись и использование истории.","Only confirmed outcomes count. Disable to stop saving and using local history."))
local rows,last={},{}
for i=1,11 do
	local id="Build row "..i
	rows[i]=group:Find(id) or group:Label(id)
	rows[i]:Visible(false)
end
local function show(i,s,hint)
	s=s or nil
	if s==last[i] and not hint then return end
	last[i]=s
	rows[i]:Visible(s~=nil)
	if s then rows[i]:ForceLocalization(s);rows[i]:ToolTip(hint or s) end
end
local rules={}
local current
local function refresh()
	local h=scope.hero_key()
	if not B.offline_core[h] then h=h:gsub("_dc$","") end
	if current and current.hero==h then return current end
	if current then current.want:Visible(false);current.ban:Visible(false) end
	current=nil
	if not B.offline_core[h] then
		if last[1] then for i=1,#rows do show(i,nil) end end
		return
	end
	if not rules[h] then
		local function selector(id,ru,en)
			local k=id.." "..h
			local a=group:Find(k) or group:MultiSelect(k,choices,false)
			a:ForceLocalization(tr(ru,en).." · "..title(h))
			a:ToolTip(tr("Запрет сильнее приоритета. Бот сохраняет запас жизней и проверяет совместимость предметов.","Exclusions override priorities. Life reserves and item restrictions still apply."))
			a:SetCallback(function() if current then current.cache={} end;if B.release_shop then B.release_shop() end end)
			return a
		end
		rules[h]={hero=h,cache={},want=selector("Build targets","Обязательные","Required"),ban=selector("Build exclusions","Не покупать","Never buy")}
	end
	current=rules[h]
	current.want:Visible(true);current.ban:Visible(true)
	return current
end
local function checked(id,field)
	local a=current
	if not id or not a or not items[id] then return false end
	local cache=a.cache
	local key=field..id
	if cache[key]==nil then
		local text=title(id)
		if ids[text]~=id then text=text.." (DC)" end
		cache[key]=a[field]:Get(text)==true
	end
	return cache[key]
end
function B.excluded(id) return checked(id,"ban") end
local tricks=P.group(P.shop,"Shop tricks")
tricks:ForceLocalization(tr("Абузы","Shop tricks"))
local function option(id,ru,tip,en)
	local a=tricks:Find(id) or tricks:Switch(id,false)
	a:ForceLocalization(tr(ru,id))
	a:ToolTip(tr(tip,en))
	a:SetCallback(function()
		B._emp_sock_sig,B._npc_board_c,B.loadout_cache=nil,nil,nil
		if B.release_shop then B.release_shop() end
	end)
	return a
end
ui.kunkka_sabre=option("Kunkka Echo Sabre","Кунка · Сабля с зарядом",
	"Сохраняет Echo Sabre под +1 заряд. Блокирует Гарпун и Dragon Lance. С Fishing Pole ищет Penta-Edged Sword.",
	"Keep Echo Sabre for +1 charge. Skip Harpoon and Dragon Lance. Seek Penta-Edged Sword with Fishing Pole.")
ui.free_search=option("Free rolls only","Искать только за 0 золота",
	"При включённом обновлении ассортимента ищет цели сборки. Останавливается на платной кнопке. До 6 бесплатных обновлений за раунд.",
	"With Auto-Reroll enabled, search for build targets. Stop at any paid roll. Up to 6 free rolls per round.")
function B.kunkka_sabre()
	return ui.kunkka_sabre:Get() and scope.hero_key():gsub("_dc$","")=="kunkka"
end
local sword="item_dc_penta_edged_sword"
function B.wanted(id)
	if not id or B.excluded(id) then return false end
	if checked(id,"want") then return true end
	if (id=="item_echo_sabre" or id==sword) and B.kunkka_sabre() then
		return id=="item_echo_sabre" or scope.use("assets.dc_fight").has_relic(Heroes.GetLocal(),"kraken_shell")
	end
	return false
end
scope.use("assets.dc_augments").sabre_enabled=function()
	return B.kunkka_sabre() and not B.excluded("item_echo_sabre")
end
B.build_rules=refresh

local lookup={"life_stealer","tidehunter","pugna","sven","morphling","lich","cogliacci","aghanim"}
local labels={tr("Авто","Auto"),"Lifestealer","Tidehunter","Pugna","Sven","Morphling","Lich","Cogliacci","Aghanim"}
ui.next_boss=group:Find("Next Boss") or group:Combo("Next Boss",labels,0)
ui.next_boss:ForceLocalization(tr("Босс перед боем","Boss preview"))
ui.next_boss:ToolTip(tr("Если имя следующего босса ещё скрыто, можно указать его вручную. Действует только в предбоссовой лавке.","If the upcoming boss is hidden, select one here. Only affects the shop before a boss."))
function B.boss_hint(c)
	if not c.boss then return end
	local key=lookup[ui.next_boss:Get()]
	if key then return key end
	local stage=shared.next_boss_stage or ""
	for _,id in ipairs(lookup) do if stage:find(id,1,true) then return id end end
	if c.round>=13 then return "cogliacci" end
end

-- One local aggregate per hero, difficulty, purchase stage and budget band.
-- Store no names, account identifiers or teammates in the record.
local history={}
local pending
local function record(key)
	if not history[key] then
		local ok,raw=pcall(cfg.ReadString,"dc_build_results",key,"")
		local r={}
		if ok and type(raw)=="string" then
			for id,n,wins in raw:gmatch("([%w_]+),(%d+),(%d+);") do
				r[id]={tonumber(n),tonumber(wins)}
			end
		end
		history[key]=r
	end
	return history[key]
end
function B.finish_history(mid,outcome)
	if not ui.history:Get() or not pending or pending.mid~=tostring(mid) or (outcome~="win" and outcome~="loss") then return end
	local data=pending
	pending=nil
	if cfg.ReadString("dc_build_results","last","")==data.mid then return end
	for key,owned in pairs(data.sets) do
		local r=record(key)
		owned.total=true
		for id in pairs(owned) do
			local row=r[id] or {0,0}
			row[1],row[2]=row[1]+1,row[2]+(outcome=="win" and 1 or 0)
			r[id]=row
		end
		local parts={}
		for id,row in pairs(r) do parts[#parts+1]=id..","..row[1]..","..row[2]..";" end
		cfg.WriteString("dc_build_results",key,table.concat(parts))
	end
	cfg.WriteString("dc_build_results","last",data.mid)
end
shared.finish_build=B.finish_history
function B.history_for(c,st)
	if not ui.history:Get() or not GameRules.GetMatchID or not scope.selfplay_on() then return end
	local mid=tostring(GameRules.GetMatchID() or 0)
	if mid=="0" or not c.round or c.round<=0 then return end
	if not pending or pending.mid~=mid then pending={mid=mid,sets={},budgets={}} end
	local band=pending.budgets[c.round] or math.min(4,math.floor((st.money or 0)/1500))
	pending.budgets[c.round]=band
	local key=table.concat({c.prof.hero,B.match_difficulty() or 0,c.round,band},"_")
	local owned={}
	for _,e in ipairs(st.equipped or {}) do if e.name then owned[e.name]=true end end
	pending.sets[key]=owned
	pending.latest=key
	c.history=record(key)
end
-- Capture what was actually carried into combat, even if the shop
-- closed immediately after a purchase or a manual rearrangement.
function B.confirm_loadout(hero)
	if not pending or not pending.latest or tostring(GameRules.GetMatchID())~=pending.mid then return end
	local owned={}
	for i=0,5 do
		local item=NPC.GetItemByIndex(hero,i)
		local id=item and Ability.GetName(item)
		if id and items[id] then owned[id]=true end
	end
	pending.sets[pending.latest]=owned
	pending.latest=nil
end
ui.history:SetCallback(function()
	if not ui.history:Get() then pending=nil end
	if B.release_shop then B.release_shop() end
end)
ui.next_boss:SetCallback(function() if B.release_shop then B.release_shop() end end)

local function list(a,limit)
	local result={}
	for i=1,math.min(limit or 3,#a) do result[i]=title(a[i]) end
	return table.concat(result," · ")
end
local function show_plan(job)
	local c=job.ctx
	if not c or not c.prof or not c.prof.bias or not c.metrics then for i=1,#rows do show(i,nil) end;return end
	local h=c.prof.hero
	local bias=c.prof.bias
	local p=job.picked and job.picked[1] or job.save_target
	local goal=p and (p.part_item or p.item or p.parent_item)
	local stats=c.view and c.view.data
	local focus=c.role=="frontline" and tr("защита","frontline") or c.role=="support" and tr("поддержка","support")
		or c.focus=="attack" and tr("атаки","attacks") or tr("заклинания","spells")
	show(1,title(h).." · "..focus.." · "..(bias.live and "DC Brain "..(stats.games or 0) or tr("встроенный план","offline plan")))
	local route=bias.meta
	show(11,route and ("Battlepass · "..route.skill),route and (
		B.meta_status().."\n"..list(route.items,6).."\n"..(route.boot and title(route.boot) or tr("Обувь по ситуации","Adaptive boots")).."\n"..list(route.relics).."\n"..
		tr("Забегов · ","Runs · ")..route.n..(route.delta and string.format(" · %+.1f pp",route.delta) or tr(" · мало данных"," · limited data"))))
	show(2,(job.picked and job.picked[1] and tr("Купить · ","Buy · ") or tr("Копить · ","Save · "))..
		(goal and title(goal) or p and title(p.kind or "offer") or tr("ждём выбор","waiting")))
	local reasons={meta="мета",cooldown="перезарядка",affix="примочка",dodge="уклонение",health="защита",mana="мана",mobility="мобильность",damage="урон",spells="заклинания",speed="скорость атак",upgrade="улучшение",finish="завершение сборки",priority="ваш выбор"}
	local why=p and (p.strategy or c.goal) or c.goal
	show(3,p and string.format("%.0f / %.0f · %s",job.money,p.cost or 0,P.is_ru and reasons[why] or title(why or "core")))
	local targets,seen={},{}
	local function add(id)
		if id and id~=goal and not seen[id] and #targets<3 and ((job.state.counts or {})[id] or 0)==0 and not B.is_banned_item(id,c.view) and not B.route_skip({item=id})
			and not B.conflicting_boot(id,job.state.counts) then
			targets[#targets+1]=id;seen[id]=true
		end
	end
	add(p and p.parent_item)
	add(c.finish)
	if B.kunkka_sabre() then
		add("item_echo_sabre")
		if B.wanted(sword) then add(sword) end
	end
	if current and current.hero==h then
		for _,text in ipairs(current.want:ListEnabled() or {}) do add(ids[text]) end
	end
	for _,o in ipairs(job.picked or {}) do add(o.item) end
	if route then
		for _,id in ipairs(route.items) do if c.targets[id] then add(id) end end
	end
	local ranked={}
	for _,id in ipairs(bias.core) do ranked[#ranked+1]=id end
	for id,w in pairs(c.edges) do if w>=0.15 then ranked[#ranked+1]=id end end
	table.sort(ranked,function(x,y)
		local a,b=c.edges[x] or 0,c.edges[y] or 0
		if a==b then return x<y end
		return a>b
	end)
	for _,id in ipairs(ranked) do add(id) end
	for _,id in ipairs(scope.plan().items or {}) do add(id) end
	show(4,#targets>0 and tr("Далее · ","Next · ")..list(targets))
	local budget=job.left or job.money
	local next_goal=job.save_target or (p and p.parent_item and {item=p.parent_item,cost=(p.parent_cost or 0)-(p.cost or 0)})
	local target=next_goal and next_goal.item or targets[1]
	local price=next_goal and next_goal.cost
	if not price and target and items[target] then
		price=items[target].c
		local used={}
		for _,part in ipairs(items[target].parts or {}) do
			if (job.state.counts[part] or 0)>(used[part] or 0) then
				used[part]=(used[part] or 0)+1
				price=price-((items[part] or {}).c or 0)
			end
		end
	end
	local gap=math.max(0,(price or 0)-budget)
	local visits=math.ceil(gap/math.max(1,c.income or 1800))
	show(5,target and gap>0 and c.round<13 and string.format(tr("Ещё %.0f · ~%d раунд.","Gap %.0f · ~%d rounds"),gap,visits),
		target and (title(target).." · ~"..math.floor(c.income or 1800)..tr(" золота за раунд"," gold per round")))
	show(6,(#bias.sources>0 or #bias.affixes>0) and string.format(tr("Сувениры %d · Примочки %d","Souvenirs %d · Affixes %d"),#bias.sources,#bias.affixes),
		table.concat(bias.sources,", ").."\n"..table.concat(bias.affixes,", "))
	local a=p and p.projection or (p and p.part_item and items[p.part_item] and B.estimate(c,p.part_item)) or c.baseline
	show(7,string.format("~DPS %.0f + %.0f · EHP %.0f",a.phys,a.spell,a.ehp),
		string.format(tr("Модель после покупки. Босс %.0f. Группы 5/10/20 — %.0f / %.0f / %.0f DPS. Урон заклинаний по прошлому бою.","Estimate after purchase. Boss %.0f. Groups of 5/10/20 — %.0f / %.0f / %.0f DPS. Spell damage from previous combat."),a.boss,a.wave5,a.wave10,a.wave20))
	show(8,string.format("~HP/s %.0f · MP %+.0f · %s",a.heal,a.mana,a.ttd and ("~"..math.ceil(a.ttd).."s") or "—"))
	show(9,p and p.per1000 and string.format("Δ DPS / 1000g  %+.1f",p.per1000))
	local total=c.history and c.history.total
	show(10,(c.boss and (title(c.boss_key or "boss").." · ") or "")..(total and string.format(tr("Побед %d/%d","Wins %d/%d"),total[2],total[1]) or tr("Нет похожих игр","No similar games")))
end
B.show_plan=show_plan
function B.reset_forecast()
	for i=1,#rows do show(i,nil) end
	if current then current.want:Visible(false);current.ban:Visible(false);current=nil end
end
ui.meta:SetCallback(function()
	B.loadout_cache=nil
	if B.release_shop then B.release_shop() end
	B.reset_forecast()
end)
ui.adaptive:SetCallback(function()
	if B.release_shop then B.release_shop() end
	B.reset_forecast()
end)
-- A download never mutates an in-progress shop plan. Cache the newest
-- verified data in the other slot so a torn write leaves a usable version.
local feed={next_check=0,stamp="",slot=0}
local endpoint="https://raw.githubusercontent.com/int3re/dark-carnival-update/meta-data/routes-full.txt"
local function cache_path(i)
	return Engine.GetCheatDirectory():gsub("[\\/]$","").."\\assets\\data\\dc_meta_v2_"..i..".txt"
end
local function read_cache(i)
	local file=io.open(cache_path(i),"rb")
	if not file then return end
	local data=file:read(48001)
	file:close()
	return data
end
local function save_cache(i,data)
	local file=io.open(cache_path(i),"wb")
	if not file then return false end
	local ok=file:write(data)
	file:close()
	return ok and read_cache(i)==data
end
local function accept(data,slot)
	local routes,stamp=B.decode_meta(data)
	if not routes then return false end
	if stamp<=feed.stamp then return true end
	if not slot then
		local i=3-feed.slot
		if i==3 then i=1 end
		local ok,saved=pcall(save_cache,i,data)
		if ok and saved then slot=i else Log.Write("[Build] Meta cache unavailable") end
	end
	feed.slot,feed.stamp=slot or feed.slot,stamp
	B.meta_routes,B.loadout_cache,B._npc_board_c,B._emp_sock_sig=routes,nil,nil,nil
	B.reset_forecast()
	Log.Write("[Build] Battlepass.ru "..stamp.." UTC")
	return true
end
function B.meta_status()
	local s=feed.stamp
	if s=="" then return tr("встроенная 17.12.2026","bundled 17 Dec 2026") end
	return s:sub(7,8).."."..s:sub(5,6).."."..s:sub(1,4).." "..s:sub(9,10)..":"..s:sub(11,12).." UTC"
end
function B.poll_meta(now)
	if not ui.meta:Get() or not ui.adaptive:Get() then return end
	if not feed.loaded then
		feed.loaded=true
		for i=1,2 do
			local ok,data=pcall(read_cache,i)
			if ok and data then accept(data,i) end
		end
	end
	if feed.pending then
		if now<feed.deadline then return end
		feed.pending=nil
	end
	if feed.reply~=nil then
		local data=feed.reply
		feed.reply=nil
		if accept(data) then feed.next_check=now+3600
		else Log.Write("[Build] Battlepass.ru unavailable or invalid, keeping "..B.meta_status()) end
	end
	if now<feed.next_check then return end
	feed.next_check=now+600
	local ticket={}
	feed.pending,feed.deadline=ticket,now+20
	local ok,sent=pcall(HTTP.Request,"GET",endpoint,{timeout=12},function(res)
		if feed.pending~=ticket then return end
		feed.pending=nil
		feed.reply=res and tonumber(res.code)==200 and type(res.response)=="string" and #res.response<=48000 and res.response or false
	end,"dc_meta_v2")
	if not ok or sent==false then feed.pending=nil end
end
function B.preview_hero()
	local prior=current
	local a=refresh()
	if a and prior~=a and ui.adaptive:Get() then
		for i=2,#rows do show(i,nil) end
		show(1,title(a.hero).." · "..tr("до лавки","preview"))
		local bias=B.loadout(a.hero)
		local meta=bias and bias.meta
		show(4,list(meta and meta.items or B.offline_core[a.hero],6))
		show(11,meta and ("Battlepass · "..meta.skill),meta and (B.meta_status().."\n"..list(meta.relics)))
	end
end
end
