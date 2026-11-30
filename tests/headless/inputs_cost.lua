-- Checks that uranium ore is paid for with sulfuric acid, 1 per ore, and that other inputs are free.
-- Also that an input stops once its resource is locked again.

local offsets = {
	[defines.direction.north] = { 0, -1 },
	[defines.direction.east] = { 1, 0 },
	[defines.direction.south] = { 0, 1 },
	[defines.direction.west] = { -1, 0 },
}

local function moved(position, offset, distance)
	return { x = position.x + offset[1] * distance, y = position.y + offset[2] * distance }
end

-- Puts a belt on the gap of the combinator and into the factory, then picks the resource for it
local function feed(player, combinator, name)
	local offset = offsets[combinator.direction]
	local belts = {}

	for distance = 1, 3 do
		local belt = combinator.surface.create_entity({
			name = "transport-belt",
			position = moved(combinator.position, offset, distance),
			direction = combinator.direction,
			force = combinator.force,
		})
		assert(belt, "no belt for " .. name)
		table.insert(belts, belt)
	end

	local behavior = combinator.get_or_create_control_behavior()
	local section = behavior.get_section(1) or behavior.add_section()
	section.set_slot(1, { value = { type = "item", name = name, quality = "normal" }, min = 1 })
	player.opened = combinator
	player.opened = nil

	return belts, section
end

local function countOn(belts, name)
	local count = 0
	for _, belt in ipairs(belts) do
		for lane = 1, 2 do
			count = count + belt.get_transport_line(lane).get_item_count(name)
		end
	end
	return count
end

return function()
	local player = game.players[1]
	-- The picker only opens for a combinator in reach
	player.character_reach_distance_bonus = 1000
	local force = player.force
	force.research_all_technologies()

	local surface = player.surface
	local combinators = surface.find_entities_filtered({ name = "constant-combinator" })
	local uranium, iron = combinators[1], combinators[#combinators]

	local uraniumBelts, uraniumSection = feed(player, uranium, "uranium-ore")
	local ironBelts = feed(player, iron, "iron-ore")

	local inward = offsets[uranium.direction]
	local behind = moved(uranium.position, { -inward[1], -inward[2] }, 1)
	local pipe = assert(surface.find_entities_filtered({ position = behind, name = "pipe" })[1], "no cost pipe built")
	assert(surface.count_entities_filtered({ position = iron.position, radius = 2, name = "pipe" }) == 0, "iron has cost pipes")

	local ticks = 0
	local supplied = 10

	return function()
		ticks = ticks + 1

		if ticks == 10 then
			assert(countOn(uraniumBelts, "uranium-ore") == 0, "uranium comes in without acid")
			assert(countOn(ironBelts, "iron-ore") > 0, "no free iron comes in")
			pipe.insert_fluid({ name = "sulfuric-acid", amount = supplied })
		elseif ticks == 200 then
			local ore = countOn(uraniumBelts, "uranium-ore")
			-- The acid spreads over the connected pipes, so all of them are counted
			local fluid = pipe.get_fluid_segment_fluid(1)
			local left = fluid and fluid.amount or 0
			assert(ore > 0, "no uranium comes in with acid")
			assert(math.abs(supplied - left - ore) < 0.01, ore .. " ore used " .. (supplied - left) .. " acid")
			log("HEADLESS TEST " .. ore .. " uranium ore used " .. (supplied - left) .. " sulfuric acid")

			force.reset()
		elseif ticks == 210 then
			assert(uraniumSection.get_slot(1).value == nil, "locked uranium is still picked")
			assert(surface.count_entities_filtered({ position = behind, name = "pipe" }) == 0, "cost pipes are left")
			return true
		end
	end
end
