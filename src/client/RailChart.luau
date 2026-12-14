--!nonstrict
-- The 9's receiver draws a local survey from the same coordinates as the world.
local U=require(script.Parent.Yardmaster)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Road=require(game:GetService("ReplicatedStorage").Shared.Road)
local Rules=require(game:GetService("ReplicatedStorage").Shared.Rules)
local TrackPlan=require(game:GetService("ReplicatedStorage").Shared.TrackPlan)
local Highways=require(game:GetService("ReplicatedStorage").Shared.Highways)
local routes=Highways.routes(C.locations)
local wash=Highways.wash()
local fords=Highways.fords(routes,wash)
local excursions=Highways.excursions(routes)
local Chart={}
local rect,label,stroke,button=U.rect,U.label,U.stroke,U.button
local rgb=Color3.fromRGB
local dark,glow,ink,dust=rgb(8,29,17),U.phosphor,U.ink,U.soft
local grid,bank=rgb(22,55,30),rgb(41,84,43)
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function survey(x,z)
	return 283+x*.696,214+z*.471
end

local function project(x,z)
 return survey(x/C.countyScale,z/C.countyScale)
end
local function route(p,nodes,mode)
	local color=if mode=="rail" then rgb(106,189,93) elseif mode=="road" then rgb(77,156,83)
  elseif mode=="dirt" then rgb(239,165,77) elseif mode=="wash" then rgb(116,182,162) else bank
	for i=2,#nodes do
		local a,b=nodes[i-1],nodes[i]
		local x,y,X,Y=a[1],a[2],b[1],b[2]
		local d=math.max(.01,((x-X)^2+(y-Y)^2)^.5)
		local dx,dy=(X-x)/d,(Y-y)/d
		if mode=="rail" then
			for _,s in {-1,1} do
				stroke(p,x+dy*s*2,y-dx*s*2,X+dy*s*2,Y-dx*s*2,1.8,color)
			end
			for q=4,d,7 do
				local cx,cy=x+q*dx,y+q*dy
				stroke(p,cx-dy*4,cy+dx*4,cx+dy*4,cy-dx*4,1.8,color)
			end
		elseif mode=="wash" then
			stroke(p,x,y,X,Y,1.8,color,.12)
		elseif mode=="dirt" then
			for q=0,d-1,5 do
				local stop=math.min(q+2.5,d)
				stroke(p,x+q*dx,y+q*dy,x+stop*dx,y+stop*dy,2,color)
			end
		elseif mode=="road" then
			for q=1,d-2,10 do
				local endAt=math.min(q+6,d)
				stroke(p,x+q*dx,y+q*dy,x+endAt*dx,y+endAt*dy,2,color)
			end
		else
			stroke(p,x,y,X,Y,1,color,.34)
		end
	end
end

