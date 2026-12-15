-- Resolve the local survey once. Paths paint the surface, never the navigation graph.
return function(layout, site, roads)
	local entries = {}
	local function add(kind, ...)
		table.insert(entries, { kind, ... })
	end
	layout({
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
			table.insert(
				roads,
				{
					ax = site.x + x,
					az = site.z + z,
					bx = site.x + ex,
					bz = site.z + ez,
					halfWidth = width / 2,
					shoulder = 3,
					isDirt = true,
					elevationA = 0,
					elevationB = 0,
				}
			)
		end,
	})
	return entries
end
