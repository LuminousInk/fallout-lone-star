--!nonstrict
-- The receiver stores the tuned channel locally. All credentials and votes
-- come from the crew's latest state, including sponsorship by another player.
local Shared=game:GetService("ReplicatedStorage").Shared
local C,R=require(Shared.Catalog),require(Shared.Rules)
local YM=require(script.Parent.Yardmaster)
local rect,label,button=YM.rect,YM.label,YM.button
local ink,green,paper,soft,dim,amber=YM.ink,YM.phosphor,YM.paper,YM.soft,YM.dim,YM.warning
local right,center=Enum.TextXAlignment.Right,Enum.TextXAlignment.Center
local Pacts={}

local function status(s,id,count)
	local t=s.town
	if t.faction==id then return "PRIMARY",paper,false end
	if R.allied(t,id) then return "ALLIED",green,false end
	if R.blocker(t,id)>0 then return "LOCKED",amber,false end
	if t.won then return "CLOSED",soft,false end
	if count>=4 then return "FULL",amber,false end
	if t.day<3 then return "DAY 3",soft,false end
	if not t.claimed[C.factions[id].target] then return "UNCLAIMED",soft,false end
	if not R.sponsored(t,id) then return "NO SPONSOR",soft,false end
	if s.vote==id then return "VOTE CAST",paper,false end
	return "READY",green,true
end

local function requirement(host,y,title,met,missing)
	local color=if met then green else amber
	local light=rect(host,4,y+10,9,9,color,if met then 0 else 1)
	YM.rim(light,color,1)
	label(host,26,y,337,28,title,16,paper)
	label(host,363,y,170,28,if met then "OK" else missing,16,color,true,right)
end

local function details(host,s,ctx,id,count)
	local t,f=s.town,C.factions[id]
	local tag,color,canVote=status(s,id,count)
	local block=R.blocker(t,id)
	local conflict=C.factions[if block>0 then block else R.rival(t,id)]
	local signed=t.faction==id or R.allied(t,id)
	local skill=C.stats[f.stat]
	local level=s.p.stats[f.stat]
	label(host,0,0,412,35,string.upper(f.name),23,paper,true)
	label(host,421,1,112,32,("CH  %02d"):format(id),18,green,true,right)
	label(host,0,34,381,26,"LEADER   /   "..f.leader,17,soft)
	label(host,386,34,147,26,tag,16,color,true,right)
	rect(host,0,65,534,1,dim)
	local speech=label(host,0,73,533,74,f.pitch,17,paper)
	speech.TextWrapped=true
	speech.TextYAlignment=Enum.TextYAlignment.Top
	local benefit=rect(host,0,149,533,49,dim,.71)
	rect(benefit,0,0,3,49,green)
	label(benefit,11,0,65,49,"PERK",16,green,true)
	label(benefit,78,0,447,49,f.bonus,17,paper,true).TextWrapped=true

	requirement(host,205,"Day 3",t.day>=3,"DAY "..t.day.." / 3")
	requirement(host,233,"Claim  /  "..C.locations[f.target].name,t.claimed[f.target],"UNCLAIMED")
	requirement(host,261,"Crew sponsor  /  "..skill.." 10",R.sponsored(t,id),"MEET EMISSARY")
	label(host,26,291,225,24,("You  /  %s %d"):format(skill,level),16,soft)
	for n=1,10 do
		rect(host,255+(n-1)*13,299,10,8,if n<=level then green else dim,if n<=level then 0 else .38)
	end
	label(host,394,291,139,24,"LEVEL "..s.p.level,16,soft,false,right)
	rect(host,0,323,534,1,dim)
	local warning=if block>0 then "LOCKED BY" elseif signed then "LOCKS OUT" else "WOULD LOCK OUT"
	label(host,0,330,534,31,if conflict then warning.."   /   "..conflict.name else "NO RIVAL",17,if conflict then amber else soft,true)
	button(host,1,374,242,42,"TRACK EMISSARY",function()
		ctx.waypoint(100+id)
		ctx.close()
	end)
	if signed and not t.won then
		local marker=button(host,256,374,276,42,C.copy.StationTrack,function()
			ctx.waypoint(200+id)
			ctx.close()
		end,true)
		marker.Name="TrackStation"
	elseif canVote then
		local action=if s.vote>0 then "CHANGE VOTE" elseif t.faction==0 then "VOTE PRIMARY" else "VOTE FOR PACT"
		button(host,256,374,276,42,action,function() ctx.send("Vote",{id=id}) end,true)
	else
		local caption=if signed then tag.." PACT" elseif block>0 then "RIVAL PACT"
			elseif t.won then "CAMPAIGN OVER" elseif count>=4 then "LIMIT REACHED" elseif t.day<3 then "OPENS DAY 3"
			elseif not t.claimed[f.target] then "CLAIM DISTRICT" elseif not R.sponsored(t,id) then "SPONSOR REQUIRED"
			else "VOTE CAST"
		local readout=rect(host,256,374,276,42,ink,.38)
		YM.rim(readout,dim,1)
		label(readout,0,0,276,42,caption,17,color,true,center)
	end
end

function Pacts.draw(panel,s,ctx)
	local t=s.town
	local count=R.allyCount(t)
	local selected=panel:GetAttribute("PactChannel") or (if s.vote>0 then s.vote elseif t.faction>0 then t.faction else 1)
	local list=rect(panel,5,0,325,422,ink,1)
	label(list,0,0,137,33,("PACTS  %d / 4"):format(count),17,paper,true)
	for slot=1,4 do
		rect(list,123+13*(slot-1),12,9,10,if slot<=count then green else dim)
	end
	label(list,180,0,144,33,("VOTES %d / %d"):format(s.voteCount or 0,s.electorate or s.players),16,soft,false,right)
	rect(panel,341,4,1,414,dim)
	local detail=rect(panel,355,0,534,422,ink,1)
	local rows={}
	local function tune(id)
		panel:SetAttribute("PactChannel",id)
		for i,row in rows do
			local live=id==i
			row.light.Visible=live
			row.chip.BackgroundColor3=if live then green else dim
			row.num.TextColor3=if live then ink else paper
			row.frame.BackgroundTransparency=if live then 0 else .68
		end
		detail:ClearAllChildren()
		details(detail,s,ctx,id,count)
	end
	for i,f in C.factions do
		local y=38+(i-1)*55
		local tag,color=status(s,i,count)
		local row=button(list,0,y,324,48,"",function() tune(i) end)
		row.Name="Pact"..i
		local chip=rect(row,9,8,32,32,dim)
		local num=label(chip,0,0,32,32,("%02d"):format(i),17,paper,true,center)
		local light=rect(row,0,0,3,48,green)
		label(row,52,0,266,25,f.name,18,paper,true)
		label(row,52,24,167,22,C.stats[f.stat].."  "..s.p.stats[f.stat].."/10",15,soft)
		label(row,218,24,98,22,tag,15,color,true,right)
		rows[i]={frame=row,light=light,chip=chip,num=num}
	end
	tune(selected)
end
return Pacts
