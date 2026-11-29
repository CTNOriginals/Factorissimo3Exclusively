-- Keeps the unlocked inputs of every force, which change with its research (see sources.lua for the rules).
--
-- Some technologies are researched by mining a resource, which is impossible inside the factory.
-- Those are researched as soon as the resource is unlocked and their prerequisites are done.

local sources = require("runtime.inputs.sources")

local M = {}

---@return {[integer]: {[string]: UnlockedInput}} Keyed by the force index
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
	local unlocked = sources.getUnlocked(force)

	-- Stored first, since researching raises on_research_finished, which updates again
	getStorage()[force.index] = unlocked.inputs

	if research ~= false then
		researchMined(force, unlocked.entities)
	end
end

local function updateAll()
	for _, force in pairs(game.forces) do
		update(force)
	end
end

---Forgets the unlocked inputs of every force and works them out again
M.rebuild = function()
	storage.unlockedInputs = nil
	updateAll()
end

---Returns the input if the force has unlocked it
---@param force LuaForce
---@param kind string
---@param name string
---@return UnlockedInput?
M.get = function(force, kind, name)
	if not getStorage()[force.index] then
		update(force)
	end

	return getStorage()[force.index][sources.key(kind, name)]
end

---Every input the force has unlocked, in the order they are listed in
---@param force LuaForce
---@return InputSource[]
M.list = function(force)
	local list = {}

	for _, source in ipairs(sources.getAll()) do
		if M.get(force, source.kind, source.name) then
			table.insert(list, source)
		end
	end

	return list
end

M.on_init = updateAll
M.on_configuration_changed = updateAll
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
