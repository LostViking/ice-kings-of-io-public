extends RefCounted

# Provisional Ice Core prices; definitions are independent of the screen layout.
const TIERS = [
	{
		"id": "storm_lance", "title": "Storm Lance", "cost": 100,
		"requires": "", "available": true,
		"description": "Replace Mining Spears with a stronger, violet lance. Starting ice breaks in two hits.",
		"prerequisite": "None",
	},
	{
		"id": "electrified_ropes", "title": "Electrified Ropes", "cost": 1000,
		"requires": "storm_lance", "available": true,
		"description": "Lance impacts leave a temporary electrical tether. Other ice crossing the line takes damage.",
		"prerequisite": "Storm Lance",
	},
	{
		"id": "storm_web", "title": "Storm Lance Web", "cost": 10000,
		"requires": "electrified_ropes", "available": false,
		"description": "Future ultimate: explicitly activate a persistent web between ships. Coming later; cannot be purchased.",
		"prerequisite": "Electrified Ropes + multiple ships (coming later)",
	},
]

static func find_upgrade(id: String) -> Dictionary:
	for definition in TIERS:
		if definition.id == id:
			return definition
	return {}

static func price_text(value: int) -> String:
	if value >= 1000:
		return "%d,%03d" % [value / 1000, value % 1000]
	return str(value)
