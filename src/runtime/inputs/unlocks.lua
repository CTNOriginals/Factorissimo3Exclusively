-- Keeps the unlocked inputs of every force per planet, which change with its research (see sources.lua for the rules).
--
-- Some technologies are researched by mining a resource, which is impossible inside a floor.
-- Those are researched as soon as the resource is unlocked on a planet that has a floor,
-- and their prerequisites are done.

local planets = require("shared.planets")
local sources = require("runtime.inputs.sources")

local M = {}

---@return {[integer]: {[string]: {[string]: UnlockedInput}}} Keyed by the force index, then the planet
local function getStorage()
	storage.unlockedInputs = storage.unlockedInputs or {}
	return storage.unlockedInputs
end

---@param technology LuaTechnology
---@return boolean
local function hasPrerequisites(technology)
	for _, prerequisite in pairs(technology.prerequisites) do
		if not prerequisite.researched then
			return false
		end
	end

	return true
end

---Researches the technologies that ask for mining one of the entities
---@param force LuaForce
---@param entities {[string]: true}
local function researchMined(force, entities)
	for _, technology in pairs(force.technologies) do
		local trigger = technology.prototype.research_trigger

		if trigger and trigger.type == "mine-entity" and technology.enabled and not technology.researched then
			for _, entity in ipairs(trigger.entities) do
				if entities[entity] and hasPrerequisites(technology) then
					technology.researched = true
					break
				end
			end
		end
	end
end

---@param force LuaForce
---@param research boolean? False to leave the technologies alone
local function update(force, research)
	---@type {[string]: {[string]: UnlockedInput}}
	local byPlanet = {}
	---Entities the force can mine on each planet, by name
	---@type {[string]: {[string]: true}}
	local mineable = {}

	for name in pairs(prototypes.space_location) do
		if planets.isPlanet(name) then
			local unlocked = sources.getUnlocked(force, name)
			byPlanet[name] = unlocked.inputs
			mineable[name] = unlocked.entities
		end
	end

	-- Stored first, since researching raises on_research_finished, which updates again
	getStorage()[force.index] = byPlanet

	if research == false then
		return
	end

	-- Only what is on a planet that has been reached
	---@type {[string]: true}
	local entities = {}
	for _, surface in ipairs(planets.floorSurfaces()) do
		for entity in pairs(mineable[surface.name] or {}) do
			entities[entity] = true
		end
	end

	researchMined(force, entities)
end

---Updates every force, also needed when a planet gets its floor
M.updateAll = function()
	for _, force in pairs(game.forces) do
		update(force)
	end
end

---Forgets the unlocked inputs of every force and works them out again
M.rebuild = function()
	storage.unlockedInputs = nil
	M.updateAll()
end

---Returns the input if the force has unlocked it on the planet
---@param force LuaForce
---@param planet string
---@param kind string
---@param name string
---@return UnlockedInput?
M.get = function(force, planet, kind, name)
	local byPlanet = getStorage()[force.index]
	if not byPlanet or not byPlanet[planet] then
		update(force)
	end

	return getStorage()[force.index][planet][sources.key(kind, name)]
end

---Every input the force has unlocked on the planet, in the order they are listed in
---@param force LuaForce
---@param planet string
---@return InputSource[]
M.list = function(force, planet)
	local list = {}

	for _, source in ipairs(sources.getAll(planet)) do
		if M.get(force, planet, source.kind, source.name) then
			table.insert(list, source)
		end
	end

	return list
end

M.on_init = M.updateAll
M.on_configuration_changed = M.updateAll
M.events = {
	[defines.events.on_research_finished] = function(event)
		update(event.research.force)
	end,
	-- Reversing research unlocks nothing, and researching here could undo the reversal
	[defines.events.on_research_reversed] = function(event)
		update(event.research.force, false)
	end,
	[defines.events.on_technology_effects_reset] = function(event)
		update(event.force)
	end,
	[defines.events.on_force_reset] = function(event)
		update(event.force)
	end,
	[defines.events.on_force_created] = function(event)
		update(event.force)
	end,
	[defines.events.on_forces_merged] = function(event)
		getStorage()[event.source_index] = nil
		update(event.destination)
	end,
}

return M
