-- Checks that inputs unlock with what harvests them, and that the mine-entity technologies follow

local const = {
	frame = "factorissimo3-exclusively-input",
}

-- Set of the inputs in the picker of the combinator, as "<kind>/<name>"
local function pick(player, combinator)
	player.opened = combinator
	local frame = assert(player.gui.screen[const.frame], "no input gui opened")

	local choices = {}
	local function walk(element)
		if element.type == "sprite-button" and element.sprite ~= "" then
			choices[element.sprite] = true
		end
		for _, child in pairs(element.children) do
			walk(child)
		end
	end
	walk(frame)

	player.opened = nil
	return choices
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

local function researchWithPrerequisites(technology)
	for _, prerequisite in pairs(technology.prerequisites) do
		if not prerequisite.researched then
			researchWithPrerequisites(prerequisite)
		end
	end
	technology.researched = true
end

return function()
	local player = game.players[1]
	-- The picker only opens for a combinator in reach
	player.character_reach_distance_bonus = 1000
	local force = player.force
	local technologies = force.technologies
	local combinator = assert(player.surface.find_entities_filtered({ name = "constant-combinator" })[1], "no combinator")

	local function expect(step, name, unlocked)
		assert((pick(player, combinator)[name] == true) == unlocked, step .. ": " .. name .. (unlocked and " is missing" or " is offered"))
	end

	expect("start", "item/iron-ore", true)
	expect("start", "fluid/water", false)
	expect("start", "fluid/crude-oil", false)
	expect("start", "item/uranium-ore", false)
	assert(offer(player, combinator, "fluid", "water") == nil, "a locked signal is not cleared")
	assert(offer(player, combinator, "item", "iron-plate") == nil, "a crafted item is not cleared")
	assert(offer(player, combinator, "item", "iron-ore") == "iron-ore", "an unlocked signal is cleared")

	-- Water comes with the offshore pump
	researchWithPrerequisites(technologies["steam-power"])
	expect("steam power", "fluid/water", true)
	expect("steam power", "fluid/crude-oil", false)
	assert(offer(player, combinator, "fluid", "water") == "water", "unlocked water is cleared")

	technologies["steam-power"].researched = false
	expect("steam power reversed", "fluid/water", false)
	technologies["steam-power"].researched = true

	-- Crude oil comes with the pumpjack, which also researches oil processing
	assert(not technologies["oil-processing"].researched, "oil processing is researched early")
	researchWithPrerequisites(technologies["oil-gathering"])
	expect("oil gathering", "fluid/crude-oil", true)
	assert(technologies["oil-processing"].researched, "oil processing is not researched with the pumpjack")

	-- Uranium takes both a drill that takes fluid and the research, the burner drill does not count
	assert(force.recipes["burner-mining-drill"].enabled, "no burner drill")
	researchWithPrerequisites(technologies["electric-mining-drill"])
	expect("electric drill without mining with fluid", "item/uranium-ore", false)
	assert(not technologies["uranium-processing"].researched, "uranium processing is researched early")

	researchWithPrerequisites(technologies["uranium-mining"])
	assert(force.mining_with_fluid, "uranium mining gives no mining with fluid")
	expect("uranium mining", "item/uranium-ore", true)
	assert(technologies["uranium-processing"].researched, "uranium processing is not researched with uranium ore")

	-- The burner drill is in the same category, but has no fluidbox for the acid
	force.recipes["electric-mining-drill"].enabled = false
	technologies["steam-power"].researched = false
	expect("only the burner drill", "item/uranium-ore", false)

	force.reset_technology_effects()
	expect("effects reset", "item/uranium-ore", true)

	force.mining_with_fluid = false
	technologies["steam-power"].researched = true
	expect("flag turned off", "item/uranium-ore", false)

	-- Reversing a technology that was researched by mining leaves it reversed
	technologies["oil-processing"].researched = false
	assert(not technologies["oil-processing"].researched, "reversing oil processing did not stick")

	force.reset()
	expect("force reset", "fluid/water", false)
	expect("force reset", "fluid/crude-oil", false)
	expect("force reset", "item/uranium-ore", false)
	expect("force reset", "item/iron-ore", true)

	-- A technology that is researched without its prerequisites does not skip them for the one that follows
	force.recipes["pumpjack"].enabled = true
	technologies["automation"].researched = true
	expect("pumpjack by script", "fluid/crude-oil", true)
	assert(not technologies["oil-processing"].researched, "oil processing skipped its prerequisites")
end
