-- Detects which resources can be fed in on a planet, and which of them a force can harvest.
--
-- Inputs are what only the world gives on the planet: its resource deposits and the fluids of its tiles,
-- plus what mining its trees, rocks, fish and plants gives, minus anything of that which can be made from the rest.
-- Eggs are added to the planet they are from, since only enemies give them and no floor has any.
-- A force unlocks them with what harvests them:
--   - trees, rocks, fish, plants and resources a character can mine are open from the start
--   - other resources need a mining drill of their category that the force can build.
--     Resources mined with a fluid also need that drill to take a fluid, and the mining with fluid research
--   - the fluid of a tile needs an offshore pump that the force can build
--   - eggs need the technology that first uses them
--
-- This only reads prototypes and forces. unlocks.lua stores the result and keeps it up to date.

---@class (exact) InputHarvest
---@field method "hand" | "drill" | "pump" | "technology"
---@field technology string? Technology that unlocks it
---@field entity string? Entity that is mined for it
---@field category string? Resource category a drill needs
---@field cost InputCost? Fluid it takes to mine

---@class (exact) InputSource
---@field kind InputKind
---@field name string
---@field harvests InputHarvest[] Every way to get it, any one of them unlocks it

---@class (exact) UnlockedInput
---@field cost InputCost?

---@class (exact) UnlockedSources
---@field inputs {[string]: UnlockedInput} Keyed by M.key
---@field entities {[string]: true} Entities the force can mine, by name

---@class (exact) MakingRecipe
---@field ingredients string[] Keys, see M.key
---@field products string[] Keys, see M.key

local M = {}

---Entity types the world is made of, besides resources
local naturalTypes = {
	["tree"] = true,
	["simple-entity"] = true,
	["fish"] = true,
	["plant"] = true,
}

---Per item override rules per planet: true offers an input although recipes there make it, false never offers it
---@type {[string]: {[string]: boolean}}
local overrides = {
	-- Foundries get stone out of lava, but building the first one takes stone
	vulcanus = { ["item/stone"] = true },
	-- Ruins and icebergs also give these, which are made things rather than raw materials
	fulgora = { ["item/iron-stick"] = false },
	aquilo = { ["item/ice-platform"] = false },
}

---Items that only enemies give, per planet, with the technology that first uses them
---@type {[string]: {[string]: string}}
local enemyItems = {
	nauvis = { ["biter-egg"] = "biter-egg-handling" },
	gleba = { ["pentapod-egg"] = "biochamber" },
}

---The required fluid of a resource is per this many mining operations
local miningFluidBatch = 10

-- Everything below is only derived from prototypes, so it is the same for everyone and safe to keep out of storage

---@type {[string]: InputSource[]} Keyed by the planet
local worldSources = {}
---@type {[string]: string[]}? Names of the recipes that give an item, by item name
local itemRecipes
---@type {drills: LuaEntityPrototype[], pumps: LuaEntityPrototype[], characterCategories: {[string]: true}}?
local harvesters

---@param kind string
---@param name string
---@return string
M.key = function(kind, name)
	return kind .. "/" .. name
end

local function getHarvesters()
	if harvesters then
		return harvesters
	end

	harvesters = { drills = {}, pumps = {}, characterCategories = {} }

	for _, entity in pairs(prototypes.entity) do
		if entity.type == "mining-drill" then
			table.insert(harvesters.drills, entity)
		elseif entity.type == "offshore-pump" then
			table.insert(harvesters.pumps, entity)
		elseif entity.type == "character" then
			for category in pairs(entity.resource_categories or {}) do
				harvesters.characterCategories[category] = true
			end
		end
	end

	return harvesters
end

---@return {[string]: string[]}
local function getItemRecipes()
	if itemRecipes then
		return itemRecipes
	end

	itemRecipes = {}

	for recipeName, recipe in pairs(prototypes.recipe) do
		for _, product in pairs(recipe.products) do
			if product.type == "item" then
				itemRecipes[product.name] = itemRecipes[product.name] or {}
				table.insert(itemRecipes[product.name], recipeName)
			end
		end
	end

	return itemRecipes
end

---@param parts (Ingredient|Product)[]
---@return string[]
local function getKeys(parts)
	local keys = {}
	for _, part in ipairs(parts) do
		table.insert(keys, M.key(part.type, part.name))
	end

	return keys
