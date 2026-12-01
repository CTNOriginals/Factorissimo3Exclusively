-- Which surfaces are planets with a floor of the scenario, and which planet a surface takes its resources from.

local const = require("shared.constants")
local config = require("shared.config")

local M = {}

---True if the space location is a planet to play on.
---Factorissimo's factory floors are planets too, but hidden ones.
---@param name string
---@return boolean
M.isPlanet = function(name)
	local location = prototypes.space_location[name]
	return location ~= nil and location.type == "planet" and not location.hidden and location.map_gen_settings ~= nil
end

---True if the surface is the one of a planet itself, not of a platform, a factory floor or another mod
---@param surface LuaSurface
---@return boolean
M.isPlanetSurface = function(surface)
	return surface.planet ~= nil and surface.planet.name == surface.name and M.isPlanet(surface.name)
end

---The planet whose resources the inputs on the surface give. Factory floors go by the planet they belong to,
---and surfaces that belong to none by the planet of the main floor.
---@param surface LuaSurface
---@return string
M.ofSurface = function(surface)
	local name = surface.planet and surface.planet.name or surface.name
	local suffix = const.factoryFloorSuffix
	if name:sub(-#suffix) == suffix then
		name = name:sub(1, -#suffix - 1)
	end

	return M.isPlanet(name) and name or config.floor.surface
end

---The surfaces with a floor of the scenario: the main one, and every planet that got its own
---@return LuaSurface[]
M.floorSurfaces = function()
	local surfaces = {}
	for _, surface in pairs(game.surfaces) do
		local isMain = surface.name == config.floor.surface
		if isMain or M.isPlanetSurface(surface) and surface.count_entities_filtered({ name = const.floorPole }) > 0 then
			table.insert(surfaces, surface)
		end
	end

	return surfaces
end

return M
