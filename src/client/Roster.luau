--!nonstrict
-- Player choices remain local drafts until the server accepts the manifest.
local YM=require(script.Parent.Yardmaster)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Roster={}
local rect,label,button=YM.rect,YM.label,YM.button
local ink,green,soft,dim,paper=YM.ink,YM.phosphor,YM.soft,YM.dim,YM.paper
local center,right=Enum.TextXAlignment.Center,Enum.TextXAlignment.Right
local function paragraph(frame,x,y,w,h,str,size,col)
	local t=label(frame,x,y,w,h,str,size,col)
	t.TextWrapped=true
	t.TextYAlignment=Enum.TextYAlignment.Top
	return t
end
local function color(i)
	return Color3.fromHex(C.colors[i] or C.colors[1])
end

local function flag(panel,x,y,d)
	local surface=rect(panel,x,y,309,172,color(d.flagBase))
	local fill=Instance.new("UIGradient")
	fill.Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0,Color3.fromRGB(134,124,114)),
		ColorSequenceKeypoint.new(.17,Color3.fromRGB(251,252,250)),
		ColorSequenceKeypoint.new(.46,Color3.fromRGB(174,180,171)),
		ColorSequenceKeypoint.new(.79,Color3.fromRGB(237,245,234)),
		ColorSequenceKeypoint.new(1,Color3.fromRGB(185,188,182)),
	})
	fill.Rotation=11 fill.Parent=surface
	YM.rim(surface,dim,2)
	for _,n in {10,160} do rect(surface,0,n,309,2,ink,.58) end
	rect(surface,9,0,2,172,ink,.51)
	for _,n in {20,145} do rect(surface,6,n,8,8,paper,.25,4) end
	local symbol=label(surface,0,-2,309,172,C.emblems[d.flagMark],108,color(d.flagInk),false,center)
	symbol.Font=Enum.Font.GothamBlack
	symbol.TextStrokeTransparency=.7 symbol.TextStrokeColor3=ink
	for i=1,39 do rect(surface,0,i*4+3,309,1,ink,.88) end
	return function()
		surface.BackgroundColor3=color(d.flagBase)
		symbol.TextColor3=color(d.flagInk)
		symbol.Text=C.emblems[d.flagMark]
	end
end

local function classPage(panel,d:any,s:any,select,proceed,cancel)
	local locked=(s.p.class or 0)>0
	local setup=s.leader and not locked and s.town.name==""
	label(panel,4,1,324,27,"CHOOSE A CLASS    /    1–9",17,soft,true)
	for i,c in C.classes do
		local b=button(panel,5,37+(i-1)*43,323,37,("  %d   %s"):format(i,string.upper(c.name)),function() select(i) end,d.id==i)
		b.TextXAlignment=Enum.TextXAlignment.Left
		b.TextSize=18
		if locked and d.id~=i then b.TextTransparency=.58 end
	end
	rect(panel,345,5,1,414,dim)
	local selected=C.classes[d.id]
	local c=selected or C.classes[1]
	label(panel,365,0,513,27,if locked then "CLASS ON FILE" else "CREW MANIFEST   /   BRAZOS SCORCH",17,soft,true)
	label(panel,365,34,510,44,string.upper(c.name),31,paper,true)
	paragraph(panel,365,82,510,62,c.line,18,green)
	paragraph(panel,365,148,510,49,c.trait,17,YM.warning)
	rect(panel,365,203,515,1,dim)
	label(panel,365,209,511,26,if setup then "DIFFICULTY" else "DIFFICULTY   /   LEADER'S CHOICE",16,soft,true)
	for j,tier in C.difficulties do
		local b=button(panel,365+(j-1)*174,239,166,37,string.upper(tier.name),function()
			if setup then d.difficulty=j select(d.id) end
		end,j==d.difficulty)
		b.TextSize=16
	end
	paragraph(panel,365,289,510,67,C.difficulties[d.difficulty].detail,17,soft)
	button(panel,365,369,143,46,"BACK",cancel)
	button(panel,520,369,358,46,if setup then "NEXT   /   NAME YOUR TOWN   >" else "SIGN ON   /   ENTER",proceed,true).Name="Continue"
end

