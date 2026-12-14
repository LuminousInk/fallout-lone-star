--!strict
-- All poses are authored in the same character space. Motors have an identity
-- rest frame at the anatomical pivot, so client animation is independent of size.
local Tags = game:GetService("CollectionService")
local Units = {}
local cf, vec, rgb = CFrame.new, Vector3.new, Color3.fromHex
local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end
local M = Enum.Material
local steel, iron, grit, leather = M.Metal, M.CorrodedMetal, M.Slate, M.Leather
local cloth, smooth, crystal, light = M.Fabric, M.SmoothPlastic, M.Marble, M.Neon
local ink, coal, hide, belt = rgb("1C2024"), rgb("363738"), rgb("4E3026"), rgb("88462C")
local rust, tin, brass, cream = rgb("B34C27"), rgb("79807E"), rgb("DEA34C"), rgb("E4D3AA")
local amber, jade, bone = rgb("FFB321"), rgb("69FFE3"), rgb("FFEACB")

type Brute = {scale: number, bulk: number, skin: string, plates: string, glow: string}
local mutants: {[string]: Brute} = {
	Scrapper = {scale=1.08, bulk=1, skin="856961", plates="A44825", glow="FFAA2C"},
	Runner = {scale=1, bulk=.79, skin="725666", plates="75332E", glow="FF5031"},
	Brute = {scale=1.32, bulk=1.14, skin="645056", plates="5A6263", glow="FFB336"},
	Wrecker = {scale=1.29, bulk=1.08, skin="886250", plates="D58524", glow="FF722A"},
	Howler = {scale=1.14, bulk=.93, skin="746180", plates="78415D", glow="FF89BE"},
	Spitter = {scale=1.05, bulk=.91, skin="60664C", plates="39756E", glow="BFFF41"},
	["Iron Chief"] = {scale=1.45, bulk=1.08, skin="704338", plates="9C2523", glow="FFC047"},
	Colossus = {scale=1.92, bulk=1.18, skin="4B4246", plates="9A4836", glow="FF5722"},
}
type Outfit = {coat: string, band: string, skin: string, hair: string, height: number}
local town: {[string]: Outfit} = {
	Medic = {coat="D4CAAF", band="AB302A", skin="AE6845", hair="392523", height=.97},
	Officer = {coat="384D59", band="C98635", skin="915238", hair="443938", height=1.06},
	Engineer = {coat="37756E", band="EE9B34", skin="E7A674", hair="773F2C", height=1},
	Scout = {coat="687253", band="C1512E", skin="D28A5A", hair="372927", height=.95},
	Mercenary = {coat="4B555D", band="AD5635", skin="905136", hair="302C2D", height=1.07},
	Worker = {coat="BD6729", band="F7C958", skin="B66D49", hair="593A2D", height=.98},
	Trader = {coat="79443F", band="3FB8AA", skin="C08A6A", hair="A89987", height=1},
}

type Builder = (string, BasePart, Vector3, CFrame, Color3, Enum.Material, string?, Vector3?) -> BasePart

local function rig(model: Model, root: Part, scale: number): Builder
	local origin = root.CFrame
	local function place(frame: CFrame)
		return origin * (frame.Rotation + frame.Position * scale)
	end
	return function(name, parent, size, at, color, mat, shape, joint)
		local p: BasePart
		if shape == "W" then
			p = Instance.new("WedgePart")
		else
			local body = Instance.new("Part")
			if shape == "C" then
				body.Shape = Enum.PartType.Cylinder
			elseif shape == "B" then
				body.Shape = Enum.PartType.Ball
			end
			p = body
		end
		p.Name = name
		p.Size = size * scale
		p.CFrame = place(at)
		p.Color = color
		p.Material = mat
		p.CanCollide = false
		p.CanTouch = false
		p.CastShadow = size.Magnitude > .68 and mat ~= light
		p.Massless = true
		p.Parent = model
		if joint then
			local pivot = origin * cf(joint * scale)
			local motor = Instance.new("Motor6D")
			motor.Name = "Drive" .. name
			motor.C0 = parent.CFrame:ToObjectSpace(pivot)
			motor.C1 = p.CFrame:ToObjectSpace(pivot)
			motor.Part0 = parent
			motor.Part1 = p
			motor.Parent = parent
		else
			local weld = Instance.new("WeldConstraint")
			weld.Part0 = parent
			weld.Part1 = p
			weld.Parent = p
		end
		return p
	end
