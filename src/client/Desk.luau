--!nonstrict
-- All field panels share one case and display. Local drafts never own the
-- settlement, inventory, classes, votes or campaign record.
local Shared=game:GetService("ReplicatedStorage").Shared
local C,R=require(Shared.Catalog),require(Shared.Rules)
local Studio=game:GetService("RunService"):IsStudio()
local YM=require(script.Parent.Yardmaster)
local Chart=require(script.Parent.RailChart)
local Roster=require(script.Parent.Roster)
local PaperLog=require(script.Parent.PaperLog)
local Exchange=require(script.Parent.Exchange)
local ShiftBoard=require(script.Parent.ShiftBoard)
local Desk={}
local rect,label,button=YM.rect,YM.label,YM.button
local ink,green,paper,dust,dim,amber=YM.ink,YM.phosphor,YM.paper,YM.soft,YM.dim,YM.warning
local right,center=Enum.TextXAlignment.Right,Enum.TextXAlignment.Center
local pages={"Skills","Trade","Map","Crew","Town","Pacts","Decisions","Fieldbook"}
local captions={"STATUS","PACK","MAP","CREW","YARD","RADIO","LOG","GUIDE"}

local function rail(parent,h)
	local f=Instance.new("ScrollingFrame")
	f.Size=UDim2.fromScale(1,1)
	f.CanvasSize=UDim2.fromOffset(0,h)
	f.BorderSizePixel=0
	f.BackgroundTransparency=1
	f.ScrollBarThickness=5
	f.ScrollBarImageColor3=green
	f.ScrollingDirection=Enum.ScrollingDirection.Y
	f.Parent=parent
	return f
end
local function card(host,y,title,body,cmd,cb,mark)
	local row=rect(host,3,y,880,61,ink,1)
	label(row,6,0,663,27,title,19,paper,true).TextTruncate=Enum.TextTruncate.AtEnd
	label(row,7,25,667,28,body,16,dust).TextTruncate=Enum.TextTruncate.AtEnd
	if cmd then button(row,686,5,185,41,cmd,cb,mark) end
	rect(row,6,56,862,1,dim,.36)
	return row
end
local function townName(t)
	return if t.name and t.name~="" then t.name else C.locations[1].name
end
-- Dawn settles the previous night’s staffing, food and trade. Keep these
-- gauges separate from live MW and mood, particularly when solar is online.
local function forecast(f,t,night,lots)
	local band=rect(f,7,67,869,66,dim,.78)
	band.Name="NextDawn"
	if t.day==60 or t.won then
		label(band,12,2,844,62,if t.won then C.copy.ArchiveTitle else C.copy.FinalNight,18,paper,true,center)
		return
	end
	local dawn=R.growth(t,night)
	local sign=if dawn.change<0 then amber elseif dawn.change>0 then green else paper
	rect(band,0,0,3,66,sign)
	label(band,12,3,290,29,("DAWN   %02d → %02d   /   ROOM %02d"):format(t.pop,dawn.population,dawn.capacity),17,sign,true)
	label(band,12,31,290,27,C.copy[R.advice(dawn,night,lots)],14,paper)
	for i,field in {"beds","water","food"} do
		local x=307+(i-1)*102
		local n=dawn[field]
		local tint=if n<dawn.target then amber else green
		label(band,x,7,91,19,string.upper(field),14,tint,true,center)
		label(band,x,24,91,22,n.." / "..dawn.target,16,paper,true,center)
		rect(band,x,50,91,5,dim,.44)
		rect(band,x,50,math.min(91,math.floor(91*n/dawn.target)),5,tint)
	end
	rect(band,618,9,1,48,dim)
	local load=if dawn.shortfall>0 then ("   -%d MW"):format(dawn.shortfall) else ""
	label(band,630,4,235,27,("NIGHT   %d/%d MW%s"):format(dawn.load,dawn.power,load),15,if dawn.shortfall>0 then amber else green,true)
	label(band,630,31,235,27,("+%d CAPS    +%d SCRAP"):format(dawn.caps,dawn.scrap),15,paper)
