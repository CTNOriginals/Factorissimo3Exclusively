-- Checks which resources the picker offers: at the start, and once everything is researched

-- The inputs in the picker of the combinator, as "<kind>/<name>"
local function pick(player, combinator)
	player.opened = combinator
	local frame = assert(player.gui.screen["factorissimo3-exclusively-input"], "no input gui opened")

	local choices = {}
	local function walk(element)
		if element.type == "sprite-button" and element.style.name == "slot_button" and element.sprite ~= "utility/trash" then
			table.insert(choices, element.sprite)
		end
		for _, child in pairs(element.children) do
			walk(child)
		end
	end
	walk(frame)

	player.opened = nil
	return table.concat(choices, " ")
end

return function()
	local player = game.players[1]
	-- The picker only opens for a combinator in reach
	player.character_reach_distance_bonus = 1000
	local combinator = assert(player.surface.find_entities_filtered({ name = "constant-combinator" })[1], "no combinator")

	-- Wood and raw fish are gathered by hand, and no recipe makes them
	local start = pick(player, combinator)
	local expected = "item/wood item/coal item/stone item/iron-ore item/copper-ore item/raw-fish"
	assert(start == expected, "at the start: " .. start)

	-- Water and crude oil are only listed if emptying their barrels does not count as a recipe that makes them
	player.force.research_all_technologies()
	local all = pick(player, combinator)
	-- Space Age adds biter eggs, which no nest is there to give
	local eggs = script.active_mods["space-age"] and " item/biter-egg" or ""
	expected = "item/wood item/coal item/stone item/iron-ore item/copper-ore item/uranium-ore item/raw-fish" .. eggs
		.. " fluid/water fluid/crude-oil"
	assert(all == expected, "with everything researched: " .. all)

	log("HEADLESS TEST choices: " .. all)
end