end

-- Rust-spur boots, worn cloth at the knee and articulated hip and knee pivots.
local function lower(add: Builder, hips: BasePart, big: boolean, width: number, pants: Color3, pad: Color3)
	local girth = if big then .86 * width else .63
	local depth = if big then 1.03 else .74
	local offset = if big then .61 * width else .41
	for _, side in {-1, 1} do
		local s = if side == -1 then "L" else "R"
		local x = side * offset
		local thigh = add("Thigh"..s, hips, vec(girth,1.2,depth), cf(x,1.82,.02)*rot(11,0,side*5), pants,cloth,nil,vec(x,2.28,.1))
		local shin = add("Shin"..s, thigh, vec(.93*girth,1,depth*.92), cf(x*1.09,.79,.01)*rot(-10,0,0), if big then hide else coal,leather,nil,vec(x,1.28,-.09))
		add("Toe"..s, shin, vec(girth*1.1,.46,depth*1.43), cf(x*1.09,.23,-.14)*rot(0,-side*7,0),ink,leather)
		add("Gaiter",shin,vec(girth,.17,depth),cf(x*1.09,.86,-.008)*rot(-10,0,0),belt,leather)
		add("Knee",shin,vec(girth*.87,.61,.28),cf(x,1.22,-depth*.47-.07)*rot(-11,0,0),if side==1 then pad else tin,iron)
		if big then
			add("Spur",shin,vec(.25,.72,.45),cf(x*1.09+side*girth*.44,.61,-.35)*rot(-12,0,side*8),pad,steel,"W")
		end
	end
end

