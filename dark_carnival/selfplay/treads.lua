return function(scope)
local ext, run, ui = scope.ext, scope.run, scope.ui
local now, fight, TAG = scope.now, scope.fight, scope.TAG
local hero_restricted = scope.hero_restricted
local A=Enum.Attributes
local STR,INT,AGI=A.DOTA_ATTRIBUTE_STRENGTH,A.DOTA_ATTRIBUTE_INTELLECT,A.DOTA_ATTRIBUTE_AGILITY

-- Only touch equipped boots. The item can be absent or unreadable for a
-- few frames after buying, moving, respawning or reloading the script.
function ext.pt_item(hero)
    if not (ui.pt_abuse and ui.pt_abuse:Get()) then return end
    local pt=NPC.GetItem(hero,"item_power_treads",true)
    if not pt or not (PowerTreads and PowerTreads.GetStats) then return end
    local ok,cur=pcall(PowerTreads.GetStats,pt)
    if ok and (cur==AGI or cur==STR or cur==INT) then return pt,cur end
end

local function arc(hero)
    local name=NPC.GetUnitName(hero)
    return name=="npc_dota_hero_arc_warden" or name=="npc_dota_hero_arc_warden_dc"
end

function ext.pt_home(hero)
    if arc(hero) then return AGI end
    local ok,a=pcall(Hero.GetPrimaryAttribute,hero)
    if not ok then return end
    if a==AGI or a==INT or a==STR then return a end
    if a~=nil and a==A.DOTA_ATTRIBUTE_ALL then return STR end
end

local function clear()
    run.pt_cycle,run.pt_press,run.pt_next,run.pt_guard=nil,nil,0,nil
end

local function press(pt,cur,hero,t,desired)
    if t<(run.pt_next or 0) or not Ability.IsCastable(pt,NPC.GetMana(hero)) then return end
    local prev=run.pt_press
    if prev and prev.item==pt and t>=prev.at and cur==prev.from and t-prev.at<0.44 then return end
    -- Another controller can immediately switch the boots back. Limit
    -- repeated corrections while leaving a normal two-step cycle intact.
    local g=run.pt_guard
    if not g or g.item~=pt or t<g.start then
        g={item=pt,start=t,count=0}
        run.pt_guard=g
    end
    if g.pause and t<g.pause then return end
    if run.pt_cycle or t-g.start>=2.2 then
        g.start,g.count,g.pause=t,0,nil
    elseif g.count>=4 then
        g.pause=t+4
        if run._ui_debug and Log and Log.Write then
            Log.Write(string.format("[SelfPlay] %.1f treads repeated corrections, pause 4s",t))
        end
        return
    end
    -- Wait for the acknowledged step, including the intermediate Strength
    -- step on the way from Agility to Intelligence. Never queue two toggles.
    local sent=Ability.CastNoTarget(pt,false,true,true,TAG)
    run.pt_next=t+(sent==false and 0.3 or 0.11)
    if sent~=false then
        if not run.pt_cycle then g.count=g.count+1 end
        run.pt_press={at=t,from=cur,item=pt}
        if run._ui_debug and Log and Log.Write then
            local names={[STR]="str",[AGI]="agi",[INT]="int"}
            Log.Write(string.format("[SelfPlay] %.1f treads %s -> %s (%s)",t,names[cur],names[desired],run.pt_cycle and "cast" or "primary"))
        end
    end
end

function ext.pt_on_cast(hero,cast_point)
    if cast_point<0.15 or not Entity.IsAlive(hero) or arc(hero) then return end
    local pt,cur=ext.pt_item(hero)
    if not pt then return end
    local home=ext.pt_home(hero)
    if not home or home==INT or (cur==AGI and cast_point<0.26) then return end
    local t=now()
    run.pt_cycle={item=pt,hero=hero,at=t,spend=t+cast_point,back_at=t+cast_point+0.12}
    run.pt_scan=0
    if cur~=INT then press(pt,cur,hero,t,INT) end
end

-- Maintain the primary stat even before the first spell, and when a
-- reload or an inventory swap interrupted a previous toggle sequence.
function ext.pt_tick(hero)
    local t=now()
    if not (ui.pt_abuse and ui.pt_abuse:Get()) or not Entity.IsAlive(hero) then
        clear();run.pt_scan=nil;return
    end
    if run.pt_scan and t<run.pt_scan and run.pt_scan-t<0.5 then return end
    if run.pt_press and t<run.pt_press.at then clear() end
    local pt,cur=ext.pt_item(hero)
    if not pt then clear();run.pt_scan=t+0.4;return end
    local c=run.pt_cycle
    if c and (c.item~=pt or c.hero~=hero or t<c.at or t>=c.back_at) then
        run.pt_cycle,c=nil,nil
    end
    local desired=c and INT or ext.pt_home(hero)
    if run.pt_press and (cur~=run.pt_press.from or pt~=run.pt_press.item) then run.pt_press=nil end
    run.pt_scan=t+(c and 0.025 or cur~=desired and 0.06 or 0.32)
    if not desired or cur==desired then return end
    if c then
        if t>=c.spend-0.045 or NPC.IsStunned(hero) then return end
    elseif hero_restricted(hero) or fight.busy(hero) then return end
    press(pt,cur,hero,t,desired)
end
end
