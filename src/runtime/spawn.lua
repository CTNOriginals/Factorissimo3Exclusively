-- Sets the spawn of every force on each factory floor.
-- The spawn set in the map editor is kept as long as it is on the floor, otherwise config.spawn.position is used.
-- New players also start with cheat mode off, and respawning on a floor clears it of enemies.

local const = require("shared.constants")
local config = require("shared.config")
local planets = require("shared.planets")

local M = {}

---Returns the force's spawn on the surface if it is on the floor, or the spawn from the config
---@param force LuaForce
---@param surface LuaSurface
---@return MapPosition
local function getSpawnPosition(force, surface)
	local position = force.get_spawn_position(surface)

	if surface.get_tile(position.x, position.y).name == const.voidTile then
		return config.spawn.position
	end

	return position
end

---@param force LuaForce
local function setForceSpawn(force)
	for _, surface in ipairs(planets.floorSurfaces()) do
		force.set_spawn_position(getSpawnPosition(force, surface), surface)
	end
end

M.setAll = function()
	for _, force in pairs(game.forces) do
		setForceSpawn(force)
	end
end

---@param event EventData.on_player_created
local function onPlayerCreated(event)
	local player = game.get_player(event.player_index)
	if player then
		player.cheat_mode = false
	end
end

---Forces created later (e.g. by other mods) also spawn on the floor
---@param event EventData.on_force_created
local function onForceCreated(event)
	setForceSpawn(event.force)
end

---Runs after floor.lua, which gives a new planet its floor
---@param event EventData.on_surface_created
local function onSurfaceCreated(event)
	local surface = game.get_surface(event.surface_index)
	if surface and planets.isPlanetSurface(surface) then
		M.setAll()
	end
end

---@param surface LuaSurface
---@return boolean
local function isFloor(surface)
	for _, floor in ipairs(planets.floorSurfaces()) do
		if floor == surface then
			return true
		end
	end

	return false
end

---A floor has no enemies of its own, so any there hatched from an egg or a captive spawner left to rot.
---A floor is too small to get away from them, so they would keep killing the player at the spawn until they expire.
---They still hatch and can kill, but are removed when the player respawns.
---@param event EventData.on_player_respawned
local function onPlayerRespawned(event)
	local player = game.get_player(event.player_index)
	if not player or not isFloor(player.physical_surface) then
		return
	end

	for _, enemy in pairs(player.physical_surface.find_entities_filtered({ force = "enemy" })) do
		if enemy.valid then
			enemy.destroy()
		end
	end
end

M.on_init = M.setAll
M.on_configuration_changed = M.setAll
M.events = {
	[defines.events.on_player_respawned] = onPlayerRespawned,
	[defines.events.on_player_created] = onPlayerCreated,
	[defines.events.on_force_created] = onForceCreated,
	[defines.events.on_surface_created] = onSurfaceCreated,
}

return M