-- Human residents are recognizable by trade gear, facial features, hat shape
-- and a dye color carried from neckerchief to pack. All details are geometry.
local function residents(add: Builder, root: BasePart, name: string, outfit: Outfit)
	local coat, band, skin, hair = rgb(outfit.coat),rgb(outfit.band),rgb(outfit.skin),rgb(outfit.hair)
	local field, doc, scout = name=="Mercenary", name=="Medic", name=="Scout"
	local boss, engineer, trader = name=="Officer", name=="Engineer", name=="Trader"
	local worker = name=="Worker"
	local long = trader or boss or doc
	local hips = add("Hips",root,vec(1.41,.55,.91),cf(0,2.42,.07),coal,cloth,nil,vec(0,0,0))
	lower(add,hips,false,1,rgb("394149"),if field then tin else hide)
	add("Belt",hips,vec(1.55,.24,.98),cf(0,2.69,.05),hide,leather)
	add("Buckle",hips,vec(.35,.23,.075),cf(0,2.69,-.462),brass,steel)
	add("Buckle cutout",hips,vec(.19,.09,.03),cf(0,2.69,-.51),hide,smooth)
	for _, side in {-1,1} do
		add("Belt case",hips,vec(.38,.41,.31),cf(.63*side,2.56,-.43)*rot(0,-17*side,-6*side),belt,leather)
		if long then
			add("Coat tail",hips,vec(.85,1.32,.22),cf(.45*side,2.12,.58)*rot(-12,0,side*7),coat,cloth)
		end
	end
	local chest = add("Chest",hips,vec(1.42,1.43,.89),cf(0,3.52,.01)*rot(-3,0,0),if field then tin else coat,if field then steel else cloth,nil,vec(0,2.78,.03))
	add("Shirt",chest,vec(.61,1.28,.15),cf(0,3.53,-.41),if doc then rgb("628280") else coal,cloth)
	add("Collar",chest,vec(1.6,.38,.99),cf(0,4.05,.05)*rot(0,0,3),coat,cloth)
	add("Scarf",chest,vec(1.13,.33,1.05),cf(0,4.26,-.035)*rot(2,0,-5),band,cloth)
	add("Knot",chest,vec(.45,.45,.18),cf(-.17,4.08,-.535)*rot(8,0,35),band,cloth)
	if not doc then
		add("Bandolier",chest,vec(.24,1.77,.12),cf(.03,3.44,-.54)*rot(-2,0,-44),hide,leather)
		add("Clasp",chest,vec(.28,.19,.06),cf(.31,3.71,-.62)*rot(0,0,-44),brass,steel)
	end
	for _, side in {-1,1} do
		local s = if side==-1 then "L" else "R"
		local x = 1.01*side
		local upper = add("Arm"..s,chest,vec(.59,1.01,.69),cf(x,3.65,.025)*rot(-5,0,side*6),coat,cloth,nil,vec(.93*side,4.03,0))
		local lowerArm = add("Elbow"..s,upper,vec(.52,.88,.61),cf(1.064*side,2.85,-.09)*rot(21,0,-side*3),if worker or engineer then skin else coat,if worker or engineer then smooth else cloth,nil,vec(1.071*side,3.26,.075))
		add("Sleeve",upper,vec(.61,.19,.71),cf(1.05*side,3.3,.061)*rot(-5,0,side*6),if field then ink else band,cloth)
		add("Cuff",lowerArm,vec(.55,.23,.64),cf(1.059*side,2.66,-.17)*rot(21,0,-side*3),hide,leather)
		add("Hand",lowerArm,vec(.49,.48,.53),cf(1.044*side,2.34,-.293)*rot(16,0,-side*4),if doc or scout then skin else hide,leather)
		add("Thumb",lowerArm,vec(.18,.28,.25),cf(.862*side,2.38,-.48)*rot(29,0,0),if doc or scout then skin else hide,smooth)
		add("Shoulder flap",upper,vec(.7,.2,.79),cf(x,4.11,0)*rot(0,0,-side*11),if field then coal elseif boss then brass else coat,if boss or field then steel else cloth)
		if field or scout then
			add("Spaulder",upper,vec(.17,.52,.76),cf(side*1.32,3.87,0)*rot(0,0,side*10),if field then tin else hide,if field then steel else leather)
		end
		add("Lapel",chest,vec(.22,1.04,.13),cf(side*.38,3.64,-.476)*rot(-4,0,-side*11),coat,cloth)
	end
	local head = add("Head",chest,vec(1.03,1.03,.93),cf(0,4.91,-.05),skin,smooth,nil,vec(0,4.36,-.05))
	add("Hair",head,vec(1.12,.41,1.01),cf(0,5.297,-.012),hair,cloth)
	add("Nape",head,vec(1.05,.71,.24),cf(0,4.86,.321),hair,cloth)
	add("Nose",head,vec(.126,.16,.15),cf(0,4.837,-.551)*rot(8,0,0),skin,smooth,"W")
	add("Mouth",head,vec(.29,.044,.047),cf(0,4.64,-.522)*rot(0,0,if doc or engineer then 6 else -4),hide,smooth)
	if trader or boss or worker then
		add("Beard",head,vec(.9,.232,1),cf(0,4.519,-.06),hair,cloth)
	end
	for _, side in {-1,1} do
		add("Ear",head,vec(.195,.29,.2),cf(side*.51,4.82,-.04),skin,smooth,"B")
		add("Sideburn",head,vec(.133,.49,.49),cf(side*.493,4.996,.127),hair,cloth)
		add("Eye",head,vec(.142,.127,.074),cf(side*.216,4.922,-.511),ink,smooth)
		add("Eye light",head,vec(.048,.048,.027),cf(side*.216-.021,4.945,-.55),cream,smooth)
		add("Brow",head,vec(.235,.06,.057),cf(side*.222,5.045,-.511)*rot(0,0,if boss or field then side*12 else -side*5),hair,smooth)
		if doc or scout or engineer then
			add("Hair lock",head,vec(.155,.7,.19),cf(side*.494,4.977,-.31)*rot(-11,0,side*3),hair,cloth)
		end
	end
	local function badge(on: BasePart, pos: CFrame, c: Color3, radius: number)
		add("Badge",on,vec(.065,radius,radius),pos*rot(0,90,0),c,steel,"C")
		add("Star",on,vec(.43*radius,.43*radius,.04),pos*cf(0,0,-.042)*rot(0,0,45),cream,steel)
	end
	local function goggles(at: CFrame)
		for _, side in {-1,1} do
			local pos = at*cf(side*.253,0,0)*rot(0,90,0)
			add("Goggle",head,vec(.168,.422,.422),pos,hide,leather,"C")
			add("Lens",head,vec(.162,.321,.321),pos*cf(.04,0,0),if field then amber else rgb("397C89"),if field then light else steel,"C")
			add("Reflection",head,vec(.045,.089,.089),pos*cf(.108,.07,-.065),cream,smooth,"C")
		end
	end
	if trader or boss then
		local hat = cf(0,5.28,.01)*rot(-5,0,if trader then 7 else -3)
		add("Stetson brim",head,vec(.117,1.86,1.92),hat*rot(0,0,90),if trader then belt else ink,leather,"C")
		add("Stetson crown",head,vec(.52,1.24,1.24),hat*cf(0,.285,0)*rot(0,0,90),if trader then belt else ink,leather,"C")
		add("Hatband",head,vec(.134,1.26,1.26),hat*cf(0,.148,0)*rot(0,0,90),band,cloth,"C")
		badge(head,hat*cf(0,.21,-.633),brass,.261)
		if boss then
			badge(chest,cf(-.47,3.91,-.554),brass,.31)
			for i=0,1 do
				add("Stripe",chest,vec(.25,.063,.051),cf(-.496,3.635-.108*i,-.543),band,steel)
			end
		else
			for i=0,2 do
				add("Roll",chest,vec(1.72,.58,.58),cf(0,3.48+i*.5,.861),if i==1 then band else cream,cloth,"C")
			end
			for _,side in {-1,1} do
				add("Pack strap",chest,vec(.162,1.69,.62),cf(side*.54,3.971,.86),hide,leather)
			end
		end
	elseif doc then
		add("Beret",head,vec(1.35,.544,1.25),cf(0,5.407,.014)*rot(-3,0,12),band,cloth,"B")
		add("Beret rim",head,vec(.175,1.21,1.21),cf(0,5.245,0)*rot(-3,0,94),band,cloth,"C")
		badge(head,cf(.218,5.374,-.55),cream,.222)
		add("Field kit",chest,vec(1.39,1.34,.645),cf(0,3.67,.79),coat,cloth)
		for i=0,2 do
			add("Kit emblem",chest,vec(.158,.7,.06),cf(0,3.67,1.128)*rot(0,0,i*60),band,cloth)
			add("Medic pin",chest,vec(.089,.36,.06),cf(-.45,3.61,-.557)*rot(0,0,i*60),band,cloth)
		end
		add("Kit strap",chest,vec(.21,1.53,.148),cf(.5,3.52,-.54)*rot(0,0,-2),hide,leather)
	elseif engineer or worker then
		add("Hard hat",head,vec(1.36,.814,1.34),cf(0,5.34,.01),band,smooth,"B")
		add("Peak",head,vec(1.24,.117,1.29),cf(0,5.241,-.126)*rot(-5,0,0),band,smooth)
		add("Ridge",head,vec(.15,.214,1.11),cf(0,5.641,-.006),band,smooth)
		if engineer then
			goggles(cf(0,5.426,-.673))
			add("Charge pack",chest,vec(.96,1.41,.79),cf(0,3.633,.79),tin,steel)
			for i=1,3 do
				add("Power cell",chest,vec(.62,.12,.07),cf(0,3.11+i*.242,1.17),jade,light)
			end
		else
			for _,side in {-1,1} do
				add("Reflector",chest,vec(.16,1.32,.072),cf(side*.554,3.544,-.546),cream,smooth)
			end
		end
	else
		add("Hood",head,vec(1.53,1.57,1.39),cf(0,5.034,.149),coat,cloth,"B")
		add("Mask",head,vec(1.07,.442,.311),cf(0,4.598,-.437)*rot(0,0,4),band,cloth)
		if field then
			goggles(cf(0,4.964,-.512))
			add("Helm",head,vec(.33,1.492,1.492),cf(0,5.328,.03)*rot(-5,0,90),coal,steel,"C")
			add("Pack",chest,vec(1.27,1.517,.56),cf(0,3.55,.733),coal,leather)
		else
			add("Sand veil",head,vec(.28,1.55,.62),cf(.52,4.67,.27)*rot(-10,0,9),coat,cloth)
			add("Field glasses",chest,vec(.66,.438,.3),cf(.135,3.23,-.612),coal,leather)
			for _, side in {-1,1} do
				add("Glass",chest,vec(.62,.324,.324),cf(.135+.27*side,3.23,-.69)*rot(0,0,84),ink,steel,"C")
			end
		end
	end
