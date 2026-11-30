-- Checks that every planet gets a floor with nothing outside of it, and offers its own resources

local helpers = require("tests._helpers")

-- What the picker of each planet offers once everything is researched
local expected = {
	vulcanus = {
		"item/coal", "item/calcite", "item/tungsten-ore", "item/stone", "item/iron-ore", "item/copper-ore",
		"item/carbon", "item/sulfur", "fluid/sulfuric-acid", "fluid/lava",
	},
	gleba = {
		"item/stone", "item/wood", "item/iron-ore", "item/copper-ore", "item/yumako", "item/jellynut",
		"item/pentapod-egg", "fluid/water",
	},
	fulgora = { "item/scrap", "fluid/heavy-oil" },
	aquilo = {
		"item/ice", "item/lithium", "fluid/crude-oil", "fluid/lithium-brine", "fluid/fluorine",
		"fluid/ammoniacal-solution",
	},
}

-- Technologies that ask for mining something on the planet
local mined = {
	vulcanus = { "calcite-processing", "tungsten-carbide" },
	gleba = { "agriculture", "heating-tower", "yumako", "jellynut" },
	fulgora = { "recycling" },
	aquilo = { "lithium-processing" },
}

local function checkFloor(surface)
	local name = surface.name
	surface.request_to_generate_chunks({ 0, 0 }, 3)
	surface.force_generate_chunk_requests()

	local tile = surface.get_tile(0, 0).name
	-- Aquilo freezes its tiles
	assert(tile == "factory-floor" or tile == "factory-floor-frozen", name .. ": the middle is " .. tile)
	tile = surface.get_tile(60, 60).name
	assert(tile == "out-of-map", name .. ": outside the floor is " .. tile)

	local poles = surface.count_entities_filtered({ name = "factorissimo3-exclusively-floor-pole" })
	assert(poles == 1, name .. ": expected 1 floor pole, found " .. poles)
	assert(surface.count_entities_filtered({ name = "constant-combinator" }) > 0, name .. ": no input combinators")

	local natural = surface.find_entities_filtered({ force = { "neutral", "enemy" } })
	assert(#natural == 0, name .. ": left on the floor is " .. (natural[1] and natural[1].name or ""))

	local main = game.surfaces["nauvis"]
	assert(surface.map_gen_settings.width == main.map_gen_settings.width, name .. ": the map is not limited")
	assert(surface.solar_power_multiplier == 1 and surface.get_property("solar-power") == 0, name .. ": has solar power")
	assert(surface.freeze_daytime == (name ~= "fulgora"), name .. ": daytime is wrong")
end

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST there are no other planets without Space Age, nothing to check")
		return
	end

	local player = game.players[1]
	player.character_reach_distance_bonus = 1000
	local force = player.force
	local technologies = force.technologies

	for planet, followers in pairs(mined) do
		helpers.researchWithPrerequisites(technologies["planet-discovery-" .. planet])
		local surface = game.planets[planet].create_surface()
		checkFloor(surface)
		local spawn = force.get_spawn_position(surface)
		assert(spawn.x == 0 and spawn.y == 0, planet .. ": spawn is " .. spawn.x .. "," .. spawn.y)

		for _, name in ipairs(followers) do
			assert(technologies[name].researched, name .. " is not researched with the floor of " .. planet)
		end
	end

	force.research_all_technologies()
	-- The lights and greenhouse upgrades reach every floor
	local greenhouse = technologies["factory-upgrade-greenhouse"]
	for planet in pairs(expected) do
		local surface = game.planets[planet].surface
		if planet ~= "fulgora" then
			assert(surface.daytime == 1, planet .. " is not lit, daytime " .. surface.daytime)
		end
		if greenhouse and greenhouse.researched then
			assert(surface.get_property("solar-power") > 0, planet .. " has no solar power after the greenhouse")
		end
	end

	for planet, inputs in pairs(expected) do
		local combinator = helpers.visit(player, planet)
		local offered = helpers.pickSorted(player, combinator)
		assert(offered == helpers.sorted(inputs), planet .. " offers: " .. offered)
		log("HEADLESS TEST " .. planet .. ": " .. offered)
	end

	-- Factories on a planet floor work like on the main one
	local surface = game.planets["vulcanus"].surface
	local factory = assert(surface.create_entity({
		name = "factory-1",
		position = { 0, -10 },
		force = force,
		raise_built = true,
	}), "no factory placed on vulcanus")
	local inside = remote.call("factorissimo", "get_factory_by_entity", factory)
	assert(inside and inside.inside_surface.valid, "the factory on vulcanus has no inside")
	assert(inside.inside_surface.name == "vulcanus-factory-floor", "inside is " .. inside.inside_surface.name)
	local x, y = inside.inside_x, inside.inside_y
	local tile = inside.inside_surface.get_tile(x, y)
	assert(tile.valid and tile.name ~= "out-of-map", "the inside of the factory is not built")
end
