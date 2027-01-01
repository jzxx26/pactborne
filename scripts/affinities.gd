extends RefCounted

## IDs are durable save keys. Add future affinities without changing the game model.
const DEFINITIONS = {
	"ember": {"name":"Fire", "kind":"primary", "core_cost":2, "minimum_bond":10, "max_mastery":100, "description":"Heat and flame; initially a short-ranged ember breath.", "color":"#ed9762", "prerequisites":[]},
	"water": {"name":"Water", "kind":"primary", "max_mastery":100, "cap":40, "color":"#7cc7e8", "description":"Flow and closeness: slows foes, breaks water shells, and lets the companion be heard.", "prerequisites":[]},
	"earth": {"name":"Earth", "kind":"primary", "max_mastery":100, "cap":40, "color":"#d0a46a", "description":"Weight and patience: holds what cannot be held, and lets the companion make itself small.", "prerequisites":[]},
	"lightning": {"name":"Lightning", "kind":"primary", "max_mastery":100, "cap":40, "color":"#b9a8ff", "description":"Speed and interruption: cuts a blow short before it lands, and wakes old copper.", "prerequisites":[]},
	"ice": {"name":"Ice", "kind":"secondary", "description":"Future combination affinity.", "prerequisites":["water","air"]},
	"air": {"name":"Air", "kind":"primary", "description":"Reserved for a later awakening.", "prerequisites":[]}
}

static func get_definition(id: String) -> Dictionary:
	return DEFINITIONS.get(id, {}).duplicate(true)