end

local function badlands(add: Builder, root: BasePart, name: string, kind: Brute)
	local b, skin, armor, heat = kind.bulk, rgb(kind.skin), rgb(kind.plates), rgb(kind.glow)
	local giant, chief, breaker = name=="Colossus", name=="Iron Chief", name=="Wrecker"
	local run, bile, sound = name=="Runner", name=="Spitter", name=="Howler"
	local heavy = name=="Brute" or giant or breaker or chief
	local salt = if giant then rgb("C77C55") elseif sound then rgb("CEA7BC") else rgb("E7C295")
	local hips = add("Hips",root,vec(1.9*b,.81,1.34),cf(0,2.47,.14),hide,leather,nil,vec(0,0,0))
	lower(add,hips,true,b,coal,armor)
	add("Girdle",hips,vec(2*b,.29,1.48),cf(0,2.69,.11)*rot(0,0,5),ink,leather)
	add("Bridge",hips,vec(.55,.39,.16),cf(0,2.68,-.68),brass,steel)
	add("Hip guard",hips,vec(.72,1.04,.19),cf(-.67*b,2.22,-.65)*rot(14,0,-13),armor,iron)
	local chest = add("Chest",hips,vec(2.85*b,1.85,1.92),cf(0,4,-.1)*rot(-18,0,0),skin,grit,"B",vec(0,2.71,0))
	add("Abdomen",chest,vec(1.82*b,1.55,1.37),cf(0,3.38,0)*rot(-5,0,0),skin,grit)
	add("Hump",chest,vec(2.11*b,1.85,1.96),cf(0,4.58,.33)*rot(-15,0,0),skin,grit,"B")
	add("Harness",chest,vec(1.9*b,.4,.17),cf(0,3.26,-.76)*rot(0,0,-8),hide,leather)
	add("Bib",chest,vec(1.69*b,1.01,.38),cf(.08,4.15,-.93)*rot(-17,0,-7),if heavy then armor else hide,if heavy then iron else leather)
	add("Recess",chest,vec(1.08*b,.27,.15),cf(.08,3.98,-1.09)*rot(-17,0,-7),ink,steel)
	add("Coal heart",chest,vec(.7*b,.085,.12),cf(.08,3.98,-1.14)*rot(-17,0,-7),heat,light)
	add("Crossbelt",chest,vec(.37,1.95,.15),cf(-.92*b,4.05,-.8)*rot(-15,-15,23),belt,leather)
	-- The low, forward skull, orange eyes and split jaw establish a consistent
	-- read against the horizon, even before a role's silhouette comes into view.
	local neck = add("Head",chest,vec(1.37,1.3,1.23),cf(0,5.13,-.92)*rot(-9,0,0),skin,grit,"B",vec(0,4.94,-.5))
	add("Visor",neck,vec(1.15,.44,.55),cf(0,5.2,-1.33),ink,grit)
	add("Crown",neck,vec(1.11,.43,.9),cf(0,5.56,-1.14)*rot(-9,0,6),armor,iron)
	add("Mandible",neck,vec(1.22,.45,.77),cf(0,4.72,-1.39)*rot(8,0,0),skin,grit)
	add("Snarl",neck,vec(.91,.21,.16),cf(0,4.93,-1.71),ink,smooth)
	for _, side in {-1,1} do
		local s = if side==-1 then "L" else "R"
		add("Gaze",neck,vec(.34,.125,.105),cf(side*.28,5.19,-1.603)*rot(0,0,side*13),heat,light)
		add("Brow",neck,vec(.72,.18,.35),cf(side*.34,5.385,-1.53)*rot(0,0,side*16),salt,crystal,"W")
		add("Salt tooth",neck,vec(.19,.43,.23),cf(side*.4,4.98,-1.8)*rot(0,0,side*10),bone,crystal,"W")
		add("Jaw clamp",neck,vec(.23,.52,.49),cf(side*.602,4.87,-1.33)*rot(16,0,side*9),armor,iron)
		local elbowX = side*1.82*b
		local shoulder = add("Arm"..s,chest,vec(1.04*b,1.63,1.13),cf(side*1.66*b,3.94,.015)*rot(-15,0,side*16),skin,grit,"B",vec(side*1.4*b,4.52,-.05))
		local arm = add("Elbow"..s,shoulder,vec(1.02*b,1.6,1.03),cf(elbowX,2.78,-.32)*rot(32,0,-side*5),skin,grit,nil,vec(elbowX,3.35,.16))
		add("Band",shoulder,vec(1.01*b,.28,1.07),cf(side*1.76*b,3.71,.11)*rot(-15,0,side*16),hide,leather)
		local protected = side==-1 or heavy
		add("Mantle",shoulder,vec(1.39*b,1.1,1.63),cf(side*1.62*b,4.59,-.04)*rot(0,0,-side*17),if protected then armor else skin,if protected then iron else grit,"B")
		if protected then
			add("Cap",shoulder,vec(1.34*b,.27,1.41),cf(side*1.65*b,4.93,-.08)*rot(6,0,-side*17),armor,iron)
			add("Rim",shoulder,vec(1.35*b,.085,1.46),cf(side*1.65*b,4.85,-.08)*rot(6,0,-side*17),if chief then brass else tin,steel)
			add("Bolt",shoulder,vec(.15,.31,.31),cf(side*2.27*b,4.45,0),tin,steel,"C")
		end
		local extra = if breaker and side==1 then 1.47 else 1
		add("Cuff",arm,vec(1.11*b*extra,.72*extra,1.1*extra),cf(elbowX,2.58,-.43)*rot(32,0,-side*5),if side==-1 then tin else armor,iron)
		add("Band",arm,vec(1.15*b*extra,.16,1.15*extra),cf(elbowX,2.45,-.51)*rot(32,0,-side*5),hide,leather)
		add("Fist",arm,vec(1.08*b*extra,.87*extra,1.09*extra),cf(side*1.72*b,1.97,-.9)*rot(30,0,side*8),if breaker then coal else skin,grit,"B")
		add("Knuckles",arm,vec(.79*b*extra,.36,.27),cf(side*1.72*b,2.04,-1.34*extra)*rot(26,0,0),salt,crystal)
		if protected and not sound then
			for n=0,(if giant then 3 else 1) do
				local h = (if chief or giant then 1.41 elseif run then 1.57 else .86) - .13*n
				add("Salt spur",shoulder,vec(.34,h,.44),cf(side*(1.55+.28*n)*b,5.01+h*.27-.13*n,.07+.17*n)*rot(if run then 59 else 24,0,-side*(17+10*n)),salt,crystal,"W")
			end
		end
	end
	if sound then
		-- Mirrored copper resonators with glowing throats.
		for _, side in {-1,1} do
			for n=0,1 do
				local bell = cf(side*(1+n*.48)*b,5.92-.58*n,.39)*rot(-24,-side*21,0)*rot(0,90,0)
				add("Horn",chest,vec(1.48,.63,.63),bell,brass,iron,"C")
				add("Rim",chest,vec(.47,.99,.99),bell*cf(.63,0,0),armor,steel,"C")
				add("Resonator",chest,vec(.05,.79,.79),bell*cf(.87,0,0),ink,smooth,"C")
				add("Throat",chest,vec(.06,.45,.45),bell*cf(.89,0,0),heat,light,"C")
			end
		end
	elseif bile then
		for i=0,4 do
			local n = i-2
			local r = 1.54-math.abs(n)*.13
			local sac = cf(n*.72,5.59-n*n*.36,.58)
			add("Bladder",chest,vec(r,r*1.24,r),sac,rgb("8CA02F"),smooth,"B")
			add("Pollen",chest,vec(.4,.5,.26),sac*cf(0,.25,-r*.46),heat,light,"B")
		end
		add("Valve",neck,vec(.35,.69,.69),cf(0,4.9,-1.82)*rot(0,90,0),armor,steel,"C")
		add("Venom",neck,vec(.04,.47,.47),cf(0,4.9,-2)*rot(0,90,0),heat,light,"C")
	elseif chief or giant then
		for i=-3,3 do
			local h = (if giant then 2.3 else 2.05) - .19*math.abs(i)
			local crest = cf(i*.38,5+h*.36,.31+math.abs(i)*.13)*rot(16,0,-i*10)
			add("Diadem",chest,vec(.42,h,.51),crest,if i%2==0 then armor else brass,iron,"W")
			add("Diadem tip",chest,vec(.36,.47,.17),crest*cf(0,h*.39,.11),heat,light,"W")
		end
		add("Chin",neck,vec(.89,.24,.35),cf(0,4.62,-1.73),brass,steel)
	elseif breaker or name=="Brute" then
		for _, side in {-1,1} do
			local stack = cf(side*.71,4.87,.92)*rot(12,0,90-side*8)
			add("Stack",chest,vec(2.11,.7,.7),stack,coal,iron,"C")
			add("Collar",chest,vec(.33,.8,.8),stack*cf(.91,0,0),armor,steel,"C")
			add("Cinder",chest,vec(.04,.55,.55),stack*cf(1.09,0,0),heat,light,"C")
		end
	else
		for n=1,3 do
			add("Quill",chest,vec(.34,1.81-.18*n,.58),cf((n-2)*.41,5.21,.42+.09*n)*rot(if run then 52 else 23,0,(2-n)*13),salt,crystal,"W")
		end
	end