local function symbol(p,name,c)
	local function l(x,y,X,Y)
		stroke(p,x+34,y+45,X+34,Y+45,2.6,c)
	end
	local function path(nodes)
		for i=3,#nodes,2 do l(nodes[i-2],nodes[i-1],nodes[i],nodes[i+1]) end
	end
	local function box(x,y,w,h)
		path({x,y,x+w,y,x+w,y+h,x,y+h,x,y})
	end
	local function mast(x,y,w,h)
		path({x-w*.5,y,x-2,y-h,x+2,y-h,x+w*.5,y})
		l(x-w*.36,y-h*.4,x+w*.36,y-h*.4)
		l(x-w*.45,y,x+w*.35,y-h*.4)
		l(x+w*.45,y,x-w*.35,y-h*.4)
		l(x-w*.35,y-h*.4,x+w*.22,y-h*.7)
		l(x+w*.35,y-h*.4,x-w*.22,y-h*.7)
	end
	if name=="perdido" then
		box(-28,-15,19,15)
		path({-26,-15,-26,-32,-21,-32,-21,-15})
		path({-16,-15,-16,-22,-12,-22,-12,-15})
		l(-26,-25,-22,-25)
		mast(0,0,14,28)
		box(10,-11,18,11)
		path({10,-11,15,-16,23,-16,28,-11})
		l(13,-6,26,-6)
 elseif name=="rustmaw" then
  path({-29,-19,-20,-19,-20,-12,-13,-12,-13,-6,20,-6,20,-12,29,-12})
  path({-12,-21,16,-17,8,-38,-12,-21,8,-25,16,-17})
  for i=0,7 do
   local a,b=i*math.pi/4,(i+1)*math.pi/4
   l(-16+11*math.cos(a),-24+11*math.sin(a),-16+11*math.cos(b),-24+11*math.sin(b))
   if i%2==0 then l(-16,-24,-16+11*math.cos(a),-24+11*math.sin(a)) end
  end
  box(2,-17,17,10)
 elseif name=="loop" then
  path({-29,-30,-13,-30,11,-23,29,-23})
  path({-29,-24,-14,-24,10,-17,29,-17})
  path({-27,-9,0,-9,29,-14})
  for _,x in {-20,17} do l(x,-8,x,0) l(x+5,-8,x+5,0) end
  l(-11,-22,-11,-10) l(7,-17,7,-11)
 elseif name=="wattz" then
  box(-25,-17,50,17)
  for i=-1,1 do box(i*16-5,-11,10,11) end
  path({-6,-17,-11,-27,-2,-39,10,-39,15,-30,10,-17})
  path({6,-37,-2,-28,7,-28,0,-20})
 elseif name=="webb" then
		path({-27,0,-27,-8,-23,-16,-18,-20,-11,-22,5,-22,13,-19,18,-14,21,-7,21,0})
		path({-10,-22,-5,-18,0,-9,0,0})
		box(-22,-9,17,9)
		l(11,-10,30,-10)
		path({13,-10,7,-15,11,-9,10,-6,21,-6,26,-8,26,-11})
		l(21,-15,21,0)
 elseif name=="phantom" then
		path({-28,0,-21,-5,-16,-4,-10,-9,10,-9,14,-5,19,-7,26,0})
		mast(0,-9,15,24)
		l(0,-33,0,-39)
		for _,s in {-1,1} do
			path({8*s,-39,10*s,-35,8*s,-31})
			path({13*s,-42,17*s,-35,13*s,-28})
		end
 elseif name=="sinkhole" then
		path({-28,-5,-13,-17,-7,-14,0,-18,6,-11,14,-14,27,-5})
		for j=1,2 do
			for i=-1,1 do path({i*16-7,j*5-10,i*16,j*5-13,i*16+7,j*5-10}) end
		end
 elseif name=="mission" then
  path({-25,0,-25,-17,-12,-17,-12,-24,-6,-24,-6,-29,0,-33,6,-29,6,-24,12,-24,12,-20,25,-20,25,0})
  path({-7,0,-7,-10,0,-15,7,-10,7,0})
  path({12,-20,12,-30,19,-36,25,-30,25,-20})
  l(0,-42,0,-34) l(-4,-39,4,-39)
  l(-19,-11,-19,-6) l(19,-13,19,-8)
	else
		-- Three open bays and a rail signal.
		path({-19,0,-19,-16,4,-24,28,-16,28,0})
		for i=0,2 do box(i*15-16,-12,10,12) end
		l(-25,0,-25,-33)
		box(-29,-37,8,12)
		l(-25,-34,-25,-33) l(-25,-30,-25,-29)
	end
	l(-31,0,31,0)
end

