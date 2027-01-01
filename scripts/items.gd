extends RefCounted
## Durable item IDs; add more affinities without rewriting inventory.
const DEFINITIONS = {
	"core_ember": {"name":"Fire core", "core":true, "affinity":"ember"},
	"core_earth": {"name":"Earth core", "core":true, "affinity":"earth"},
	"core_water": {"name":"Water core", "core":true, "affinity":"water"},
	"core_lightning": {"name":"Lightning core", "core":true, "affinity":"lightning"},
	"core_legacy": {"name":"Legacy core", "core":true, "affinity":""},
	"twig": {"name":"Weathered twig", "core":false},
	"herb": {"name":"Wildleaf herb", "core":false},
}
const CORE_IDS = ["core_earth","core_water","core_lightning","core_legacy","core_ember"]

static func item_name(id: String) -> String:
	return DEFINITIONS.get(id,{}).get("name",id)

static func is_core(id: String) -> bool:
	return DEFINITIONS.get(id,{}).get("core",false)
