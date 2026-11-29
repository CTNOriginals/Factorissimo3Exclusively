-- Detects which resources can be fed in, and which of them a force can harvest.
--
-- Inputs are what only the world gives: what mining a resource, tree, rock or fish gives, and the fluid of tiles,
-- minus anything a recipe produces. A force unlocks them with what harvests them:
--   - trees, rocks, fish and resources a character can mine are open from the start
--   - other resources need a mining drill of their category that the force can build.
--     Resources mined with a fluid also need that drill to take a fluid, and the mining with fluid research
--   - the fluid of a tile needs an offshore pump that the force can build
--
-- This only reads prototypes and forces. unlocks.lua stores the result and keeps it up to date.

---@class (exact) InputHarvest
---@field method "hand" | "drill" | "pump"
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

local M = {}

---Entity types the world is made of, besides resources
local naturalTypes = {
	["tree"] = true,
	["simple-entity"] = true,
	["fish"] = true,
}

---The required fluid of a resource is per this many mining operations
local miningFluidBatch = 10

-- Everything below is only derived from prototypes, so it is the same for everyone and safe to keep out of storage

---@type InputSource[]?
local worldSources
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

---What a recipe produces, by key. Recipes that only undo another, like emptying a barrel, do not count.
---@return {[string]: true}
local function getCraftable()
	local craftable = {}

	for _, recipe in pairs(prototypes.recipe) do
		if recipe.allow_decomposition then
			for _, product in pairs(recipe.products) do
				craftable[M.key(product.type, product.name)] = true
			end
		end
	end

	return craftable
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

---The one place for per item override rules: every detected input passes through here, and is left out on nil.
---Nothing is overridden yet.
---@param source InputSource
---@return InputSource?
local function applyRules(source)
	return source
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

---Every input there is, whether or not anyone has unlocked it
---@return InputSource[]
M.getAll = function()
	if worldSources then
		return worldSources
	end

	local craftable = getCraftable()
	---@type {[string]: InputSource}
	local byKey = {}

	---@param kind InputKind
	---@param name string
	---@param harvest InputHarvest
	local function add(kind, name, harvest)
		local key = M.key(kind, name)
		local prototype = prototypes[kind][name]
		if craftable[key] or prototype.hidden or prototype.parameter then
			return
		end

		byKey[key] = byKey[key] or { kind = kind, name = name, harvests = {} }
		table.insert(byKey[key].harvests, harvest)
	end

	for _, entity in pairs(prototypes.entity) do
		local mining = entity.mineable_properties
		if (entity.type == "resource" or naturalTypes[entity.type]) and mining.minable then
			local harvest = getEntityHarvest(entity)

			for _, product in pairs(mining.products or {}) do
				if product.type == "item" then
					add("item", product.name, harvest)
				elseif product.type == "fluid" then
					add("fluid", product.name, harvest)
				end
			end
		end
	end

	for _, tile in pairs(prototypes.tile) do
		if tile.fluid then
			add("fluid", tile.fluid.name, { method = "pump" })
		end
	end

	worldSources = {}
	for _, source in pairs(byKey) do
		local kept = applyRules(source)
		if kept then
			table.insert(worldSources, kept)
		end
	end
	table.sort(worldSources, isBefore)

	return worldSources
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
}

---What the force can harvest right now.
---An input only has a cost when every unlocked way of getting it takes a fluid.
---@param force LuaForce
---@return UnlockedSources
M.getUnlocked = function(force)
	---@type UnlockedSources
	local unlocked = { inputs = {}, entities = {} }

	for _, source in ipairs(M.getAll()) do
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