function Chart.draw(panel,s,ctx)
	local map=rect(panel,0,0,568,425,dark)
	map.Name="Brazos district chart"
	map.ClipsDescendants=false
	U.rim(map,U.dim)
	for i=1,13 do rect(map,i*41,0,1,425,grid) end
	for i=1,10 do rect(map,0,i*40,568,1,grid) end
	-- Half-erased survey contours and the dry creek line.
	for i=0,2 do
		local d=i*9
		route(map,{{0,43+d},{41,47+d},{88,51+d},{123,65+d},{133,83+d},{101,97+d},{86,113+d},{37,113+d},{0,137+d}})
		route(map,{{496+d,0},{457+d,34},{469+d,67},{513+d,74},{523+d,123},{568,138+d}})
		route(map,{{568,325+d},{504,322+d},{479,339+d},{446,345+d},{428,377+d},{452,425+d}})
		route(map,{{0,344+d},{53,329+d},{98,343+d},{137,356+d},{158,399+d},{208,424}})
	end
 -- Keep both parallel yard runs and the lead in world coordinates.
 local function trace(nodes,mode)
  local pts={}
  for _,node in nodes do table.insert(pts,{survey(node[1],node[2])}) end
  route(map,pts,mode)
 end
 -- Draw the full main at the two edges. Switch to a single stroke per
 -- track through the classification yard so all six lines stay distinct.
 trace({{-406,56},{-295,56}},"rail")
 trace({{178,56},{405,56}},"rail")
 local rail=rgb(126,202,106)
 local function path(sample,n,color)
  local x,y=survey(sample(0))
  for k=1,n do
   local nx,ny=survey(sample(k/n))
   stroke(map,x,y,nx,ny,2,color)
   x,y=nx,ny
  end
 end
 path(function(u) return -295+473*u,56 end,1,rail)
 TrackPlan.each(function(key,sample,segments)
  if key~="Through line" then path(sample,math.min(segments,6),rail) end
 end,function(x,z)
  local px,py=survey(x,z)
  rect(map,px-2,py-2,4,4,U.paper)
 end)
 for _,v in TrackPlan.buffers do
  local px,py=survey(v[1],v[2])
  rect(map,px-1,py-2,2,5,dust).Rotation=math.deg(math.atan2(.471*math.sin(v[3]),.696*math.cos(v[3])))
 end
 path(function(u) return 45*math.sin(2*math.pi*u),-44-45*math.cos(2*math.pi*u) end,28,bank)
 path(function(u) return 0,1-90*u end,1,rail)
 local bed={}
 for i=1,#wash,4 do table.insert(bed,{project(wash[i].x,wash[i].z)}) end
 route(map,bed,"wash")
 for _,road in routes do
  local n=math.ceil(road.d/290)
  local points={}
  for j=0,n do
   local x,z=Highways.sample(road,road.d*j/n)
   table.insert(points,{project(x,z)})
  end
  route(map,points,if road.w==17 then "dirt" else "road")
 end
 for _,site in excursions do
  local x,y=project(site.x,site.z)
  local a,b=project(site.nodes[1].x,site.nodes[1].z)
  stroke(map,a,b,x,y,1,dust)
  rect(map,x-2,y-2,5,5,dust).Rotation=45
  rect(map,x-1,y-1,3,3,dark).Rotation=45
 end
 for i,cross in fords do
  local x,y=project(cross.x,cross.z)
  local dx,dy=if i==2 then 14 else -20,if i==3 then 20 else 15
  local water=rgb(116,182,162)
  stroke(map,x,y,x+dx,y+dy,1,water)
  rect(map,x-2,y-2,5,5,water).Rotation=45
  label(map,x+dx-10,y+dy-5,20,16,("0%d"):format(i),12,water,true,center)
 end
	label(map,10,0,273,27,"SANTA FE   /   BRAZOS SCORCH",14,dust,true)
	label(map,288,0,269,27,"N O R T H   T E X A S",14,dust,true,right)
	local legend=rect(map,0,393,404,26,dark,1)
	label(legend,12,0,185,26,"+ YOU   ═ RAIL   -- ROAD",14,dust)
	label(legend,202,0,70,26,"·· DIRT",14,rgb(239,165,77))
	label(legend,328,0,76,26,"~ WASH",14,rgb(116,182,162))
	label(map,382,393,174,26,"SHEET  07-39",14,dust,true,right)
	stroke(map,531,38,531,73,1.6,glow)
	stroke(map,531,38,525,52,1.7,glow)
	stroke(map,531,38,537,52,1.7,glow)
	label(map,518,73,26,15,"N",15,glow,true,center)
	local points={}
	local function name(i)
		if i==1 and s.town.name and s.town.name~="" then return s.town.name end
		return C.locations[i].name
	end
	for i,l in C.locations do
		local x,y=project(l.x,l.z)
		-- Keep adjacent destinations readable without moving their waypoints.
  local offset=({[1]={6,-70},[2]={-19,0},[3]={48,-12},[5]={38,-5},[6]={10,7},[8]={-6,54},[9]={-13,9}})[i]
  local px,py=x,y
  if offset then
   x+=offset[1] y+=offset[2]
   stroke(map,px,py,x,y-3,1.6,U.dim)
   rect(map,px-2,py-2,5,5,glow)
  end
  local icon=rect(map,x-34,y-47,68,48,dark,.12)
  symbol(icon,l.key,U.paper)
		local cap=if i==1 then 138 else math.min(166,math.max(98,#name(i)*8.15+9))
		local tag=label(map,math.clamp(x-cap/2,2,566-cap),y+3,cap,19,string.upper(name(i)),15,glow,true,center)
		tag.BackgroundColor3=dark tag.BackgroundTransparency=.02
		tag.TextScaled=true
  local constraint=Instance.new("UITextSizeConstraint")
  constraint.MaxTextSize=15 constraint.MinTextSize=10 constraint.Parent=tag
		local hit=Instance.new("TextButton")
		hit.Name=l.name
		hit.Size=UDim2.fromOffset(86,68)
		hit.Position=UDim2.fromOffset(x-43,y-46)
		hit.Text="" hit.BackgroundTransparency=1 hit.Parent=map
		points[i]={tag=tag,hit=hit}
	end
	local focus=rect(map,0,0,8,8,U.warning)
	focus.Rotation=45
	-- Vehicle roots already replicate to the party. Follow those roots
	-- rather than putting moving coordinates on the campaign stream.
	local pins,keys={},{}
	local function locate(i)
		if not s.town[Road.slots[i].key] then return end
		ctx.waypoint(-i)
		ctx.close()
	end
	for i,row in Road.slots do
		local pin=rect(map,0,0,4,4,U.warning)
		pin.Name="Position"..row.name
		local dx=if i==1 then -12 else 12
		stroke(pin,2,2,dx+2,21,2,U.warning)
		local letter=button(pin,dx-9,11,22,22,row.name:sub(1,1),function() locate(i) end,true)
		letter.TextSize=16
		pins[i]=pin
	end
	local me=rect(map,0,0,13,13,ink,0,7)
	U.rim(me,U.warning,2)
	rect(me,5,1,3,11,U.warning)
	rect(me,1,5,11,3,U.warning)
	local pick=ctx.tracked() or 1
	if not points[pick] then pick=1 end
	local inspector=rect(panel,584,0,312,426,ink,1)
	local travel
	local function restriction()
		return Rules.travelBlock(s.town,pick,s.travelWait,s.car,s.down)
	end
	local function updateTravel()
		local reason=restriction()
		local caption=if reason=="TravelHint" then C.copy.TravelWait:format(s.travelWait)
			elseif reason then C.copy.TravelClosed else C.copy.TravelOpen
		if travel.Text~=caption then travel.Text=caption end
	end
	local function selectStop(i)
		pick=i
		inspector:ClearAllChildren()
		local l=C.locations[i]
		local x,y=project(l.x,l.z)
		focus.Position=UDim2.fromOffset(x-4,y-4)
		for j,p in points do
			p.tag.BackgroundColor3=if j==i then glow else dark
			p.tag.TextColor3=if j==i then ink else glow
		end
		label(inspector,0,0,310,24,"DISPATCH   /   WAYBILL",16,U.soft,true)
		local index=rect(inspector,0,27,310,189,dark,1)
		local step=math.min(29,math.floor(197/#C.locations))
		for j in C.locations do
			local caption=name(j)
			local row=button(index,0,(j-1)*step,310,step-3,
				(" %02d  %s"):format(j,string.upper(caption)),function() selectStop(j) end,i==j)
			row.TextXAlignment=Enum.TextXAlignment.Left
			row.TextSize=math.min(16,step-4)
			row.TextTruncate=Enum.TextTruncate.AtEnd
			if s.town.claimed[j] then
				label(row,278,0,30,step-3,"+",17,if i==j then ink else glow,true,center)
			end
		end
		rect(inspector,0,232,310,1,U.dim)
		local known=s.town.claimed[i]
		local left=s.progress and (s.progress[i] or s.progress[tostring(i)]) or 0
		label(inspector,0,235,310,27,if known then "OPEN LINE" else (if left>0 then left.." HOSTILES" elseif i==7 then "SALVAGE FRAME" else "CLAIM THE MARKER"),17,if known then glow else U.warning,true)
		local note=label(inspector,0,264,304,65,if known then (l.reward or "Your crew unloads supplies near the Roundhouse.") else l.detail,16,U.paper)
		note.TextWrapped=true note.TextYAlignment=Enum.TextYAlignment.Top
		button(inspector,0,335,149,43,"TRACK",function()
			ctx.waypoint(i) ctx.close() ctx.notify("Tracking "..name(i))
		end,true)
		travel=button(inspector,160,335,150,43,C.copy.TravelOpen,function()
			if pick~=i then return end
			local reason=restriction()
			if reason then ctx.notify(C.copy[reason]) return end
			ctx.send("Travel",{id=i})
			ctx.close()
		end,false)
		travel.Name="Travel"
		updateTravel()
		table.clear(keys)
		if s.town.truck or s.town.buggy then
			for slot,row in Road.slots do
				if not s.town[row.key] then continue end
				local title=C.copy["MotorPin"..row.name]
				local btn=button(inspector,(slot-1)*160,388,150,34,title,function() locate(slot) end,ctx.tracked()==-slot)
				btn.Name="Locate"..row.name btn.TextSize=15
				keys[slot]=btn
			end
		else
			label(inspector,0,381,308,41,"Select a stop on the map or index.",15,U.soft).TextWrapped=true
		end
	end
	for i,item in points do item.hit.Activated:Connect(function() selectStop(i) end) end
	selectStop(pick)
	-- This stop has no entry in the public district catalog. Older saves
	-- can close it again even if this sheet stays mounted.
	local surveyPin
	local call=rect(map,0,0,9,9,U.warning)
	call.Name="ExchangePin"
	local slip=button(call,-96,-28,94,24,"",function() ctx.waypoint(99) ctx.close() end)
	slip.TextSize=14
	slip.BackgroundColor3=ink slip.TextColor3=U.warning
	local leader
	local day,stage,phase
	local incoming=rect(map,0,0,12,12,ink,.35,6)
	incoming.Name="NextApproach"
	U.rim(incoming,U.warning,2)
	rect(incoming,4,4,4,4,U.warning)
	local forecast=label(map,8,393,358,26,"",16,U.warning,true,center)
	forecast.Name="RadarCount" forecast.BackgroundColor3=ink forecast.BackgroundTransparency=.04
	local lastScan
	local function move(v)
		if day~=s.town.day or stage~=s.town.call or phase~=s.town.phase then
			day,stage,phase=s.town.day,s.town.call,s.town.phase
			local stop=Rules.callMarker(s.town,C.copy)
			call.Visible=stop~=nil
			if stop then
				local px,py=project(stop.x,stop.z)
				call.Position=UDim2.fromOffset(math.round(px)-4,math.round(py)-4)
				slip.Text=string.upper(stop.name)
				-- The west siding and Loop glyphs sit directly under two road stops.
				local line=if stage==0 then Rules.phone(day).id else 0
				local east=line==6
				local lift=if line==5 then 38 else 28
				slip.Position=if east then UDim2.fromOffset(17,16) else UDim2.fromOffset(-96,-lift)
				if leader then leader:Destroy() end
				leader=stroke(call,if east then 19 else -7,if east then 18 else 20-lift,4,4,2,U.warning)
			end
		end
		local scan=s.radar
		incoming.Visible=scan~=nil forecast.Visible=incoming.Visible legend.Visible=not incoming.Visible
		if scan and lastScan~=scan then
			local x,y=project(scan.x,scan.z)
			incoming.Position=UDim2.fromOffset(math.round(x)-6,math.round(y)-6)
			forecast.Text=("%s  /  %s  %s  %03d°"):format(C.copy.RadarLabel,C.copy.NextLane,Rules.lanes[scan.first],scan.degrees)
		end
		lastScan=scan
		if s.discovery and not surveyPin then
			local point=s.discovery
			local px,py=project(point.x,point.z)
			surveyPin=rect(map,math.round(px)-3,math.round(py)-3,6,6,U.warning)
			surveyPin.Name="DiscoveryPin"
			stroke(surveyPin,3,3,3,-50,2,U.warning)
			local tag=button(surveyPin,-59,-73,73,23,point.name,function()
				if s.discovery then ctx.waypoint(100) ctx.close() end
			end,true)
			tag.TextSize=16
			local function amber()
				tag.BackgroundColor3=U.warning
				tag.TextColor3=ink
			end
			amber()
			tag.MouseLeave:Connect(amber)
		elseif surveyPin and not s.discovery then
			surveyPin:Destroy()
			surveyPin=nil
		end
		local x,y=project(v.X,v.Z)
		me.Position=UDim2.fromOffset(math.clamp(x-7,3,550),math.clamp(y-7,2,409))
		local props=workspace:FindFirstChild("Interactives")
		for i,row in Road.slots do
			local car=s.town[row.key] and Road.model(props,row)
			local pin=pins[i]
			pin.Visible=not not car
			if car then
				local p=car.PrimaryPart.Position
				local u,vv=project(p.X,p.Z)
				pin.Position=UDim2.fromOffset(math.clamp(u-2,22,541),math.clamp(vv-2,2,390))
				if keys[i] then
					local text=C.copy["MotorPin"..row.name]
					keys[i].Text=text.."  "..math.round((p-v).Magnitude).."m"
				end
			end
		end
	end
	move(ctx.pos())
	-- The survey is static. Update the index and selected stop only when the
	-- shared ledger, tracked destination or active raid changes.
	local function refresh(nextState,reopen)
		local change=reopen or nextState.town.phase~=s.town.phase or nextState.town.name~=s.town.name
			or nextState.town.truck~=s.town.truck or nextState.town.buggy~=s.town.buggy
		for j in C.locations do
			if nextState.town.claimed[j]~=s.town.claimed[j] then change=true end
			local a,b=nextState.progress or {},s.progress or {}
			if (a[j] or a[tostring(j)])~=(b[j] or b[tostring(j)]) then change=true end
		end
		s=nextState
		if change then
			points[1].tag.Text=string.upper(name(1))
			local destination=if reopen and points[ctx.tracked()] then ctx.tracked() else pick
			selectStop(destination)
		else
			updateTravel()
		end
		move(ctx.pos())
	end
	return refresh
end
return Chart