end
local function logbook(panel,s,ctx,openPapers,count)
 local ending
	local t=s.town
	local name=townName(t)
	label(panel,5,0,477,30,if t.won then "END OF THE LINE   /   THE CREW'S DECISIONS" else "DECISIONS   /   DISPATCH RECORD",19,paper,true)
	button(panel,692,0,190,34,"BACK TO YARD",ctx.close,true)
	if t.won and s.ending then
		local epilogue=rect(panel,0,0,894,427,ink)
		ending=epilogue epilogue.Name="Epilogue" epilogue.ZIndex=8 epilogue.Visible=false epilogue.Active=true
		label(epilogue,6,0,663,37,string.upper(name).."   /   AFTER THE SIEGE",22,amber,true)
		button(epilogue,694,0,190,34,"DECISIONS",function() epilogue.Visible=false end,true)
		rect(epilogue,5,50,877,2,dim)
		local story=rail(rect(epilogue,0,55,891,366,ink,1),90*#s.ending+5)
		for i,paragraph in s.ending do
			local text=label(story,12,3+(i-1)*90,851,84,paragraph,18,if i==1 then paper else green)
			text.TextWrapped=true
		end
		button(panel,505,0,174,34,"ENDING / ENTER",function() epilogue.Visible=true end)
	end
	local summary=if t.faction>0 then C.factions[t.faction].name else "Independent"
	button(panel,657,38,223,25,string.upper(C.copy.ArchiveTitle).."  "..count.."/6",openPapers).TextSize=15
	label(panel,5,34,648,27,("%s   /   %s   /   %d settlers   /   Day %d"):format(name,summary,t.pop,t.day),17,dust)
	rect(panel,5,68,877,1,dim)
	local f=rail(rect(panel,0,77,894,350,ink,1),350)
	local y=0
	for i,line in (s.decisions or {}) do
		if ((line.choice or 0)>0 and line.day>0 and (i~=1 or s.p.spoken)) or t.won then
			local day=if line.day>0 then ("DAY %02d"):format(line.day) else "MISSED"
			label(f,2,y,68,36,day,15,dust)
			rect(f,68,y-4,2,43,dim)
			rect(f,65,y+14,8,8,if line.day>0 then green else dim).Rotation=45
			label(f,85,y,196,36,string.upper(line.title),16,paper,true).TextWrapped=true
			local step=math.floor(600/math.max(1,math.min(#line.options,4)))
			for n,text in line.options do
				if n>4 then break end
				local chosen=line.choice==n
				local choice=rect(f,284+(n-1)*step,y,step-6,36,if chosen then green else ink,if chosen then 0 else .39)
				YM.rim(choice,if chosen then green else dim)
				label(choice,3,0,step-12,36,text,16,if chosen then ink else dust,chosen,center).TextWrapped=true
			end
			y+=43
		end
	end
	f.CanvasSize=UDim2.fromOffset(0,math.max(350,y+2))
	if y==0 then
		label(f,0,58,874,41,"NO DECISIONS FILED",20,green,true,center)
		label(f,0,100,874,40,"Your crew’s choices will appear here as the story unfolds.",17,dust,false,center)
	end
	return ending
end

function Desk.new(gui,ctx)
	local shell=YM.create(gui)
	local bar,panel=shell.nav,shell.panel
	local api={page=nil}
	local saveBox,roster,chartRoot,chartUpdate,ending
	local cached,last="",nil
	local books=false
	local projects=false
	local entries,selected={},nil
	local function send(act,id,mode,tier)
		return function() ctx.send(act,{id=id,mode=mode,tier=tier}) end
	end
	local function isForm()
		return api.page=="Register" or api.page=="Identity"
	end
	local function refreshCase(s)
		local t=s.town
		local choice=if api.page=="Register" and t.name=="" and s.leader then C.difficulties[roster.draft.difficulty] else nil
		shell.refresh(s,C.phases[t.phase],choice and choice.scrap)
	end
	local function draw()
		local page=api.page
		local s=ctx.state()
		if not s or not page then return end
		saveBox=nil
		if chartRoot then chartRoot.Parent=nil end
		bar:ClearAllChildren()
		panel:ClearAllChildren()
		refreshCase(s)
		local p,t,g=s.p,s.town,s.grid
		local roles=if isForm() then {"BACK","CHANGE","NEXT","SIGN ON"} else {"STATUS","ROUTE","SWITCH","DISPATCH"}
		for i,b in shell.keys do b.Text=roles[i] end
		if isForm() then
			roster.draw(bar,panel)
			shell.tune(if roster.stage==2 then 8 else 2)
			return
		end
		for i,pageName in pages do
			local x=3+(i-1)*111
			local tab=button(bar,x,2,107,28,captions[i],function() api.open(pageName) end,page==pageName or (pageName=="Decisions" and page=="Folio"))
			tab.TextSize=18
			tab.Name=pageName
			if page~=pageName and not (pageName=="Decisions" and page=="Folio") then
				local border=tab:FindFirstChildOfClass("UIStroke")
				if border then border.Transparency=1 end
				tab.BackgroundTransparency=.74
				tab.MouseEnter:Connect(function() tab.BackgroundTransparency=0 end)
				tab.MouseLeave:Connect(function() tab.BackgroundTransparency=.74 end)
			end
		end
		shell.tune(table.find(pages,page) or 1)
		if page=="Folio" then
			PaperLog.draw(panel,entries,selected,function(i) selected=i draw() end,function() api.open("Decisions") end,ctx.close)
		elseif page=="Map" then
			if not chartRoot then
				chartRoot=rect(panel,0,0,896,428,ink,1)
				chartUpdate=Chart.draw(chartRoot,s,ctx)
			else
				chartRoot.Parent=panel
				chartUpdate(s,true)
			end
		elseif page=="Town" and projects then
			ShiftBoard.draw(panel,s,ctx,function() projects=false draw() end)
		elseif page=="Town" then
			local height=347
			for _,b in s.buildings do height+=if R.plot(b.id) then 101 else 66 end
			local f=rail(panel,height)
			local power=R.grid(t,s.buildings,C.buildings,g.tech or 0)
			label(f,7,0,592,35,string.upper(townName(t)),22,paper,true).TextTruncate=Enum.TextTruncate.AtEnd
			button(f,615,1,262,31,if s.leader and not t.won then "EDIT NAME AND FLAG" else "VIEW YARD COLORS",function() api.open("Identity") end)
			label(f,7,35,873,26,("NOW   %d SETTLERS     %d IDLE     MOOD %d%%     %d/%d MW     TRADE +%d"):format(t.pop,g.staff,g.happiness,g.load,g.power,g.income),17,green,true)
			local night=R.night(t,s.buildings,C.buildings,g.tech or 0,power)
			forecast(f,t,night,s.buildings)
			for i,job in C.jobs do button(f,7+(i-1)*125,143,116,35,job,send("Job",i),t.job==i) end
			label(f,9,181,538,25,C.copy["JobHelp"..t.job],16,dust)
			label(f,560,181,314,25,("YARD SUPPLY    %d SCRAP"):format(t.scrap),16,paper,true,center)
			local yardCost=R.repairCost(t.core,t.maxCore)
			local yardLabel=if t.shed then ("Repair yard   %d / %d"):format(t.core,t.maxCore) else "Repair roof   /   12 scrap"
			if t.shed and yardCost>0 then yardLabel..="   •   "..yardCost.." scrap" end
			button(f,558,143,318,35,yardLabel,send("Repair"),true)
			label(f,7,216,268,37,"DAWN PRODUCTION",16,dust,true)
			for i,mode in C.recipes do button(f,213+(i-1)*150,218,142,34,mode,send("Recipe",i),t.recipe==i) end
			button(f,677,218,199,34,C.copy.ShiftBoard,function() projects=true draw() end).Name="OpenShifts"
			local tier=R.tier(t)
			local core=R.cores[tier]
			local hints={C.copy.PilotHint,C.copy.GovernorHint,C.copy.AlloyHint,C.copy.BeaconHint,C.copy.CoreComplete}
			label(f,8,259,575,24,("No. 6   /   T%d   %s    •    %d m    •    %d MW"):format(tier,core.name,core.radius,core.power),17,green,true)
			label(f,8,284,575,23,hints[tier+1],15,dust)
			if tier==2 or tier==3 then
				local upgrade=R.cores[tier+1]
				local available=s.leader and R.canForge(t,{[17]=g.forge},tier+1) and t.scrap>=upgrade.cost
				label(f,597,255,278,23,upgrade.item,15,amber,true,center)
				button(f,597,279,278,33,C.copy.ForgeAction.."   /   "..upgrade.cost.." SCRAP",send("Reactor",tier+1),available)
			end
			local top=325
			for _,b in s.buildings do
				local row=C.buildings[b.id]
				local y=top
				top+=if R.plot(b.id) then 101 else 66
				rect(f,5,y,866,1,dim,.21)
				label(f,8,y+2,344,30,row[1].."   T"..b.tier.."   ["..b.x..", "..b.z.."]",17,paper,true)
				local on=table.find(s.online,b.uid)~=nil
				local status=if b.off then "OFF" elseif on then "ONLINE" else C.copy[power.reason[b.uid]] or "NEEDS POWER OR STAFF"
				if on and b.id==R.relay then status=C.copy.GridReach.." "..R.reach(b.tier).." m"
				elseif on and b.id>=10 and b.id<=12 then status=C.copy.GridIdle end
				local maxHp=R.structureHP(t,C.buildings,b.id,b.tier)
				local cost=R.repairCost(b.hp,maxHp)
				local repair=if cost>0 then "Repair / "..cost else "Repair"
				label(f,8,y+30,340,23,math.ceil(b.hp).."/"..maxHp.." HP    "..status,15,if on and b.hp*2>=maxHp then green else amber)
				if b.id==R.cargo then
					button(f,353,y+13,122,36,repair,send("Service",b.uid,"Repair"))
					continue
				end
				if R.plot(b.id) then
					if b.tier==3 then
						label(f,8,y+56,695,30,C.copy.PlotMax,16,green)
					elseif t.day==60 or t.won then
						label(f,8,y+56,695,30,C.copy.ShiftNoDay,16,dust)
					else
						local reason=power.plots[b.uid]
						local working=reason=="PlotProgress"
						local tint=if working then green elseif b.assigned then amber else dust
						local steps=R.plotDays(b.tier)
						for k=1,steps do
							rect(f,9+(k-1)*33,y+69,28,6,tint,if k<=(b.dawns or 0) then 0 else .73)
						end
						local message=if working then C.copy.PlotProgress elseif reason then C.copy[reason] else C.copy.PlotHelp
						if working and night.plots[b.uid]~="PlotProgress" then
							message=C.copy.ShiftDelay
							tint=amber
						elseif t.priority==b.uid then
							message=C.copy.ShiftPin.."   /   "..message
						end
						label(f,114,y+56,570,30,message,16,tint)
						label(f,606,y+56,75,30,(b.dawns or 0).." / "..steps,16,tint,true,right)
						local verb=if b.assigned then "Release" else "Assign"
						button(f,692,y+55,179,33,C.copy["Plot"..verb],send("Service",b.uid,verb))
					end
				end
				for j,verb in {"Repair","Upgrade",if b.off then "Enable" else "Disable","Remove"} do
					local name=if j==1 then repair elseif j==2 then (if b.tier>=3 then "Max tier" else "Tier + "..row[4]*b.tier) else verb
					if j~=4 or s.leader then button(f,353+(j-1)*132,y+13,122,36,name,send("Service",b.uid,verb,if j==2 then b.tier+1 else nil)) end
				end
			end
		elseif page=="Trade" then
			Exchange.draw(panel,s,ctx,books,function() books=not books draw() end)
		elseif page=="Crew" then
			local offer=R.reliefOffer(t,p)
			local f=rail(panel,352+#t.crew*43+(if offer then 65 else 0))
			for i,order in C.orders do button(f,5+(i-1)*221,3,210,38,order,send("Order",i),t.order==i) end
			label(f,5,51,870,28,"Secure districts to recruit companions. Contract guards are available in Pack.",16,dust)
			local y=87
			if offer then
				local W=C.copy
				local text=if t.relief then W.WattzHere elseif offer=="WattzDay" then W.WattzDay:format(R.reliefPrice) else W.WattzCall
				local enabled=offer=="WattzBuy"
				local cmd=if enabled or offer=="WattzShort" then W[offer]:format(R.reliefPrice) else nil
				local day,attempt=t.day,t.attempt
				local entry=card(f,y,W.WattzPair,text,if enabled then cmd else nil,function()
					ctx.send("Relief",{day=day,attempt=attempt})
				end,enabled)
				entry.Name="WattzOffer"
				if not enabled then
					local caption=if offer=="WattzPaid" then W.WattzPaid else cmd or C.phases[3]
					label(entry,686,5,185,41,caption,17,if t.relief then green else amber,true,center).Name="Status"
				end
				y+=65
			end
			for i,l in C.locations do
				if l.ally then
					local hired=false
					for _,u in t.crew do if u.kind==l.ally then hired=true end end
					card(f,y,l.person.."   /   "..l.ally,l.name.."    /    "..l.reward,if hired then "In squad" elseif not t.claimed[i] then "Track district" else R.price(p,40).." caps",
						function()
							if hired then return end
							if t.claimed[i] then send("Recruit",i)() else ctx.waypoint(i) ctx.close() end
						end,t.claimed[i] and not hired)
					y+=65
				end
			end
			for i,u in t.crew do label(f,6,y+(i-1)*43,866,42,u.name.."    /    "..(if u.paid then C.copy.GuardDue:format(R.wages) else "Ally"),17,green,true) end
		elseif page=="Pacts" then
			require(script.Parent.Pacts).draw(panel,s,ctx)
		elseif page=="Skills" then
			local class=C.classes[p.class]
			local who=if class then class.name else "Crew"
			label(panel,5,0,888,28,("%s  /  LEVEL %d   %d of %d XP   /   %d attribute points   %d perks"):format(who,p.level,p.xp,R.nextXP(p),p.points,p.perkPoints),17,paper,true)
			for i,name in C.stats do
				local y=37+(i-1)*55
				label(panel,6,y,292,24,name.."    "..p.stats[i].." / 10",18,green,true)
				label(panel,6,y+24,289,22,C.bonuses[i],15,dust)
				button(panel,304,y+3,49,39,"+",send("Stat",i),p.points>0 and p.stats[i]<10)
			end
			rect(panel,368,40,1,376,dim)
			local f=rail(rect(panel,386,37,510,383,ink,1),12*55)
			for i,perk in C.perks do
				local y=(i-1)*55
				label(f,0,y,353,25,perk[1],17,if p.perks[i] then green else paper,true)
				label(f,0,y+25,351,23,perk[2],15,dust)
				button(f,352,y+4,140,36,if p.perks[i] then "Learned" else "Unlock",send("Perk",i),p.perkPoints>0 and not p.perks[i])
			end
		elseif page=="Decisions" then
			ending=logbook(panel,s,ctx,function() api.open("Folio") end,#entries)
		else
			local keys={
				"WASD  Move    /    Shift  Sprint    /    C  Crouch    /    E  Interact    /    H  Medkit",
				"Click  Fire    /    RMB  Aim    /    R  Reload    /    1–5  Equip    /    F  Exit vehicle",
				"B  Build    /    T  Yard    /    M  Map    /    K  Status    /    J  Crew    /    P  Radio",
				"V  Pack    /    G  Vote to advance    /    L  Guide    /    Tab  Wrist    /    Q  Close",
				"Deposit scrap at the yard. Wake Ticket, patch the shed and hold through day 60.",
				C.copy.WorkshopKeys,
			}
			for i,line in keys do label(panel,5,(i-1)*30,885,28,line,16,if i<=4 then paper else dust,i<=4) end
			for i,key in {"fov","shake","sensitivity","volume"} do
				local ranges={{60,100,5},{0,1,.25},{.25,2,.25},{0,1,.25}}
				local r=ranges[i]
				button(panel,5+(i-1)*222,192,211,39,string.upper(key).."  "..ctx.settings[key],function()
					local value=ctx.settings[key]+r[3]
					ctx.settings[key]=if value>r[2] then r[1] else value
					draw()
				end)
			end
			if Studio and s.leader then
				label(panel,5,246,880,30,"STUDIO SAVE    /    Export and copy the code to resume this campaign.",16,green,true)
				saveBox=Instance.new("TextBox")
				saveBox.ClearTextOnFocus=false
				saveBox.PlaceholderText="Paste a campaign code here to restore"
				saveBox.Text=cached
				saveBox.Font=Enum.Font.Code
				saveBox.TextSize=16
				saveBox.TextColor3=paper
				saveBox.BackgroundColor3=ink
				saveBox.BorderSizePixel=0
				saveBox.TextTruncate=Enum.TextTruncate.AtEnd
				saveBox.Position=UDim2.fromOffset(6,285)
				saveBox.Size=UDim2.fromOffset(878,46)
				saveBox.Parent=panel
				YM.rim(saveBox,dim)
				button(panel,6,348,182,42,"Export code",send("Export"),true)
				button(panel,200,348,228,42,"Restore campaign",function() ctx.send("Import",{code=saveBox.Text}) end)
			end
		end
	end

	roster=Roster.new(ctx,draw,function()
		if api.page=="Identity" then api.open("Town") else ctx.close() end
	end)
	function api.tune(id) panel:SetAttribute("PactChannel",id) end
	-- A receiver or a detached map can still hold an old campaign's pins
	-- and callbacks after the shell closes. Discard both on import.
	function api.reset()
		if chartRoot then chartRoot:Destroy() end
		chartRoot,chartUpdate,ending,selected=nil,nil,nil,nil
		panel:SetAttribute("PactChannel",nil)
		bar:ClearAllChildren()
		panel:ClearAllChildren()
	end
	function api.open(page)
		if not ctx.state() then return end
		api.page=page
		books=false
		projects=false
		if isForm() then roster.begin(page=="Identity") end
		shell.open()
		last=nil
		draw()
		-- Remember the view we just drew. An immediate rename response
		-- must compare against it even if no periodic update came first.
		api.refresh(ctx.state())
	end
	function api.papers(data)
		entries=data.entries
		if data.open then
			selected=data.open
			api.open("Folio")
		elseif api.page=="Folio" or api.page=="Decisions" then draw() end
	end
	function api.key(key)
		if api.page=="Town" and projects and key=="Backspace" then projects=false draw() return true end
		if api.page=="Decisions" and ending and (key=="Return" or key=="KeypadEnter") then ending.Visible=not ending.Visible return true end
		if api.page=="Folio" then
			if key=="Backspace" then api.open("Decisions") return true end
			local i=table.find({"One","Two","Three","Four","Five","Six"},key)
			if i then
				for _,entry in entries do if entry.id==i then selected=i draw() break end end
				return true
			end
		end
		if isForm() then roster.key(key) return true end
		return false
	end
	function api.code(value)
		cached=value
		if saveBox then
			saveBox.Text=value
			saveBox:CaptureFocus()
			saveBox.CursorPosition=#value+1
			saveBox.SelectionStart=1
		end
	end
	function api.close()
		api.page=nil
		saveBox=nil
		shell.modal.Visible=false
	end
	local function cycle()
		if isForm() then roster.next() return end
		api.open(pages[1+(table.find(pages,api.page) or 0)%#pages])
	end
	shell.exit.Activated:Connect(ctx.close)
	shell.dial.Activated:Connect(cycle)
	for i,b in shell.keys do
		b.Activated:Connect(function()
			if isForm() then
				if i==1 then roster.back()
				elseif i==2 then roster.next()
				else roster.advance() end
			elseif i==1 then api.open("Skills")
			elseif i==2 then api.open("Map")
			elseif i==3 then cycle()
			else api.open("Decisions") end
		end)
	end
	function api.refresh(s)
		if not api.page then return end
		refreshCase(s)
		local t,p=s.town,s.p
		if isForm() then
			local current=tostring(s.leader).."."..tostring(t.difficulty).."."..tostring(p.class)
			if last and last~=current then
				roster.begin(api.page=="Identity")
				draw()
			end
			last=current
			return
		end
		if api.page=="Fieldbook" or api.page=="Folio" then return end
		if api.page=="Map" and chartUpdate then
			chartUpdate(s,false)
			return
		end
		local serial={#t.crew,t.day,t.phase,t.faction,t.order,t.job,t.recipe,t.frameTier,t.pop,t.scrap,p.points,p.perkPoints,p.owned,p.plates,tostring(p.armor),s.vote,t.name or "",t.core,p.meds,p.bag,p.level,p.xp,p.reserve,tostring(s.leader),tostring(t.won),tostring(t.market),tostring(t.generator),tostring(t.shed),R.tier(t),t.allies}
		for i,flag in t.claimed do if flag then table.insert(serial,"C"..i) end end
		if api.page=="Pacts" then table.insert(serial,table.concat({t.allies or 0,t.sponsored or 0,s.voteCount or 0,s.electorate or s.players,table.concat(p.stats,",")},":")) end
		if api.page=="Crew" then
			table.insert(serial,table.concat({p.caps,t.attempt,tostring(t.relief)},","))
			for _,u in t.crew do table.insert(serial,u.name..tostring(u.paid)) end
		end
		if api.page=="Town" or api.page=="Trade" then
			table.insert(serial,tostring(s.payer))
			table.insert(serial,table.concat({s.grid.tech or 0,s.grid.craft or 0,t.call,p.caps,tostring(t.frame),s.grid.power,s.grid.load,s.grid.staff,s.grid.income,t.compact,t.refuge},","))
			for _,b in s.buildings do table.insert(serial,tostring(b.uid).."-"..b.tier..tostring(b.off)..tostring(b.hp).."/"..tostring(b.assigned).."/"..(b.dawns or 0)) end
		end
		if api.page=="Town" then
			table.insert(serial,t.priority or 0)
			for _,b in s.buildings do
				if b.id==R.cargo then table.insert(serial,"tow"..b.uid.."/"..b.rev) end
			end
		end
		if api.page=="Decisions" then
			for _,d in (s.decisions or {}) do table.insert(serial,d.choice or 0) end
		end
		local hash=table.concat(serial,".")
		if last and hash~=last then
			local positions={}
			for _,o in panel:GetDescendants() do if o:IsA("ScrollingFrame") then table.insert(positions,o.CanvasPosition) end end
			draw()
			for _,o in panel:GetDescendants() do if o:IsA("ScrollingFrame") and #positions>0 then o.CanvasPosition=table.remove(positions,1) end end
		end
		last=hash
	end
	return api
end
return Desk
