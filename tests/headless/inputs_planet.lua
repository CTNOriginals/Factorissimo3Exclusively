-- Checks that only the resources of the floor's planet count, with Space Age adding other planets

local function researchWithPrerequisites(technology)
	for _, prerequisite in pairs(technology.prerequisites) do
		if not prerequisite.researched then
			researchWithPrerequisites(prerequisite)
		end
	end
	technology.researched = true
end

-- The signal left in the first slot after the combinator was given one and sorted
local function offer(player, combinator, kind, name)
	local behavior = combinator.get_or_create_control_behavior()
	local section = behavior.get_section(1) or behavior.add_section()
	section.set_slot(1, { value = { type = kind, name = name, quality = "normal" }, min = 1 })

	player.opened = combinator
	player.opened = nil

	local signal = section.get_slot(1).value
	return signal and signal.name
end

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST there are no other planets without Space Age, nothing to check")
		return
	end

	local player = game.players[1]
	-- The picker only opens for a combinator in reach
	player.character_reach_distance_bonus = 1000
	local technologies = player.force.technologies
	local combinator = assert(player.surface.find_entities_filtered({ name = "constant-combinator" })[1], "no combinator")

	-- Discovering a planet does not mine anything there
	local mined = {
		["planet-discovery-vulcanus"] = { "calcite-processing", "tungsten-carbide" },
		["planet-discovery-gleba"] = { "agriculture", "heating-tower" },
		["planet-discovery-fulgora"] = { "recycling" },
		["planet-discovery-aquilo"] = { "lithium-processing" },
	}
	for discovery, followers in pairs(mined) do
		researchWithPrerequisites(technologies[discovery])
		for _, name in ipairs(followers) do
			assert(not technologies[name].researched, name .. " is researched by " .. discovery)
		end
	end

	-- Even with everything researched, what only another planet gives stays out
	player.force.research_all_technologies()
	local elsewhere = {
		item = { "scrap", "calcite", "tungsten-ore", "holmium-ore", "ice", "carbon", "spoilage", "lithium", "pentapod-egg" },
		fluid = { "lava", "ammoniacal-solution", "fluorine", "lithium-brine" },
	}
	for kind, names in pairs(elsewhere) do
		for _, name in ipairs(names) do
			assert(offer(player, combinator, kind, name) == nil, name .. " can be picked")
		end
	end

	assert(offer(player, combinator, "item", "stone") == "stone", "stone is cleared")
	assert(offer(player, combinator, "fluid", "water") == "water", "water is cleared")
	assert(offer(player, combinator, "item", "raw-fish") == "raw-fish", "raw fish is cleared")
end