end

---The recipes that count as making something. Recipes that only undo another, like emptying a barrel, do not count,
---nor do recipes without ingredients, which pump or drill rather than make.
---@return MakingRecipe[]
local function getMakingRecipes()
	local recipes = {}

	for _, recipe in pairs(prototypes.recipe) do
		if recipe.allow_decomposition and #recipe.ingredients > 0 then
			table.insert(recipes, { ingredients = getKeys(recipe.ingredients), products = getKeys(recipe.products) })
		end
	end

	return recipes
end

---@param set {[string]: true}
---@param keys string[]
---@return boolean
local function hasAll(set, keys)
	for _, key in ipairs(keys) do
		if not set[key] then
			return false
		end
	end

	return true
end

---True if the recipes can make the target out of the other resources, so a recipe that needs the target itself,
---like recycling it or breeding fish, or needs something from another planet, does not count
---@param target string
---@param resources {[string]: InputSource}
---@param recipes MakingRecipe[]
---@return boolean
local function canMake(target, resources, recipes)
	---@type {[string]: true}
	local reachable = {}
	for key in pairs(resources) do
		if key ~= target then
			reachable[key] = true
		end
	end

	local grew = true
	while grew do
		grew = false

		for _, recipe in ipairs(recipes) do
			if hasAll(reachable, recipe.ingredients) then
				for _, key in ipairs(recipe.products) do
					if not reachable[key] then
						reachable[key] = true
						grew = true
					end
				end
			end
		end

		if reachable[target] then
			return true
		end
	end

	return false
end

---True if the map generation places the entity, by its name or by its autoplace control
---@param mapGen MapGenSettings
---@param entity LuaEntityPrototype
---@return boolean
local function isGenerated(mapGen, entity)
	local autoplace = entity.autoplace_specification
	if not autoplace then
		return false
	end

	local listed = mapGen.autoplace_settings.entity
	if listed and listed.settings[entity.name] then
		return true
	end

	local controls = mapGen.autoplace_controls
	return autoplace.control ~= nil and controls ~= nil and controls[autoplace.control] ~= nil
end

---@param entity LuaEntityPrototype
---@return InputHarvest
local function getEntityHarvest(entity)
	if entity.type ~= "resource" then
		return { method = "hand", entity = entity.name }
	end

	local mining = entity.mineable_properties
	local category = entity.resource_category

	if not mining.required_fluid and getHarvesters().characterCategories[category] then
		return { method = "hand", entity = entity.name }
	end

	return {
		method = "drill",
		entity = entity.name,
		category = category,
		cost = mining.required_fluid and {
			fluid = mining.required_fluid,
			amount = mining.fluid_amount / miningFluidBatch,
		} or nil,
	}
end

---Items before fluids, each in the order the game lists them
---@param a InputSource
---@param b InputSource
---@return boolean
local function isBefore(a, b)
	if a.kind ~= b.kind then
		return a.kind == "item"
	end

	local first = prototypes[a.kind][a.name]
	local second = prototypes[b.kind][b.name]
	local firstOrder = { first.group.order, first.subgroup.order, first.order, first.name }
	local secondOrder = { second.group.order, second.subgroup.order, second.order, second.name }

	for i, order in ipairs(firstOrder) do
		if order ~= secondOrder[i] then
			return order < secondOrder[i]
		end
	end

	return false
end

