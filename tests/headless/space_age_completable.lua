-- Plays through the Space Age tech tree with only what the floors feed in, to see that nothing is left without a source.
--
-- Over and over: take the inputs of every planet that has been reached, make everything the enabled recipes can
-- make out of what there is, and research what that pays for. Technologies that ask for mining or capturing
-- are left to the scenario, so the play stalls when it does not research them.

local helpers = require("tests._helpers")

local planets = { "nauvis", "vulcanus", "gleba", "fulgora", "aquilo" }

local chunks = {
	"metallic-asteroid-chunk", "carbonic-asteroid-chunk", "oxide-asteroid-chunk", "promethium-asteroid-chunk",
}

return function()
	if not script.active_mods["space-age"] then
		log("HEADLESS TEST this plays through Space Age, nothing to check without it")
		return
	end

	local player = game.players[1]
	player.character_reach_distance_bonus = 1000
	local force = player.force

	---@type {[string]: true} What there is, as "<kind>/<name>"
	local have = {}
	local grew

	local function add(kind, name)
		local key = kind .. "/" .. name
		if not have[key] then
			have[key] = true
			grew = true
		end
	end

	local function hasItem(name)
		return have["item/" .. name] == true
	end

	local function reached(planet)
		return game.planets[planet].surface ~= nil
	end

	-- Entities that craft, by the category
	local machines = {}
	for _, entity in pairs(prototypes.entity) do
		for category in pairs(entity.crafting_categories or {}) do
			machines[category] = machines[category] or {}
			table.insert(machines[category], entity)
		end
	end

	local function hasMachine(category)
		for _, entity in ipairs(machines[category] or {}) do
			if entity.type == "character" then
				return true
			end
			for _, item in pairs(entity.items_to_place_this or {}) do
				if hasItem(item.name) then
					return true
				end
			end
		end
		return false
	end

	local function canCraft(recipe)
		for _, ingredient in pairs(recipe.ingredients) do
			if not have[ingredient.type .. "/" .. ingredient.name] then
				return false
			end
		end
		for _, category in pairs(recipe.prototype.categories) do
			if hasMachine(category) then
				return true
			end
		end
		return false
	end

	local function gather()
		for _, planet in ipairs(planets) do
			if reached(planet) then
				for _, choice in ipairs(helpers.pick(player, helpers.visit(player, planet))) do
					local slash = choice:find("/", 1, true)
					add(choice:sub(1, slash - 1), choice:sub(slash + 1))
				end
			end
		end

		if force.technologies["space-platform"].researched and hasItem("asteroid-collector") then
			for _, name in ipairs(chunks) do
				add("item", name)
			end
		end
	end

	local function craft()
		for _, recipe in pairs(force.recipes) do
			if recipe.enabled and not recipe.prototype.parameter and canCraft(recipe) then
				for _, product in pairs(recipe.products) do
					add(product.type, product.name)
				end
			end
		end

		for key in pairs(have) do
			local item = key:sub(1, 5) == "item/" and prototypes.item[key:sub(6)]
			if item then
				if item.spoil_result then
					add("item", item.spoil_result.name)
				end
				if item.burnt_result then
					add("item", item.burnt_result.name)
				end
				for _, product in pairs(item.rocket_launch_products or {}) do
					add("item", product.name)
				end
			end
		end
	end

	local function named(value)
		return type(value) == "table" and value.name or value
	end

	local canTrigger = {
		["craft-item"] = function(trigger)
			return hasItem(named(trigger.item))
		end,
		["craft-fluid"] = function(trigger)
			return have["fluid/" .. named(trigger.fluid)] == true
		end,
		["build-entity"] = function(trigger)
			return hasItem(named(trigger.entity))
		end,
		["create-space-platform"] = function()
			return hasItem("rocket-silo") and hasItem("space-platform-starter-pack")
		end,
		["send-item-to-orbit"] = function(trigger)
			return hasItem("rocket-silo") and hasItem(named(trigger.item))
		end,
	}

	local function canResearch(technology)
		for _, prerequisite in pairs(technology.prerequisites) do
			if not prerequisite.researched then
				return false
			end
		end

		local trigger = technology.prototype.research_trigger
		if trigger then
			return canTrigger[trigger.type] ~= nil and canTrigger[trigger.type](trigger)
		end

		for _, ingredient in pairs(technology.research_unit_ingredients) do
			if not hasItem(ingredient.name) then
				return false
			end
		end
		return hasItem("lab")
	end

	-- Endless technologies never count as researched, and nothing needs their levels
	local function isEndless(technology)
		return technology.prototype.max_level > 100000
	end

	local function research()
		for _, technology in pairs(force.technologies) do
			if technology.enabled and not technology.researched and not isEndless(technology) and canResearch(technology) then
				technology.researched = true
				grew = true
			end
		end
	end

	-- Going somewhere takes a space platform
	local function travel()
		for _, planet in ipairs(planets) do
			local discovery = force.technologies["planet-discovery-" .. planet]
			if discovery and discovery.researched and force.technologies["space-platform"].researched and not reached(planet) then
				game.planets[planet].create_surface()
				grew = true
			end
		end
	end

	repeat
		grew = false
		gather()
		craft()
		research()
		travel()
	until not grew

	local stuck = {}
	for name, technology in pairs(force.technologies) do
		if technology.enabled and not technology.prototype.hidden and not technology.researched and not isEndless(technology) then
			table.insert(stuck, name)
		end
	end

	-- Items that no recipe makes in any game: the planners, and the pistol that a player starts with
	local never = {
		["blueprint"] = true,
		["blueprint-book"] = true,
		["deconstruction-planner"] = true,
		["upgrade-planner"] = true,
		["pistol"] = true,
	}

	local missing = {}
	for name, item in pairs(prototypes.item) do
		local unobtainable = item.hidden or item.parameter or item.has_flag("only-in-cursor") or never[name]
			-- Factorissimo's factories with something in them, which only come from picking one up
			or name:find("-instantiated", 1, true)
		if not unobtainable and not hasItem(name) then
			table.insert(missing, name)
		end
	end

	table.sort(stuck)
	table.sort(missing)
	assert(#stuck == 0 and #missing == 0,
		"cannot research: " .. table.concat(stuck, " ") .. " | cannot get: " .. table.concat(missing, " "))
end
