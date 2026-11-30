-- Lightning leaves the floor pole and the inputs alone. Neither can be damaged, so it would only keep warning
-- about them. This is done last, so every planet with lightning is there, and only these prototypes of the
-- scenario are exempted.

local exempt = {
	"factorissimo3-exclusively-floor-pole",
	"factorissimo3-exclusively-lightning-proof-input",
}

for _, planet in pairs(data.raw["planet"] or {}) do
	local lightning = planet.lightning_properties
	if lightning then
		lightning.exemption_rules = lightning.exemption_rules or {}
		for _, name in ipairs(exempt) do
			table.insert(lightning.exemption_rules, { type = "id", string = name })
		end
	end
end