---Every input the planet has, whether or not anyone has unlocked it
---@param planet string
---@return InputSource[]
M.getAll = function(planet)
	if worldSources[planet] then
		return worldSources[planet]
	end

	-- What the planet generates, read from the planet since the settings of its surface can be changed
	local mapGen = prototypes.space_location[planet].map_gen_settings --[[@as MapGenSettings]]
	---Everything the planet gives, including what can also be made
	---@type {[string]: InputSource}
	local byKey = {}
	---Keys of what the resource deposits and tiles give
	---@type {[string]: true}
	local deposits = {}

	---@param kind InputKind
	---@param name string
	---@param harvest InputHarvest
	---@param isDeposit boolean
	local function add(kind, name, harvest, isDeposit)
		local key = M.key(kind, name)
		local prototype = prototypes[kind][name]
		if prototype.hidden or prototype.parameter then
			return
		end

		byKey[key] = byKey[key] or { kind = kind, name = name, harvests = {} }
		table.insert(byKey[key].harvests, harvest)
		if isDeposit then
			deposits[key] = true
		end
	end

	for _, entity in pairs(prototypes.entity) do
		local mining = entity.mineable_properties
		if (entity.type == "resource" or naturalTypes[entity.type]) and mining.minable and isGenerated(mapGen, entity) then
			local harvest = getEntityHarvest(entity)
			local isDeposit = entity.type == "resource"

			for _, product in pairs(mining.products or {}) do
				if product.type == "item" then
					add("item", product.name, harvest, isDeposit)
				elseif product.type == "fluid" then
					add("fluid", product.name, harvest, isDeposit)
				end
			end
		end
	end

	local tiles = mapGen.autoplace_settings.tile
	for _, tile in pairs(prototypes.tile) do
		if tile.fluid and tiles and tiles.settings[tile.name] then
			add("fluid", tile.fluid.name, { method = "pump" }, true)
		end
	end

	local recipes = getMakingRecipes()
	local planetOverrides = overrides[planet] or {}
	---@type InputSource[]
	local sources = {}
	for key, source in pairs(byKey) do
		local keep = planetOverrides[key]
		if keep == nil then
			keep = deposits[key] or not canMake(key, byKey, recipes)
		end

		if keep then
			table.insert(sources, source)
		end
	end

	-- Added after the rest, so they do not count towards what can be made. Both only exist with Space Age.
	for name, technology in pairs(enemyItems[planet] or {}) do
		if prototypes.item[name] and prototypes.technology[technology] then
			table.insert(sources, {
				kind = "item",
				name = name,
				harvests = { { method = "technology", technology = technology } },
			})
		end
	end
	table.sort(sources, isBefore)
	worldSources[planet] = sources

	return sources
end

---True if a recipe the force has enabled gives an item that places the entity
---@param force LuaForce
---@param entity LuaEntityPrototype
---@return boolean
local function canBuild(force, entity)
	for _, item in pairs(entity.items_to_place_this or {}) do
		for _, recipeName in ipairs(getItemRecipes()[item.name] or {}) do
			local recipe = force.recipes[recipeName]
			if recipe and recipe.enabled then
				return true
			end
		end
	end

	return false
end

---True if the drill has a fluidbox that fluid can go into
---@param drill LuaEntityPrototype
---@return boolean
local function takesFluid(drill)
	for _, fluidbox in pairs(drill.fluidbox_prototypes) do
		if fluidbox.production_type ~= "output" then
			return true
		end
	end

	return false
end

---@type {[string]: fun(force: LuaForce, harvest: InputHarvest): boolean}
local canHarvest = {
	hand = function()
		return true
	end,

	drill = function(force, harvest)
		-- The game does not hold drills placed by scripts to this research, so it is checked here
		if harvest.cost and not force.mining_with_fluid then
			return false
		end

		for _, drill in ipairs(getHarvesters().drills) do
			if drill.resource_categories[harvest.category]
				and (not harvest.cost or takesFluid(drill))
				and canBuild(force, drill)
			then
				return true
			end
		end

		return false
	end,

	pump = function(force)
		for _, pump in ipairs(getHarvesters().pumps) do
			if canBuild(force, pump) then
				return true
			end
		end

		return false
	end,

	technology = function(force, harvest)
		local technology = force.technologies[harvest.technology]
		return technology ~= nil and technology.researched
	end,
}

---What the force can harvest on the planet right now.
---An input only has a cost when every unlocked way of getting it takes a fluid.
---@param force LuaForce
---@param planet string
---@return UnlockedSources
M.getUnlocked = function(force, planet)
	---@type UnlockedSources
	local unlocked = { inputs = {}, entities = {} }

	for _, source in ipairs(M.getAll(planet)) do
		local key = M.key(source.kind, source.name)

		for _, harvest in ipairs(source.harvests) do
			if canHarvest[harvest.method](force, harvest) then
				if harvest.entity then
					unlocked.entities[harvest.entity] = true
				end

				-- Fluids have no cost yet, there is none in the base game that takes one to mine
				local cost = source.kind == "item" and harvest.cost or nil
				local input = unlocked.inputs[key]

				if not input then
					unlocked.inputs[key] = { cost = cost }
				elseif not cost then
					input.cost = nil
				end
			end
		end
	end

	return unlocked
end

return M