end

-- Never parent the templates. The server only needs to move the anchored root,
-- and an atomic model always streams the matching rig with its visible pieces.
local templates: {[string]: Model} = {}
local function template(kind: string): Model
	local model = Instance.new("Model")
	model.Name = kind
	model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic
	local root = Instance.new("Part")
	root.Name = "Root"
	root.Transparency = 1
	root.Size = vec(.22,.22,.22)
	root.Anchored = true
	root.CanCollide = false
	root.CanTouch = false
	root.CanQuery = false
	root.CastShadow = false
	root.Parent = model
	model.PrimaryPart = root
	local mutant = mutants[kind]
	local human = town[kind] or town.Worker
	local scale = if mutant then mutant.scale else human.height
	local add = rig(model,root,scale)
	if mutant then
		badlands(add,root,kind,mutant)
	else
		residents(add,root,kind,human)
	end
	model:SetAttribute("Kind",kind)
	model:SetAttribute("RigScale",scale)
	model:SetAttribute("Mutant",mutant ~= nil)
	return model
end

function Units.create(kind: string, at: Vector3): Model
	local source = templates[kind]
	if not source then
		source = template(kind)
		if mutants[kind] or town[kind] then
			templates[kind] = source
		end
	end
	local unit = source:Clone()
	unit:PivotTo(cf(at))
	Tags:AddTag(unit,"FrontierUnit")
	return unit
end

return Units
