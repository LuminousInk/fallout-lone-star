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
-- One chart pixel is 46 studs on either axis. The center is a geographic
-- anchor, independent of the extra room reserved for destination names.
local function project(x,z)
 return 284+x/46,211+z/46
end
-- Keep pictograms and the full names off the road network. Numbers link
-- each button to its true coordinate and the dispatch list.
local plaques={{65,213},{65,144},{501,147},{65,282},{501,291},{501,75},{501,363},{501,219},{65,75}}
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
	for i=-5,5 do rect(map,284+i*50,0,1,425,grid) end
	for i=-4,4 do rect(map,0,211+i*50,568,1,grid) end
	-- Half-erased survey contours and the dry creek line.
	for i=0,2 do
		local d=i*9
		route(map,{{0,43+d},{41,47+d},{88,51+d},{123,65+d},{133,83+d},{101,97+d},{86,113+d},{37,113+d},{0,137+d}})
		route(map,{{496+d,0},{457+d,34},{469+d,67},{513+d,74},{523+d,123},{568,138+d}})
		route(map,{{568,325+d},{504,322+d},{479,339+d},{446,345+d},{428,377+d},{452,425+d}})
		route(map,{{0,344+d},{53,329+d},{98,343+d},{137,356+d},{158,399+d},{208,424}})
	end
 -- At county scale the entire main line fits in twenty pixels. Keep the
 -- detailed switch plan in its own inset instead of projecting it over roads.
 route(map,{{project(-468,56)},{project(468,56)}},"rail")
 local inset=rect(map,10,309,147,81,dark)
 inset.Name="YardDetail"
 U.rim(inset,bank)
 label(inset,4,1,139,16,"YARD   /   ×10",12,dust,true,center)
 local function yard(x,z) return 89+x/4.6,36+z/4.6 end
 local rail=rgb(126,202,106)
 local function path(sample,n,color)
  local x,y=yard(sample(0))
  for k=1,n do
   local nx,ny=yard(sample(k/n))
   stroke(inset,x,y,nx,ny,1.3,color)
   x,y=nx,ny
  end
 end
 path(function(u) return -390+634*u,56 end,1,rail)
 TrackPlan.each(function(key,sample,segments)
  if key~="Through line" then path(sample,math.min(segments,6),rail) end
 end,function() end)
 path(function(u) return 45*math.sin(2*math.pi*u),-44-45*math.cos(2*math.pi*u) end,24,bank)
 path(function(u) return 0,1-90*u end,1,rail)
 local localPin=rect(inset,0,0,6,6,U.warning,0,3)
 localPin.Name="YardPosition"
 -- One grid interval on the scale bar is 2,300 studs.
 stroke(map,173,375,223,375,2,dust)
 for _,x in {173,223} do stroke(map,x,370,x,378,2,dust) end
 label(map,162,350,92,18,"2,300 STUDS",12,dust,true,center)
 local bed={}
 for i=1,#wash,4 do table.insert(bed,{project(wash[i].x,wash[i].z)}) end
 route(map,bed,"wash")
 local chartRoads=table.clone(routes)
 table.insert(chartRoads,Highways.mineral())
 for _,road in chartRoads do
  local n=math.ceil(road.d/290)
  local points={}
  for j=0,n do
   local x,z=Highways.sample(road,road.d*j/n)
   table.insert(points,{project(x,z)})
  end
  route(map,points,if road.w==17 then "dirt" else "road")
 end
 local cut=Highways.divide(routes)
 for t=0,cut.d-80,160 do
  local x,z=Highways.sample(cut,t)
  local u,v=Highways.sample(cut,t+80)
  local a,b=project(x,z)
  local c,d=project(u,v)
  stroke(map,a,b,c,d,1,dust)
 end
 local mx,my=project(6900,-6900)
 rect(map,mx-3,my-3,7,7,dust)
 label(map,mx-93,my+4,105,18,"FORT WORTH",12,dust,true,center)
 for _,site in excursions do
  local x,y=project(site.x,site.z)
  local a,b=project(site.nodes[1].x,site.nodes[1].z)
  stroke(map,a,b,x,y,1,dust)
  rect(map,x-2,y-2,5,5,dust).Rotation=45
  rect(map,x-1,y-1,3,3,dark).Rotation=45
 end
 for i,cross in fords do
  local x,y=project(cross.x,cross.z)
  local dx,dy=if i==1 then -44 elseif i==2 then 20 else -19,if i==3 then 22 else 14
  local water=rgb(116,182,162)
  stroke(map,x,y,x+dx,y+dy,1,water)
  rect(map,x-2,y-2,5,5,water).Rotation=45
  label(map,x+dx-10,y+dy-5,20,16,("0%d"):format(i),12,water,true,center)
 end
	label(map,10,0,273,27,"SANTA FE   /   BRAZOS SCORCH",14,dust,true)
	label(map,288,0,269,27,"N O R T H   T E X A S",14,dust,true,right)
	local legend=rect(map,0,393,404,26,dark,1)
	label(legend,12,0,185,26,"+ YOU   ═ RAIL   -- ROAD",14,dust)
	label(legend,202,0,61,26,"·· LINK",14,rgb(239,165,77))
	label(legend,269,0,69,26,"◇ TRAIL",14,dust)
	label(legend,343,0,60,26,"~ WASH",14,rgb(116,182,162))
	label(map,416,393,140,26,"SHEET  07-39",14,dust,true,right)
	stroke(map,412,38,412,73,1.6,glow)
	stroke(map,412,38,406,52,1.7,glow)
	stroke(map,412,38,418,52,1.7,glow)
	label(map,399,73,26,15,"N",15,glow,true,center)
	local points={}
	local function name(i)
		if i==1 and s.town.name and s.town.name~="" then return s.town.name end
		return C.locations[i].name
	end
	for i,l in C.locations do
		local x,y=project(l.x,l.z)
		-- Keep adjacent destinations readable without moving their waypoints.
  local px,py=x,y
  x,y=table.unpack(plaques[i])
  local code=("%02d"):format(i)
  local marker=Instance.new("TextButton")
  marker.Name="MapPin"..i
  marker.Size=UDim2.fromOffset(26,22)
  marker.Position=UDim2.fromOffset(math.round(px)-13,math.round(py)-11)
  marker.BorderSizePixel=0 marker.BackgroundColor3=dark
  marker.Text=code marker.TextSize=15 marker.Font=Enum.Font.Code
  marker.TextColor3=glow marker.Parent=map
  U.rim(marker,bank)
  label(map,x-60,y-34,24,20,code,15,dust,true,center).Name="Key"..i
  local icon=rect(map,x-34,y-47,68,48,dark,.12)
  symbol(icon,l.key,U.paper)
		local cap=126
		local tag=label(map,math.clamp(x-cap/2,2,566-cap),y+3,cap,19,string.upper(name(i)),15,glow,true,center)
		tag.Name="DistrictLabel"..i
		tag.BackgroundColor3=dark tag.BackgroundTransparency=.02
		tag.TextScaled=true
  local constraint=Instance.new("UITextSizeConstraint")
  constraint.MaxTextSize=15 constraint.MinTextSize=10 constraint.Parent=tag
		local hit=Instance.new("TextButton")
		hit.Name=l.name
		hit.Size=UDim2.fromOffset(86,68)
		hit.Position=UDim2.fromOffset(x-43,y-46)
		hit.Text="" hit.BackgroundTransparency=1 hit.Parent=map
		points[i]={tag=tag,hit=hit,marker=marker}
	end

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
	me.Name="CountyPosition"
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

		for j,p in points do
			p.tag.BackgroundColor3=if j==i then glow else dark
			p.tag.TextColor3=if j==i then ink else glow
			p.marker.BackgroundColor3=if j==i then U.warning else ink
			p.marker.TextColor3=p.tag.TextColor3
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
	for i,item in points do
  local function choose() selectStop(i) end
  item.hit.Activated:Connect(choose)
  item.marker.Activated:Connect(choose)
 end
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
				-- The call and discovery can both be active near the depot.
				slip.Position=UDim2.fromOffset(151-call.Position.X.Offset,33-call.Position.Y.Offset)
				if leader then leader:Destroy() end
				leader=stroke(call,slip.Position.X.Offset+47,slip.Position.Y.Offset+24,4,4,1,U.warning,.62)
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
			stroke(surveyPin,3,3,48,-151,1,U.warning,.62)
			local tag=button(surveyPin,12,-175,73,23,point.name,function()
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
		local u,w=yard(v.X,v.Z)
		localPin.Visible=u>=4 and u<=143 and w>=18 and w<=77
		if localPin.Visible then localPin.Position=UDim2.fromOffset(math.round(u)-3,math.round(w)-3) end
		me.Position=UDim2.fromOffset(math.clamp(math.round(x)-7,3,550),math.clamp(math.round(y)-7,2,409))
		local props=workspace:FindFirstChild("Interactives")
		for i,row in Road.slots do
			local car=s.town[row.key] and Road.model(props,row)
			local pin=pins[i]
			pin.Visible=not not car
			if car then
				local p=car.PrimaryPart.Position
				local u,vv=project(p.X,p.Z)
				pin.Position=UDim2.fromOffset(math.clamp(math.round(u)-2,22,541),math.clamp(math.round(vv)-2,2,390))
				if keys[i] then
					local text=C.copy["MotorPin"..row.name]
					keys[i].Text=text.."  "..math.round((p-v).Magnitude).." ST"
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
