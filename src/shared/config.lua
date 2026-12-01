---Settings to tweak the scenario with.
---Read every time a game is loaded. What is already built, like the floor, stays as it was built.

local M = {}

-- Inputs

---Ticks between feeds of the active inputs
M.feedInterval = 1

---Ticks between target checks of the inputs that have a signal but nothing to feed
M.retryInterval = 300

---Fluid per second that a single input feeds, so throughput takes more inputs like it does for items.
---Water, lava, heavy oil and ammoniacal solution match an offshore pump, crude oil a decent oil field of around 8 pumpjacks.
---@type {[string]: number}
M.fluidRates = {
	["water"] = 1200,
	["lava"] = 1200,
	["heavy-oil"] = 1200,
	["ammoniacal-solution"] = 1200,
	["crude-oil"] = 150,
}

---Fluid per second for input fluids that are missing from fluidRates
M.defaultFluidRate = 100

---Tiles around the player that the editor commands search, like /setup-inputs for wall gaps
M.setupRadius = 64

-- Floor

---The main factory floor, which /setup-floor builds on the surface instead of inside a factory,
---so the factories built on it count as built in the open world.
---Every other planet gets a floor like it when its surface is created.
M.floor = {
	---Surface of the main floor, on the planet the scenario starts on
	surface = "nauvis",
	---Force whose research decides the lights and greenhouse upgrades of the floors, and who owns their combinators
	force = "player",
	---Planets with lightning. Their day and night keep running, whatever the lights upgrade, since lightning
	---only strikes at night and is what powers them, and their inputs are ones that lightning leaves alone
	lightningPlanets = { fulgora = true },
	---Factorissimo layout whose shape the floor copies
	layout = "factory-3",
	floorTile = "factory-floor",
	---Only exists with Factorissimo's space architecture startup setting on, otherwise fallbackWallTile is used
	wallTile = "space-factory-wall-2",
	fallbackWallTile = "factory-wall-3",
}

-- Spawn

---Where players spawn and respawn on the floor.
---The spawn set in the map editor is used instead, as long as it is on the floor.
M.spawn = {
	position = { x = 0, y = 0 },
}

return M
