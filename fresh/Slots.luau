-- Slots are the FLS2 wire order. Never derive them from the order of the Bible.
local keys = { "roundhouse", "mission", "wattz", "webb", "perdido", "phantom", "sinkhole", "loop", "rustmaw" }
local ids = {
	"Roundhouse",
	"MissionSanSaba",
	"WattzDistribution",
	"WebbAirfield",
	"PerdidoRefinery",
	"FortPhantom",
	"DevilsSinkhole",
	"I20Loop",
	"RustMaw",
}
return function(bible)
	local byId, slots = {}, {}
	for _, region in bible.Regions do
		assert(not byId[region.id], region.id)
		byId[region.id] = region
	end
	for index, id in ids do
		local region = assert(byId[id], id)
		slots[index] = { key = keys[index], name = region.name, x = region.x, z = region.z, id = id }
	end
	return slots, assert(byId.FortWorth, "Missing Fort Worth reservation")
end
