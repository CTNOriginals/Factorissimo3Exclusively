-- Checks that the inputs on the planet floors feed their belts and pipes, and that the usual buildings fit there

local helpers = require("tests._helpers")

local offsets = {
	[defines.direction.north] = { 0, -1 },
	[defines.direction.east] = { 1, 0 },
	[defines.direction.south] = { 0, 1 },
	[defines.direction.west] = { -1, 0 },
}

local cases = {
	{ planet = "vulcanus", kind = "item", name = "tungsten-ore" },
	{ planet = "vulcanus", kind = "fluid", name = "lava" },
	{ planet = "gleba", kind = "item", name = "yumako" },
	{ planet = "gleba", kind = "item", name = "pentapod-egg" },
	{ planet = "fulgora", kind = "item", name = "scrap" },
	{ planet = "fulgora", kind = "fluid", name = "heavy-oil" },
	{ planet = "aquilo", kind = "item", name = "ice" },
	{ planet = "aquilo", kind = "fluid", name = "ammoniacal-solution" },
}

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST there are no other planets without Space Age, nothing to check")
		return
	end

	local player = game.players[1]
	player.character_reach_distance_bonus = 1000
	local force = player.force
	force.research_all_technologies()

	local main = game.surfaces["nauvis"].count_entities_filtered({ name = "constant-combinator" })
	local used = {}
	local targets = {}

	for index, case in ipairs(cases) do
		if not game.planets[case.planet].surface then
			local surface = game.planets[case.planet].create_surface()
			local count = surface.count_entities_filtered({ name = "constant-combinator" })
			assert(count == main, case.planet .. " has " .. count .. " combinators, the main floor " .. main)

			for _, name in ipairs({ "rocket-silo", "cargo-landing-pad", "heating-tower", "foundry" }) do
				assert(surface.can_place_entity({ name = name, position = { 0, -15 }, force = force }),
					"no room for a " .. name .. " on " .. case.planet)
			end
		end

		helpers.visit(player, case.planet)
		local surface = player.surface
		used[case.planet] = (used[case.planet] or 0) + 1
		-- Far apart, so their pipes do not connect
		local combinator = surface.find_entities_filtered({ name = "constant-combinator" })[used[case.planet] * 5]

		local offset = offsets[combinator.direction]
		local target = assert(surface.create_entity({
			name = case.kind == "item" and "transport-belt" or "pipe",
			position = { combinator.position.x + offset[1], combinator.position.y + offset[2] },
			direction = combinator.direction,
			force = force,
		}), "no target for " .. case.name)

		local behavior = combinator.get_or_create_control_behavior()
		local section = behavior.get_section(1) or behavior.add_section()
		section.set_slot(1, { value = { type = case.kind, name = case.name, quality = "normal" }, min = 1 })
		player.opened = combinator
		player.opened = nil

		targets[index] = target
	end

	local ticks = 0
	return function()
		ticks = ticks + 1
		if ticks < 10 then
			return false
		end

		for index, case in ipairs(cases) do
			local target = targets[index]
			local count = 0
			if case.kind == "item" then
				count = target.get_transport_line(1).get_item_count(case.name)
					+ target.get_transport_line(2).get_item_count(case.name)
			else
				count = target.get_fluid_count(case.name)
			end
			assert(count > 0, case.name .. " does not come in on " .. case.planet)
		end

		return true
	end
end
