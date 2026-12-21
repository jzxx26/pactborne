extends RefCounted

## IDs are durable save keys. Add future affinities without changing the game model.
const DEFINITIONS = {
	"ember": {"name":"Fire", "kind":"primary", "core_cost":2, "minimum_bond":10, "max_mastery":100, "description":"Heat and flame; initially a short-ranged ember breath.", "color":"#ed9762", "prerequisites":[]},
	"water": {"name":"Water", "kind":"primary", "description":"Reserved for a later awakening.", "prerequisites":[]},
	"ice": {"name":"Ice", "kind":"secondary", "description":"Future combination affinity.", "prerequisites":["water","air"]},
	"air": {"name":"Air", "kind":"primary", "description":"Reserved for a later awakening.", "prerequisites":[]}
}

static func get_definition(id: String) -> Dictionary:
	return DEFINITIONS.get(id, {}).duplicate(true)
