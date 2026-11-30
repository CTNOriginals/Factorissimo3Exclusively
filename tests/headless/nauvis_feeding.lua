-- Checks that every input of the main floor feeds its belt or pipe, in a game with or without Space Age

local helpers = require("tests._helpers")

local offsets = {
	[defines.direction.north] = { 0, -1 },
	[defines.direction.east] = { 1, 0 },
	[defines.direction.south] = { 0, 1 },
	[defines.direction.west] = { -1, 0 },
}

return function()
	local player = game.players[1]
	player.character_reach_distance_bonus = 1000
	local force = player.force
	force.research_all_technologies()

	local surface = player.surface
	local combinators = surface.find_entities_filtered({ name = helpers.inputNames })
	local choices = helpers.pick(player, combinators[1])
	local expected = script.active_mods["space-age"] and 10 or 9
	assert(#choices == expected, "offered: " .. table.concat(choices, " "))

	---@type {kind: string, name: string, target: LuaEntity, combinator: LuaEntity}[]
	local cases = {}
	for index, choice in ipairs(choices) do
		local slash = choice:find("/", 1, true)
		local kind, name = choice:sub(1, slash - 1), choice:sub(slash + 1)
		-- Apart from each other, so their pipes do not connect
		local combinator = combinators[index * 3]

		local offset = offsets[combinator.direction]
		local target = assert(surface.create_entity({
			name = kind == "item" and "transport-belt" or "pipe",
			position = { combinator.position.x + offset[1], combinator.position.y + offset[2] },
			direction = combinator.direction,
			force = force,
		}), "no target for " .. name)

		local behavior = combinator.get_or_create_control_behavior()
		local section = behavior.get_section(1) or behavior.add_section()
		section.set_slot(1, { value = { type = kind, name = name, quality = "normal" }, min = 1 })
		player.opened = combinator
		player.opened = nil

		table.insert(cases, { kind = kind, name = name, target = target, combinator = combinator })
	end

	local ticks = 0
	return function()
		ticks = ticks + 1

		-- Uranium ore is paid for with acid, in the pipe behind its combinator
		if ticks == 2 then
			for _, case in ipairs(cases) do
				if case.name == "uranium-ore" then
					local offset = offsets[case.combinator.direction]
					local position = case.combinator.position
					local pipe = surface.find_entities_filtered({
						position = { position.x - offset[1], position.y - offset[2] },
						name = "pipe",
					})[1]
					assert(pipe, "no acid pipe for uranium ore")
					pipe.insert_fluid({ name = "sulfuric-acid", amount = 50 })
				end
			end
		end

		if ticks < 30 then
			return false
		end

		local missing = {}
		for _, case in ipairs(cases) do
			local count
			if case.kind == "item" then
				count = case.target.get_transport_line(defines.transport_line.left_line).get_item_count(case.name)
					+ case.target.get_transport_line(defines.transport_line.right_line).get_item_count(case.name)
			else
				count = case.target.get_fluid_count(case.name)
			end
			if count <= 0 then
				table.insert(missing, case.name)
			end
		end
		assert(#missing == 0, "does not come in: " .. table.concat(missing, " "))
		return true
	end
end
