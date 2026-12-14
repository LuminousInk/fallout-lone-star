--!strict
-- One private campaign per settlement owner. Studio never opens DataStoreService.
-- Server code must successfully load a slot (including an empty one) before use.
local Http = game:GetService("HttpService")
local studio = game:GetService("RunService"):IsStudio()
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Rules = require(Shared:WaitForChild("Rules"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local Siege = require(script.Parent.Siege)
local Stock = require(script.Parent.Stock)
local Fleet = require(script.Parent.Fleet)
local Saves = {}
local VERSION = 2
local CODE = "FLS2"
local MAX_BYTES = 512 * 1024
local MAX_CODE = 65536
local loaded: { [number]: string } = {}
-- One candidate per writer. UpdateAsync can commit and then lose all
-- three replies. Only the token we actually offered can be reconciled.
local uncertain: { [number]: string } = {}

local function check(value: any, field: string)
	if not value then error("Invalid campaign field " .. field, 0) end
end
local function num(n: any, low: number, high: number, field: string, fraction: boolean?): number
	check(type(n) == "number" and n >= low and n <= high and (fraction or n % 1 == 0), field)
	return n
end
local function arrayLength(t: any, maxSize: number, field: string): number
	check(type(t) == "table", field)
	local count = 0
	for k in t do
		num(k, 1, maxSize, field)
		count += 1
	end
	check(count == #t, field)
	return count
end
local function scalars(src: any, target: any)
	check(type(src) == "table", "state")
	for k, default in target do
		if type(default) == "number" then
			target[k] = num(src[k], 0, 1e12, k, true)
		elseif type(default) == "boolean" then
			check(type(src[k]) == "boolean", k)
			target[k] = src[k]
		end
	end
end

-- Rebuild from a whitelist. Runtime references, action flags and unexpected
-- fields cannot be imported. JSON has no sparse arrays, so store each perk.
local function person(src: any): any
	local p = Rules.player()
	scalars(src, p)
	num(p.class, 0, #Catalog.classes, "class")
	num(p.level, 1, 1000000, "level")
	num(p.plates, 0, 3, "plates")
	num(p.xp, 0, Rules.nextXP(p) - 1, "experience")
	num(p.owned, 1, #Catalog.weapons, "owned")
	num(p.weapon, 1, p.owned, "weapon")
	check(arrayLength(src.stats, #Catalog.stats, "stats") == #Catalog.stats, "stats")
	for i = 1, #Catalog.stats do
		p.stats[i] = num(src.stats[i], 1, 10, "stat")
	end
	check(arrayLength(src.mags, #Catalog.weapons, "magazines") == #Catalog.weapons, "magazines")
	for i, def in Catalog.weapons do
		p.mags[i] = num(src.mags[i], 0, def.clip, "ammo")
	end
	check(type(src.perks) == "table", "perks")
	for k, v in src.perks do
		num(k, 1, #Catalog.perks, "perk")
		check(type(v) == "boolean", "perk")
	end
	for i = 1, #Catalog.perks do
		p.perks[i] = src.perks[i] == true
	end
	if src.resumeHp~=nil then
		check(p.class>0,"inactive health")
		p.resumeHp=num(src.resumeHp,1,Rules.health(p),"returning health")
	end
	return p
end

local function town(src: any): any
	local t = Rules.town()
	-- Merge Morning and Daylight in campaign codes written by the four-phase build.
	if type(src)=="table" and src.cycle==nil then
		src=table.clone(src)
		src.phase=math.max(1,num(src.phase,1,4,"legacy phase")-1)
		src.cycle=3
	end
	check(type(src)=="table" and src.cycle==3,"cycle")
	if src.reactorTier==nil then
		src=table.clone(src)
		src.reactorTier=if src.generator then 2 else 0
	end
	-- Campaigns created before the discovery log have no collected pages.
	if type(src)=="table" and src.folio==nil then src=table.clone(src) src.folio=0 end
	-- Pre-coalition FLS2 saves used 1/2/3 for sentries, industry and trade.
	if type(src)=="table" and src.allies==nil then
		src=table.clone(src)
		local original=num(src.faction,0,3,"legacy faction")
		src.faction=({2,5,7})[original] or 0
		src.allies=if original==0 then 0 else 2^(src.faction-1)
		src.sponsored=src.allies
		src.pactDays=table.create(7,0)
		if original>0 then src.pactDays[src.faction]=src.pledgeDay end
	end
	local seven=src.regions==nil
	if seven then
		src=table.clone(src)
		src.regions=1
	end
	check(src.regions==1,"region version")
	-- The prior FLS2 record only kept a lifetime loss count. It cannot
	-- establish when the last loss occurred, or imply a visit to the door.
	if src.attempt==nil or src.inspectDay==nil or src.call==nil or src.relief==nil or src.priority==nil then
		src=table.clone(src)
		if src.attempt==nil then src.attempt=1 end
		if src.inspectDay==nil then src.inspectDay=0 end
		if src.call==nil then src.call=0 end
		if src.relief==nil then src.relief=false end
		if src.priority==nil then src.priority=0 end
	end
	scalars(src, t)
	num(t.allies,0,127,"alliances")
	num(t.sponsored,0,127,"sponsors")
	num(t.faction,0,7,"primary")
	check(Rules.allyCount(t)<=4,"coalition")
	check(arrayLength(src.pactDays,7,"pact history")==7,"pact history")
	check(if t.allies==0 then t.faction==0 and t.pledgeDay==0 else t.faction>0 and Rules.allied(t,t.faction),"primary")
	for i=1,7 do
		local signed=Rules.allied(t,i)
		t.pactDays[i]=num(src.pactDays[i],0,t.day,"pact date")
		if signed then
			check(Rules.sponsored(t,i) and Rules.blocker(t,i)==0,"rival pact")
			check(t.pactDays[i]>=3 and t.pactDays[i]>=t.pledgeDay,"pact date")
			if i==t.faction then check(t.pactDays[i]==t.pledgeDay,"primary date") end
		else check(t.pactDays[i]==0,"unsigned pact") end
	end
	if Rules.allied(t,7) and Rules.allied(t,4) then
		check(t.pactDays[4]<=t.pactDays[7] and t.faction~=7,"contract order")
	end
	num(t.folio,0,63,"discovery mask")
	num(t.day, 1, 60, "day")
	num(t.defeats,0,1e12,"defeats")
	num(t.attempt,1,t.defeats+1,"current attempt")
	num(t.inspectDay,0,t.day,"inspection day")
	num(t.call,0,2,"roadside call")
 check(type(src.name)=="string" and #src.name<=24 and not string.find(src.name,"[^%w %-'%.]"),"settlement name")
 t.name=src.name
 num(t.flagBase,1,#Catalog.colors,"flag base")
 num(t.flagInk,1,#Catalog.colors,"flag ink")
 check(t.flagInk~=t.flagBase,"flag contrast")
 num(t.flagMark,1,#Catalog.emblems,"emblem")
 num(t.difficulty,1,3,"difficulty")
 num(t.compact,0,2,"beds")
 num(t.dropX,1,255,"fallen boss X",true)
 num(t.dropZ,1,255,"fallen boss Z",true)
 num(t.refuge,0,2,"drivers")
 for _,key in {"pledgeDay","shelterDay","powerDay","firstBand","readDay","refugeDay","compactDay"} do
  num(t[key],0,t.day,key)
 end
 check(not t.won or (t.day==60 and t.phase==1),"victory")
 check(not t.orders or (t.day>50 and t.readDay>50),"orders")
 check(t.inspectDay==0 or (t.orders and t.inspectDay>=t.readDay),"inspection history")
 check(t.refuge==0 or t.orders,"drivers")
 check(t.maxCore==Rules.maxCore(t),"roundhouse")
 check(not t.generator or t.shed,"shed")
	num(t.reactorTier,0,4,"reactor")
	check((t.reactorTier>=2)==t.generator and (t.reactorTier==0 or t.shed),"reactor state")
	check(t.reactorTier<3 or Rules.allyCount(t)>=2,"overdrive")
	check(t.reactorTier<4 or t.day>=45,"beacon")
	num(t.phase, 1, #Catalog.phases, "phase")
	num(t.faction, 0, #Catalog.factions, "faction")
	num(t.job, 1, #Catalog.jobs, "job")
	num(t.order, 1, #Catalog.orders, "order")
	num(t.recipe, 1, #Catalog.recipes, "recipe")
	num(t.pop, 0, Rules.populationLimit, "population")
	num(t.frameTier, 0, 3, "frame tier")
	num(t.core, 0, t.maxCore, "roundhouse", true)
	local count=if seven then 7 else #Catalog.locations
	check(arrayLength(src.claimed,count,"claimed")==count,"claimed")
	for i = 1, count do
		check(type(src.claimed[i]) == "boolean", "claimed")
		t.claimed[i] = src.claimed[i]
	end
	-- Older crews could sponsor the riders from home. Preserve that vote
	-- or signed contract without paying a second district reward.
	if seven and Rules.sponsored(t,6) then t.claimed[8]=true end
	check(not Rules.sponsored(t,6) or t.claimed[8],"loop sponsor")
	check(t.claimed[1], "home")
	-- Earlier saves can have a cleared Sinkhole but no separate frame
	-- entry. Only the claim can grant ownership, never a forged tier.
	if seven and t.claimed[7] then t.frame=true end
	check(t.frame==t.claimed[7] and (t.frame or t.frameTier==0),"Atlas claim")
 check(not t.generator or t.claimed[5],"governor")
	local roster = { Driver = true, Medic = true, Engineer = true, Scout = true, Officer = true, Mercenary = true }
	-- Compact reinforcements arrive even when all eight contracts are filled.
	for i = 1, arrayLength(src.crew, 8 + (if Rules.allied(t,2) then 2 else 0) + (if t.refuge==1 then 1 else 0), "crew") do
		local member = src.crew[i]
		check(type(member) == "table" and roster[member.kind] and type(member.paid) == "boolean", "crew")
		check(type(member.name) == "string" and #member.name > 0 and #member.name <= 64, "crew name")
		check(not string.find(member.name, "[%c<>]"), "crew name")
		if member.name=="Basin Volunteer" and not member.paid and Rules.allied(t,2) then continue end
		table.insert(t.crew,{ kind = if member.name=="Inez" then "Driver" else member.kind, name = member.name, paid = member.paid })
	end
	return t
end

-- Only unversioned yards can be displaced by the center dock. First validate
-- every old footprint against the fan, reserve the survivors, then rehouse
-- affected lots on a deterministic integer grid. Never debit scrap or reset HP.
local function rehouse(out:any,moving:any)
 if #moving==0 then return end
 local occupied={}
 for _,b in out.buildings do
  if not b.move then table.insert(occupied,b) end
 end
 local radius=Rules.radius(out.town)
 for _,b in moving do
  b.move=nil
  local _,d=Rules.dim(Catalog.buildings[b.id],b.r)
  local function place(limit:number?):boolean
   -- Search outward from the closest clear edge of the old dock.
   local x0,z0=math.round(b.x),math.max(7+math.ceil(d/2),math.round(b.z))
   local function try(x:number,z:number):boolean
    if x*x+z*z>(limit or 74)^2 or z<0 or math.abs(x)>120 then return false end
    if Rules.legal(Catalog.buildings,occupied,b.id,x,z,b.r,limit) then
     b.x,b.z=x,z
     b.legacy=if limit then nil else true
     table.insert(occupied,b)
     return true
    end
    return false
   end
   if try(x0,z0) then return true end
   for ring=1,240 do
    for delta=-ring,ring do
     if try(x0+delta,z0+ring) or try(x0+delta,z0-ring) then return true end
    end
    for delta=1-ring,ring-1 do
     if try(x0+ring,z0+delta) or try(x0-ring,z0+delta) then return true end
    end
   end
   return false
  end
  check(place(radius) or (radius<=74 and place(nil)),"dock relocation")
 end
end

local function clean(record: any): any
	check(type(record) == "table", "record")
	check(record.yardLayout==nil or record.yardLayout==1 or record.yardLayout==2,"yard layout")
	local moving = {}
	local out: any = { yardLayout=2, town = town(record.town), people = {}, buildings = {} }
	check(record.freight==nil or record.freight==true,"freight version")
	out.freight=record.freight
	out.raid = Siege.validate(record.raid, out.town, Catalog.enemies)
	check(not out.town.relief or (out.raid~=nil and Rules.allied(out.town,4)),"emergency contract")
	out.stock = Stock.validate(record.stock,out.town,if record.town.regions==nil then 7 else nil)
	out.fleet = Fleet.validate(record.fleet, out.town)
	if record.preparation~=nil then
		check(out.town.phase~=3 and not out.town.won,"preparation phase")
		out.preparation=num(record.preparation,0,Catalog.seconds[out.town.phase],"preparation seconds",true)
	end
	if record.received ~= nil then
		check(type(record.received) == "string" and #record.received <= 1024, "received")
		out.received = record.received
	end
	check(type(record.people) == "table", "people")
	local count = 0
	for uid, src in record.people do
		count += 1
		check(count <= 256 and type(uid) == "string" and #uid <= 20 and string.match(uid, "^%-?%d+$"), "user")
		out.people[uid] = person(src)
		check(not out.people[uid].armor or out.town.frameTier>0,"Atlas equipment")
	end
	local seen: { [number]: boolean } = {}
	local oldTown = record.town.reactorTier==nil
	local cargoCount=0
	for i = 1, arrayLength(record.buildings, 92, "buildings") do
		local raw = record.buildings[i]
		check(type(raw) == "table", "building")
		local b:any = {
			uid = num(raw.uid, 1, 1e12, "uid"),
			id = num(raw.id, 1, #Catalog.buildings, "id"),
			x = num(raw.x, -120, 120, "x", true),
			z = num(raw.z, -120, 120, "z", true),
			r = num(raw.r, 0, 3, "rotation"),
			tier = num(raw.tier, 1, 3, "tier"),
			hp = num(raw.hp, 0, 100000, "hp", true),
			off = raw.off == true,
		}
		check(raw.off == nil or type(raw.off) == "boolean", "power switch")
		check(raw.assigned==nil or type(raw.assigned)=="boolean","plot assignment")
		if raw.assigned or raw.dawns~=nil then
			check(Rules.plot(b.id) and b.tier<3 and b.hp>0,"plot type")
			if raw.assigned then b.assigned=true end
			if raw.dawns~=nil then b.dawns=num(raw.dawns,0,Rules.plotDays(b.tier)-1,"plot dawns") end
		end
		check(not seen[b.uid], "duplicate uid")
		seen[b.uid] = true
		check(raw.legacy==nil or type(raw.legacy)=="boolean","legacy footprint")
		local cargo=b.id==Rules.cargo
		if cargo then
			cargoCount+=1
			check(out.freight==true and cargoCount<=2 and b.tier==1 and not b.off and b.hp>0 and b.hp<=Catalog.buildings[b.id][5] and not raw.legacy,"cargo")
			b.rev=num(raw.rev,0,1e12,"cargo version")
		end
		local valid = Rules.legal(Catalog.buildings,out.buildings,b.id,b.x,b.z,b.r,if cargo then Rules.towRadius(out.town) else Rules.radius(out.town))
		if not valid and not cargo and (oldTown or raw.legacy==true) then
			-- Honor individual existing placements from the old center-point
			-- boundary without raising the limit for any new construction.
			valid=Rules.legal(Catalog.buildings,out.buildings,b.id,b.x,b.z,b.r)
			b.legacy=true
		end
		if not valid and record.yardLayout==1 then
			-- Only the two side cars moved. Do not accept any old footprint
			-- that would already have been blocked in layout 1.
			local w,d=Rules.dim(Catalog.buildings[b.id],b.r)
			if Rules.inWreck(b.x,b.z,w,d) and not Rules.inWreck(b.x,b.z,w,d,true) and not Rules.inDock(b.x,b.z,w,d) then
				local limit=if cargo then Rules.towRadius(out.town) else Rules.radius(out.town)
				valid=Rules.legal(Catalog.buildings,out.buildings,b.id,b.x,b.z,b.r,limit,nil,nil,true)
				if valid then
					b.move=true
					if cargo then b.rev+=1 end
					table.insert(moving,b)
				end
			end
		end
		if not valid and not cargo and record.yardLayout==nil then
			local w,d=Rules.dim(Catalog.buildings[b.id],b.r)
			if Rules.yardObstacle(b.x,b.z,w,d) then
				valid=Rules.legal(Catalog.buildings,out.buildings,b.id,b.x,b.z,b.r,Rules.radius(out.town),nil,nil,true)
				if not valid and (oldTown or raw.legacy==true) then
					valid=Rules.legal(Catalog.buildings,out.buildings,b.id,b.x,b.z,b.r,nil,nil,nil,true)
				end
				if valid then b.move=true table.insert(moving,b) end
			end
		end
		check(valid, "building footprint")
		out.buildings[i] = b
	end
	check(#out.buildings-cargoCount<=90,"structure count")
	if out.town.priority~=0 then
		local found=false
		for _,b in out.buildings do
			if b.uid==out.town.priority and Rules.mayPrioritize(b) then found=true break end
		end
		check(found,"plot priority")
	end
	rehouse(out,moving)
	if oldTown then Rules.prime(out.town,out.buildings) end
	return out
end

-- Adler-32 catches accidental edits to a copied code. This is not authorization.
local function checksum(raw: string): string
	local a, b = 1, 0
	for i = 1, #raw do
		a = (a + string.byte(raw, i)) % 65521
		b = (b + a) % 65521
	end
	return string.format("%04x%04x", b, a)
end
local function pack(record: any): string
	local raw = Http:JSONEncode(clean(record))
	local code = CODE .. "-" .. checksum(raw) .. "-" .. raw
	check(#code <= MAX_BYTES, "save size")
	return code
end
local function unpackCode(code: any): any
	check(type(code) == "string" and #code <= MAX_BYTES, "size")
	check(code:sub(1, 5) == CODE .. "-" and code:sub(14, 14) == "-", "version")
	local raw = code:sub(15)
	check(checksum(raw) == code:sub(6, 13), "checksum")
	return clean(Http:JSONDecode(raw))
end

function Saves.encode(record: any): (string?, string?)
	if not studio then return nil, "Save codes are Studio-only" end
	local ok, code = pcall(pack, record)
	if not ok then return nil, tostring(code) end
	if #code > MAX_CODE then return nil, "Campaign exceeds the Studio code limit" end
	return code, nil
end
function Saves.decode(code: any): (any, string?)
	if not studio then return nil, "Save codes are Studio-only" end
	if type(code) ~= "string" or #code > MAX_CODE then return nil, "Invalid save size" end
	local ok, data = pcall(unpackCode, code)
	if not ok then return nil, "Invalid or incompatible save code" end
	return data, nil
end

local function attempt(op: (DataStore) -> any): (boolean, any)
	for i = 1, 3 do
		local ok, result = pcall(function()
			local store = game:GetService("DataStoreService"):GetDataStore("LoneStarRoundhouse", "private")
			return op(store)
		end)
		if ok then return true, result end
		warn("Campaign storage attempt " .. i .. " failed", result)
		if i < 3 then task.wait(i) end
	end
	return false, nil
end

function Saves.load(owner: Player): (any, string?)
	if studio then return nil, nil end
	local id = owner.UserId
	loaded[id], uncertain[id] = nil, nil
	local ok, item = attempt(function(store) return store:GetAsync("owner_" .. id) end)
	if not ok then return nil, "Campaign temporarily unavailable. Saving locked." end
	if item == nil then
		loaded[id] = ""
		return nil, nil
	end
	if
		type(item) ~= "table"
		or item.version ~= VERSION
		or type(item.revision) ~= "string"
		or item.revision == ""
	then
		return nil, "Unknown campaign format. Saving locked."
	end
	local valid, record = pcall(unpackCode, item.data)
	if not valid then return nil, "Campaign could not be verified. Saving locked." end
	loaded[id] = item.revision
	return record, nil
end

function Saves.write(ownerId: number, record: any): (boolean, string?)
	if studio then return false, "Use a Studio save code" end
	local previous = loaded[ownerId]
	if previous == nil then return false, "Load the campaign before saving" end
	local valid, data = pcall(pack, record)
	if not valid then return false, tostring(data) end
	local revision = Http:GenerateGUID(false)
	local package = { version = VERSION, revision = revision, data = data }
	local offered = uncertain[ownerId]
	local observed: string? = nil
	local ok, item = attempt(function(store)
		return store:UpdateAsync("owner_" .. ownerId, function(old: any, _info: DataStoreKeyInfo)
			-- An acknowledged retry is safe. If any other server advanced the
			-- revision, cancel this transaction instead of replacing its data.
			if old == nil then
				if previous ~= "" then return nil, nil, nil end
			elseif type(old) ~= "table" or old.version ~= VERSION or type(old.revision) ~= "string" or old.revision == "" then
				return nil, nil, nil
			elseif old.revision == revision then
				return old, { ownerId }, nil
			elseif old.revision ~= previous and old.revision ~= offered then
				return nil, nil, nil
			end
			observed = if old then old.revision else ""
			return package, { ownerId }, nil
		end)
	end)
	if not ok then
		-- A failure before invoking the transform tells us nothing. Otherwise
		-- retain exactly the revision we saw and the one that may have landed.
		if observed ~= nil then
			loaded[ownerId], uncertain[ownerId] = observed, revision
		end
		return false, "Campaign write failed. Retry later."
	end
	if not item or item.revision ~= revision then
		return false, "Another server changed this campaign. Save cancelled."
	end
	loaded[ownerId], uncertain[ownerId] = revision, nil
	return true, nil
end

-- One writer per private campaign. If an autosave is waiting for storage,
-- replay a single fresh snapshot after it commits. A queue of older snapshots
-- could otherwise erase a more recent recovery or player departure.
function Saves.writer(snapshot: () -> any, failed: (any) -> ())
 local state={busy=false}
 local pending=false
 function state.request(ownerId: number)
  if studio or loaded[ownerId]==nil then return end
  if state.busy then pending=true return end
  state.busy=true
  repeat
   pending=false
   local ran,ok,err=pcall(function() return Saves.write(ownerId,snapshot()) end)
   if not ran or not ok then
    local reported,reason=pcall(failed,if ran then err else ok)
    if not reported then warn("Campaign notice failed",reason) end
   end
  until not pending
  state.busy=false
 end
 return state
end
return Saves
