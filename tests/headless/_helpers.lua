-- Shared by the tests. Files starting with an underscore are not run as tests.

local M = {}

-- The input combinators, and their copy for planets with lightning
M.inputNames = { "constant-combinator", "factorissimo3-exclusively-lightning-proof-input" }

-- The inputs in the picker of the combinator, as "<kind>/<name>" in the order they are listed
M.pick = function(player, combinator)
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
	return choices
end

-- The same inputs sorted, to compare which are offered whatever their order
M.pickSorted = function(player, combinator)
	local choices = M.pick(player, combinator)
	table.sort(choices)
	return table.concat(choices, " ")
end

M.sorted = function(list)
	table.sort(list)
	return table.concat(list, " ")
end

M.researchWithPrerequisites = function(technology)
	for _, prerequisite in pairs(technology.prerequisites) do
		if not prerequisite.researched then
			M.researchWithPrerequisites(prerequisite)
		end
	end
	technology.researched = true
end

-- Moves the player to the floor of the planet and returns one of its combinators
M.visit = function(player, planet)
	local surface = assert(game.planets[planet].surface, planet .. " has no surface")
	assert(player.teleport({ 0, 0 }, surface), "cannot teleport to " .. planet)
	return assert(surface.find_entities_filtered({ name = M.inputNames })[1], "no combinator on " .. planet)
end

return M
