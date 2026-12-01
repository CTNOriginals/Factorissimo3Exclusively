-- Checks the inputs on Aquilo, where everything on the floor freezes: with a heat pipe on the floor diagonally
-- behind the gap, every input comes through it, and without one nothing does

local helpers = require("tests._helpers")

local offsets = {
	[defines.direction.north] = { 0, -1 },
	[defines.direction.east] = { 1, 0 },
	[defines.direction.south] = { 0, 1 },
	[defines.direction.west] = { -1, 0 },
}

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST there is no Aquilo without Space Age, nothing to check")
		return
	end

	local player = game.players[1]
	player.character_reach_distance_bonus = 1000
	local force = player.force
	force.research_all_technologies()

	local surface = game.planets["aquilo"].create_surface()
	helpers.visit(player, "aquilo")
	local combinators = surface.find_entities_filtered({ name = helpers.inputNames })
	local choices = helpers.pick(player, combinators[1])
	assert(#choices == 6, "offered: " .. table.concat(choices, " "))

	local pole = surface.find_entities_filtered({ name = "factorissimo3-exclusively-floor-pole" })[1]
	assert(not pole.frozen, "the floor pole is frozen")
	assert(surface.can_place_entity({ name = "heating-tower", position = { 0, 10 }, force = force }), "no room to heat")

	---@type {kind: string, name: string, behind: LuaEntity, heat: LuaEntity?}[]
	local cases = {}
	local used = 0
	for _, heated in ipairs({ true, false }) do
		for _, choice in ipairs(choices) do
			local slash = choice:find("/", 1, true)
			local kind, name = choice:sub(1, slash - 1), choice:sub(slash + 1)
			used = used + 1
			-- Apart from each other, so neither their pipes nor their heat reach one another
			local combinator = combinators[(used * 5) % #combinators + 1]
			assert(not combinator.frozen, "an input combinator is frozen")

			local offset = offsets[combinator.direction]
			local function inwards(distance, aside)
				return {
					combinator.position.x + offset[1] * distance - offset[2] * aside,
					combinator.position.y + offset[2] * distance + offset[1] * aside,
				}
			end

			local entities = {}
			for distance = 1, 2 do
				entities[distance] = assert(surface.create_entity({
					name = kind == "item" and "transport-belt" or "pipe",
					position = inwards(distance, 0),
					direction = combinator.direction,
					force = force,
				}), "no room for " .. name)
			end

			local heat
			if heated then
				assert(surface.can_place_entity({ name = "heat-pipe", position = inwards(2, 1), force = force }),
					"no room for a heat pipe beside " .. name)
				heat = surface.create_entity({ name = "heat-pipe", position = inwards(2, 1), force = force })
			end

			local behavior = combinator.get_or_create_control_behavior()
			local section = behavior.get_section(1) or behavior.add_section()
			assert(section.set_slot(1, { value = { type = kind, name = name, quality = "normal" }, min = 1 }) == nil)
			player.opened = combinator
			player.opened = nil

			table.insert(cases, { kind = kind, name = name, behind = entities[2], heat = heat })
		end
	end

	local ticks = 0
	return function()
		ticks = ticks + 1
		for _, case in ipairs(cases) do
			if case.heat then
				case.heat.temperature = 500
			end
		end
		if ticks < 600 then
			return false
		end

		local report = {}
		for _, case in ipairs(cases) do
			local count
			if case.kind == "item" then
				count = case.behind.get_transport_line(defines.transport_line.left_line).get_item_count(case.name)
					+ case.behind.get_transport_line(defines.transport_line.right_line).get_item_count(case.name)
			else
				count = case.behind.get_fluid_count(case.name)
			end
			local label = (case.heat and "heated " or "unheated ") .. case.name
			log("HEADLESS TEST " .. label .. ": " .. count .. " behind the gap, frozen " .. tostring(case.behind.frozen))
			if case.heat and count <= 0 or not case.heat and not case.behind.frozen then
				table.insert(report, label)
			end
		end
		assert(#report == 0, "not as expected: " .. table.concat(report, ", "))
		return true
	end
end
