-- Places an input combinator behind every gap in the factory walls.
--
-- A gap is a single tile in the outer wall line: a tile with void behind it,
-- whose two neighbours along the wall are a different tile (the wall) and not void.
-- Skipped are wall tiles and the wider entrance, since they have a neighbour of the same tile along the wall,
-- and the end of the wall pillars beside the entrance, since they have void along one side.

local const = require("shared.constants")
local config = require("shared.config")
local utils = require("shared.utils")

local M = {}

---@class (exact) WallSide
---@field out MapPosition Offset from the gap to the void tile behind it
---@field facing defines.direction Direction a combinator on the void tile faces, back at the gap
---@field along MapPosition[] Offsets from the gap to its neighbours along the wall

---@type WallSide[]
local wallSides = {
	{ out = { x = 0, y = -1 }, facing = defines.direction.south, along = { { x = -1, y = 0 }, { x = 1, y = 0 } } },
	{ out = { x = 0, y = 1 }, facing = defines.direction.north, along = { { x = -1, y = 0 }, { x = 1, y = 0 } } },
	{ out = { x = -1, y = 0 }, facing = defines.direction.east, along = { { x = 0, y = -1 }, { x = 0, y = 1 } } },
	{ out = { x = 1, y = 0 }, facing = defines.direction.west, along = { { x = 0, y = -1 }, { x = 0, y = 1 } } },
}

---@param surface LuaSurface
---@param position MapPosition
---@return string
local function getTileName(surface, position)
	return surface.get_tile(position.x, position.y).name
end

---True if both tiles along the wall are a different tile that is not void, so the gap is one tile wide
---@param surface LuaSurface
---@param position MapPosition
---@param tileName string
---@param side WallSide
---@return boolean
local function isWallGap(surface, position, tileName, side)
	for _, offset in ipairs(side.along) do
		local neighbour = getTileName(surface, utils.OffsetPosition(position, offset))
		if neighbour == tileName or neighbour == const.voidTile then
			return false
		end
	end

	return true
end

---The entity that inputs on the surface are
---@param surface LuaSurface
---@return string
local function getInputName(surface)
	return config.floor.lightningPlanets[surface.name] and const.lightningProofInput or const.inputEntity
end

---@param entity LuaEntity
local function lock(entity)
	entity.destructible = false
	entity.minable_flag = false
end

---Places a locked input combinator on the tile if it has none yet
---@param surface LuaSurface
---@param force LuaForce
---@param tilePosition TilePosition
---@param direction defines.direction
---@return boolean placed
local function tryPlace(surface, force, tilePosition, direction)
	local position = { x = tilePosition.x + 0.5, y = tilePosition.y + 0.5 }
	if surface.count_entities_filtered({ position = position, name = const.inputEntities }) > 0 then
		return false
	end

	local entity = surface.create_entity({
		name = getInputName(surface),
		position = position,
		direction = direction,
		force = force,
	})
	if not entity then
		return false
	end

	lock(entity)
	return true
end

---Replaces the inputs of the surface that are not the entity they should be, keeping their settings and wires
---@param surface LuaSurface
M.replaceInputs = function(surface)
	local name = getInputName(surface)

	for _, old in pairs(surface.find_entities_filtered({ name = const.inputEntities })) do
		local position = old.position
		local isInput = getTileName(surface, { x = math.floor(position.x), y = math.floor(position.y) }) == const.voidTile
		local new = isInput and old.name ~= name and surface.create_entity({
			name = name,
			position = position,
			direction = old.direction,
			force = old.force,
		})

		if new then
			new.copy_settings(old)
			for id, connector in pairs(old.get_wire_connectors(false)) do
				for _, connection in pairs(connector.connections) do
					new.get_wire_connector(id, true).connect_to(connection.target, false, connection.origin)
				end
			end
			lock(new)
			old.destroy()
		end
	end
end

---Places input combinators behind every gap within config.setupRadius of the center
---@param surface LuaSurface
---@param force LuaForce
---@param center MapPosition
---@return integer placed
M.placeCombinators = function(surface, force, center)
	local radius = config.setupRadius
	local area = {
		{ center.x - radius, center.y - radius },
		{ center.x + radius, center.y + radius },
	}
	local placed = 0

	local tiles = surface.find_tiles_filtered({ area = area, name = const.voidTile, invert = true })
	for _, tile in pairs(tiles) do
		local position = tile.position

		for _, side in ipairs(wallSides) do
			local behind = utils.OffsetPosition(position, side.out)

			if getTileName(surface, behind) == const.voidTile
				and isWallGap(surface, position, tile.name, side)
				and tryPlace(surface, force, behind, side.facing)
			then
				placed = placed + 1
			end
		end
	end

	return placed
end

return M
