extends RefCounted
## Saveable campaign domain. No scene / UI dependencies.
const Affinities = preload("res://scripts/affinities.gd")
const SAVE_PATH = "user://pactborne_save_v1.json"
var stage: int = 0
var player_name: String = ""
var beast_name: String = ""
var hp: int = 100
var injury: int = 0
var cores: int = 0
var coins: int = 20
var affinity_mastery: Dictionary = {}
var mastery: int:
	get: return int(affinity_mastery.get("ember", 0))
	set(value): affinity_mastery["ember"] = clampi(value, 0, int(Affinities.DEFINITIONS["ember"]["max_mastery"]))
var bond: int = 0
var training: int = 0
var victories: int = 0
var fire: bool:
	get: return mastery > 0
	set(value): mastery = maxi(1, mastery) if value else 0
var counter: bool = false
var studied: bool = false
var blade: int = 1
var looted: Dictionary = {}
var inventory: Dictionary = {}
var location: Dictionary = {}

static func valid_name(value: String) -> bool:
	var cleaned=value.strip_edges()
	if cleaned.is_empty() or cleaned.length()>20: return false
	for i in range(cleaned.length()):
		if cleaned.unicode_at(i)<32 or cleaned.unicode_at(i)==127: return false
	return true

func set_name(which: String, value: String) -> bool:
	if not valid_name(value): return false
	if which=="player": player_name=value.strip_edges()
	elif which=="beast": beast_name=value.strip_edges()
	else: return false
	return true

func display_player() -> String:
	return player_name if not player_name.is_empty() else "Summoner"

func display_beast() -> String:
	return beast_name if not beast_name.is_empty() else "Nox"

func ember_complete() -> bool:
	return mastery>=int(Affinities.DEFINITIONS["ember"]["max_mastery"])

func max_hp() -> int:
	return max(50, 100 - injury * 10)

func save() -> void:
	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(snapshot()))

func snapshot() -> Dictionary:
	return {"version": 1, "stage": stage, "player_name":player_name, "beast_name":beast_name, "hp": hp, "injury": injury, "cores": cores, "coins": coins, "affinity_mastery": affinity_mastery, "bond": bond, "training": training, "victories": victories,  "counter": counter, "studied": studied, "blade": blade, "looted": looted, "inventory": inventory, "location": location}

func load_save() -> bool:
	if not FileAccess.file_exists(SAVE_PATH):
		return false
	return restore_snapshot(JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH)))

func restore_snapshot(data) -> bool:
	if not data is Dictionary or data.get("version", 0) != 1:
		return false
	for key in snapshot():
		if key != "version" and data.has(key):
			if key in ["player_name","beast_name"]:
				var val=str(data[key])
				set(key,val.strip_edges() if valid_name(val) else "")
			else:
				set(key, data[key] if typeof(get(key)) in [TYPE_BOOL, TYPE_DICTIONARY] else int(data[key]))
	hp = clampi(hp, 1, max_hp())
	return true

func reward(kind: String, won: bool, remaining_hp: int, casts: int) -> String:
	var starting_mastery=mastery
	if kind == "Training":
		if won:
			training += 1
			bond += 5
			coins += 8
			mastery += casts * 2
		return "Training complete. Bond +5, coins +8, Fire mastery +%d." % (mastery-starting_mastery) if won else "Training ended. No injuries or lost resources."
	hp = clampi(remaining_hp, 1, max_hp())
	if not won:
		injury = mini(injury + 1, 5)
		hp = mini(hp, max_hp())
		return "Retreated with injuries. Visit the infirmary."
	victories += 1
	var gain = 3 if kind == "Ember Sentinel" else 1
	cores += gain
	coins += 18 if kind == "Ember Sentinel" else 12
	bond += 8
	mastery += casts * 3
	if kind == "Ember Sentinel":
		stage = 4
	elif stage < 3:
		stage = 3
	return "+%d cores · +%d coins · +8 bond · +%d fire mastery" % [gain, 18 if kind == "Ember Sentinel" else 12, mastery-starting_mastery]

func heal() -> void:
	injury = 0
	hp = 100

func can_awaken() -> bool:
	return stage >= 3 and cores >= int(Affinities.DEFINITIONS["ember"]["core_cost"]) and bond >= int(Affinities.DEFINITIONS["ember"]["minimum_bond"]) and studied and not fire

func awaken() -> bool:
	if not can_awaken():
		return false
	cores -= int(Affinities.DEFINITIONS["ember"]["core_cost"])
	fire = true
	mastery = 1
	return true

func upgrade() -> bool:
	if blade >= 3 or coins < 25:
		return false
	coins -= 25
	blade += 1
	return true

func collect(id: String, kind: String) -> String:
	if looted.has(id):
		return ""
	looted[id] = true
	match kind:
		"core":
			cores += 1
			return "Found a beast core!"
		"coins":
			coins += 15
			return "Found 15 coins."
		"twig":
			inventory["twig"] = int(inventory.get("twig",0)) + 1
			return "Collected a weathered twig."
		"herb":
			inventory["herb"] = int(inventory.get("herb",0)) + 1
			return "Collected a Wildleaf herb."
	return ""
