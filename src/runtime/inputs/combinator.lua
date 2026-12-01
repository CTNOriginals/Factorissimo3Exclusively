-- Reads and cleans up a single input combinator.

local const = require("shared.constants")
local utils = require("shared.utils")
local planets = require("shared.planets")
local unlocks = require("runtime.inputs.unlocks")

local M = {}

---A signal without a type is an item, like in the game
---@param signal SignalFilter.struct
---@return string
local function getSignalType(signal)
	return signal.type or "item"
end

---True if the signal is a resource that the force of the combinator has unlocked on its planet
---@param signal SignalFilter.struct
---@param entity LuaEntity The combinator
---@return boolean
local function isAllowed(signal, entity)
	local force = entity.force --[[@as LuaForce]]
	return unlocks.get(force, planets.ofSurface(entity.surface), getSignalType(signal), signal.name) ~= nil
end

---The signal in the slot. The game may also give a signal as just its name, which is turned into a table.
---@param section LuaLogisticSection
---@param index integer
---@return SignalFilter.struct?
local function getSignal(section, index)
	local value = section.get_slot(index).value
	if type(value) == "string" then
		return { name = value }
	end

	return value
end

---@param section LuaLogisticSection
---@return boolean
local function isGrouped(section)
	return section.group ~= nil and section.group ~= ""
end

---True if the entity is an input combinator: a constant combinator, or its copy, standing on a void tile
---@param entity LuaEntity?
---@return boolean
M.isInput = function(entity)
	if not entity or not entity.valid
		or entity.name ~= const.inputEntity and entity.name ~= const.lightningProofInput
	then
		return false
	end

	local position = entity.position
	return entity.surface.get_tile(math.floor(position.x), math.floor(position.y)).name == const.voidTile
end

---Returns the entity in front of the combinator that can take the kind of signal
---@param entity LuaEntity
---@param kind InputKind
---@return LuaEntity?
M.findTarget = function(entity, kind)
	local offset = const.directionOffsets[entity.direction]
	local types = const.targetTypes[kind]
	if not offset or not types then
		return nil
	end

	return entity.surface.find_entities_filtered({
		position = utils.OffsetPosition(entity.position, offset),
		type = types,
		limit = 1,
	})[1]
end

---Clears every slot that holds anything other than an allowed item or fluid.
---Sections of a logistic group are skipped, since clearing them would change every combinator in the group.
---@param behavior LuaConstantCombinatorControlBehavior
M.removeInvalidSignals = function(behavior)
	for _, section in pairs(behavior.sections) do
		if not isGrouped(section) then
			for index = 1, section.filters_count do
				local signal = getSignal(section, index)
				if signal and signal.name and not isAllowed(signal, behavior.entity) then
					section.clear_slot(index)
				end
			end
		end
	end
end

---False if the combinator is disabled by a script, switched off, or its first section is off
---@param entity LuaEntity
---@param behavior LuaConstantCombinatorControlBehavior?
---@return boolean
M.isEnabled = function(entity, behavior)
	if not behavior or entity.disabled_by_script or not behavior.enabled then
		return false
	end

	local section = behavior.get_section(1)
	return section ~= nil and section.active
end

---Returns the kind and name of the first allowed signal in the first section
---@param behavior LuaConstantCombinatorControlBehavior
---@return InputKind?, string?
M.getSelectedSignal = function(behavior)
	local section = behavior.get_section(1)
	if not section then
		return nil
	end

	local entity = behavior.entity
	for index = 1, section.filters_count do
		local signal = getSignal(section, index)
		if signal and signal.name and isAllowed(signal, entity) then
			return getSignalType(signal) --[[@as InputKind]], signal.name
		end
	end

	return nil
end

---Clears every allowed signal of the section, so none is left to take over as the resource
---@param section LuaLogisticSection
---@param entity LuaEntity The combinator of the section
M.clearAllowedSignals = function(section, entity)
	for index = 1, section.filters_count do
		local signal = getSignal(section, index)
		if signal and signal.name and isAllowed(signal, entity) then
			section.clear_slot(index)
		end
	end
end

return M
