-- Resolve the local survey once. Paths paint the surface, never the navigation graph.
return function(layout, site, roads)
	local entries = {}
	-- Asphalt survives in two uneven forecourt strips. Only paint material.
	if site.key == "loop" then
		for _, r in
			{ { 67, -76, 119, -75, 19 }, { 56, -67, 26, -53, 9 }, { 93, -72, 95, -14, 11 }, { 117, -48, 148, -38, 9 } }
		do
			table.insert(roads, {
				ax = site.x + r[1],
				az = site.z + r[2],
				bx = site.x + r[3],
				bz = site.z + r[4],
				halfWidth = r[5],
				shoulder = 3,
				elevationA = 0,
				elevationB = 0,
			})
		end
	end
	local city = false
	local function add(kind, ...)
		local entry = { kind, ... }
		if city then
			assert(kind == "prop", "City blocks use the premade kit")
			entry.city = true
		end
		table.insert(entries, entry)
	end
	layout({
		city = function()
			city = true
		end,
		hall = function(...)
			add("hall", ...)
		end,
		tower = function(...)
			add("tower", ...)
		end,
		prop = function(...)
			add("prop", ...)
		end,
		wall = function(...)
			add("wall", ...)
		end,
		path = function(x, z, ex, ez, width)
			table.insert(roads, {
				ax = site.x + x,
				az = site.z + z,
				bx = site.x + ex,
				bz = site.z + ez,
				halfWidth = width / 2,
				shoulder = 3,
				isDirt = true,
				elevationA = 0,
				elevationB = 0,
			})
		end,
	})
	return entries
end
