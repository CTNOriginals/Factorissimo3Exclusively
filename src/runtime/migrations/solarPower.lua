-- Schema version 4: floors have the solar power of their planet, in place of none until the greenhouse upgrade.

local planets = require("shared.planets")

return function()
	for _, surface in ipairs(planets.floorSurfaces()) do
		local properties = surface.planet and surface.planet.prototype.surface_properties
		surface.set_property(
			"solar-power",
			properties and properties["solar-power"] or prototypes.surface_property["solar-power"].default_value
		)
	end
end