local function flagPage(panel,d,s,editing,proceed,cancel)
	local editable=s.leader and not s.town.won
	local nextText=if editing then "SAVE CHANGES" else "SIGN ON   /   ENTER"
	label(panel,8,1,472,26,"SETTLEMENT NAME    /    1–24 CHARACTERS",17,soft,true)
	local box=Instance.new("TextBox")
	box.Name="Settlement name"
	box.Position=UDim2.fromOffset(9,33)
	box.Size=UDim2.fromOffset(482,48)
	box.BackgroundColor3=Color3.fromRGB(17,46,28)
	box.BorderSizePixel=0
	box.ClearTextOnFocus=false
	box.PlaceholderText="Type a name for your settlement"
	box.PlaceholderColor3=Color3.fromRGB(113,169,110)
	box.Text=d.name
	box.TextColor3=paper
	box.TextSize=21
	box.TextEditable=editable
	box.Font=Enum.Font.Code
	box.Parent=panel
	YM.rim(box,soft)
	rect(panel,513,5,1,410,dim)
	label(panel,534,1,346,26,"YARD COLORS   /   LIVE PREVIEW",17,soft,true,center)
	local updateFlag=flag(panel,554,42,d)
	local title=label(panel,531,227,350,31,"",22,paper,true,center)
	title.TextTruncate=Enum.TextTruncate.AtEnd
	local help=paragraph(panel,547,277,333,79,if editable then "The name and flag belong to the whole crew. You can change them later under Yard." else "The crew leader can change this settlement's name and flag.",16,soft)
	help.TextXAlignment=center
	local function rename()
		d.name=box.Text
		local str=box.Text:match("^%s*(.-)%s*$")
		title.Text=if #str==0 then "—" else string.upper(str)
	end
	box:GetPropertyChangedSignal("Text"):Connect(rename)
	rename()
	local swatches={}
	local function update()
		updateFlag()
		for _,entry in swatches do
			local on=d[entry.attr]==entry.id
			entry.outline.Color=if on then paper else dim
			entry.outline.Thickness=if on then 3 else 1
			if entry.attr=="flagMark" then
				entry.text.TextColor3=if on then ink else green
				entry.text.BackgroundColor3=if on then green else ink
			end
		end
	end
	for j,field in {"flagBase","flagInk","flagMark"} do
		local items=if j==3 then C.emblems else C.colors
		local width=math.min(63,math.floor(488/#items))
		local y=98+(j-1)*89
		label(panel,9,y,485,23,({"FIELD COLOR","EMBLEM COLOR","SYMBOL"})[j],16,soft,true)
		for i,value in items do
			local b=Instance.new("TextButton")
			b.Name=field..tostring(i)
			b.Position=UDim2.fromOffset(11+(i-1)*width,y+29)
			b.Size=UDim2.fromOffset(width-10,42)
			b.Text=if j==3 then value else ""
			b.BackgroundColor3=if j==3 then ink else color(i)
			b.TextColor3=green
			b.Font=Enum.Font.GothamBlack
			b.TextSize=24
			b.BorderSizePixel=0
			b.Parent=panel
			local rim=YM.rim(b,dim)
			table.insert(swatches,{attr=field,id=i,outline=rim,text=b})
			b.Activated:Connect(function()
				if not editable then return end
				-- Swapping the two swatches preserves contrast when colors match.
				local old=d[field]
				if j==1 and i==d.flagInk then d.flagInk=old end
				if j==2 and i==d.flagBase then d.flagBase=old end
				d[field]=i
				update()
			end)
		end
	end
	update()
	button(panel,9,370,196,45,"BACK",cancel)
	if editable then
		button(panel,540,370,335,45,nextText,proceed,true).Name=if editing then "Save identity" else "Deploy"
	end
end

function Roster.new(ctx,redraw,cancel)
	local r:any={}
	local lastAction=-100
	local function advance()
		local s=ctx.state()
		if not s then return end
		local d=r.draft
		local locked=(s.p.class or 0)>0
		if r.stage==1 and s.leader and not locked and s.town.name=="" then
			r.stage=2
			redraw()
			return
		end
		if os.clock()-lastAction<.8 then return end
		local actions={id=d.id}
		if r.editing and (not s.leader or s.town.won) then cancel() return end
		if s.leader and (r.editing or not locked and s.town.name=="") then
			local cleaned=d.name:match("^%s*(.-)%s*$")
			if cleaned=="" then ctx.notify("Enter a name for your settlement.") return end
			if #cleaned>24 or cleaned:find("[^%w %-'%.]") or not cleaned:find("%w") then
				ctx.notify("Use 1–24 letters, digits, spaces, periods, hyphens or apostrophes.")
				return
			end
			actions.name=cleaned
			actions.flagBase=d.flagBase
			actions.flagInk=d.flagInk
			actions.flagMark=d.flagMark
			if not r.editing then actions.difficulty=d.difficulty end
		end
		lastAction=os.clock()
		if r.editing then
			if s.leader then ctx.send("Identity",actions) end
			cancel()
		else
			ctx.send("Deploy",if locked then {} else actions)
		end
	end
	local function back()
		if not r.editing and r.stage==2 then r.stage=1 redraw() else cancel() end
	end
	local function select(i)
		local s=ctx.state()
		if C.classes[i] and (s.p.class or 0)==0 then r.draft.id=i end
		redraw()
	end
	function r.begin(editing)
		local s=ctx.state()
		local t=s.town
		local last=r.draft
		r.editing=editing
		r.stage=if editing then 2 else 1
		r.draft={
			id=if (s.p.class or 0)>0 then s.p.class else 1,
			difficulty=t.difficulty or 2,name=t.name or "",
			flagBase=t.flagBase or 1,flagInk=t.flagInk or 2,flagMark=t.flagMark or 1,
		}
		if not editing and last and (s.p.class or 0)==0 then r.draft=last end
	end
	function r.draw(nav,panel)
		local s=ctx.state()
		if not s.leader then r.draft.difficulty=s.town.difficulty or 2 end
		label(nav,8,0,460,31,if r.editing then "SETTLEMENT   /   COLORS" else "CREW REGISTRATION",21,paper,true)
		label(nav,481,0,409,31,if r.editing then "ROUNDHOUSE AUTHORITY" elseif r.stage==1 then "01   /   YOUR CLASS" else "02   /   YOUR SETTLEMENT",18,soft,true,right)
		if r.stage==1 then classPage(panel,r.draft,s,select,advance,back)
		else flagPage(panel,r.draft,s,r.editing,advance,back) end
	end
	local numbers={"One","Two","Three","Four","Five","Six","Seven","Eight","Nine"}
	function r.key(k)
		local id=table.find(numbers,k)
		if k=="Return" or k=="KeypadEnter" then advance()
		elseif k=="Backspace" or k=="Q" then back()
		elseif id and r.stage==1 then select(id) end
	end
	r.advance=advance
	r.back=back
	function r.next()
		if r.stage==1 then select((r.draft.id%#C.classes)+1)
		elseif ctx.state().leader then
			r.draft.flagMark=(r.draft.flagMark%#C.emblems)+1
			redraw()
		end
	end
	return r
end
return Roster
