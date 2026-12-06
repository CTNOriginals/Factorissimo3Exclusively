-- Brings a saved game up to date with the mod.
--
-- storage.schemaVersion is the number of steps a game has been through. The ones it is missing run in order,
-- when the game is started and when it is loaded after the mod was updated. A new game can be missing some too,
-- since it starts with the storage the scenario map was saved with in the map editor.
-- /f3e-resync runs every step again by hand, so every step has to be safe to run twice.
--
-- This runs from the scenario script instead of the mod's migrations folder, since those run in the mod's own
-- Lua state, which cannot reach the storage of the scenario.

local const = require("shared.constants")

---Only ever add to the end, since the position of a step is its schema version
---@type fun()[]
local steps = {
	require("runtime.migrations.dynamicInputs"),
	require("runtime.migrations.prefixedStrings"),
	require("runtime.migrations.planetFloors"),
	require("runtime.migrations.solarPower"),
}

---Runs every step after the first `from` ones
---@param from integer
local function migrate(from)
	for version = from + 1, #steps do
		log("Migrating the game to schema version " .. version)
		steps[version]()
		storage.schemaVersion = version
	end
end

local function migrateMissing()
	migrate(storage.schemaVersion or 0)
end

---Runs every step again, for admins and the server console
---@param command CustomCommandData
local function onResyncCommand(command)
	local player = command.player_index and game.get_player(command.player_index) or nil
	if player and not player.admin then
		player.print({ "f3e-message.command-admin-only", command.name })
		return
	end

	migrate(0)

	if player then
		player.print({ "f3e-message.resynced" })
	else
		rcon.print({ "f3e-message.resynced" })
	end
end

commands.add_command(const.commands.resync, { "f3e-command-help.f3e-resync" }, onResyncCommand)

return {
	on_init = migrateMissing,
	on_configuration_changed = migrateMissing,
}
