extends RefCounted
## Saveable campaign domain. No scene / UI dependencies.
const Affinities = preload("res://scripts/affinities.gd")
const Items = preload("res://scripts/items.gd")
const Quests = preload("res://scripts/quests.gd")
const SAVE_PATH = "user://pactborne_save_v1.json"
# The journey replaced by "Begin new journey" or by a loaded save code.
const PREVIOUS_PATH = "user://pactborne_save_previous.json"
const CODE_PREFIX = "PACT1-"
var stage: int = 0
var player_name: String = ""
var beast_name: String = ""
var hp: int = 100
var injury: int = 0
var cores: int:
	get:
		var total = 0
		for id in Items.CORE_IDS: total += count_item(id)
		return total
var coins: int = 20
var affinity_mastery: Dictionary = {}
var mastery: int:
	get: return int(affinity_mastery.get("ember", 0))
	set(value): affinity_mastery["ember"] = clampi(value, 0, int(Affinities.DEFINITIONS["ember"]["max_mastery"]))
# Water is trained by use up to this first cap; raising it comes later.
const WATER_CAP = 40
var water_mastery: int:
	get: return clampi(int(affinity_mastery.get("water",0)),0,100)
	set(value): affinity_mastery["water"] = clampi(value,0,100)
var water: bool:
	get: return water_mastery>0
const EARTH_CAP = 40
var earth_mastery: int:
	get: return clampi(int(affinity_mastery.get("earth",0)),0,100)
	set(value): affinity_mastery["earth"] = clampi(value,0,100)
## Named like `fire` and `water`; the story step is `roots`.
var earth: bool:
	get: return earth_mastery>0
const LIGHTNING_CAP = 40
var lightning_mastery: int:
	get: return clampi(int(affinity_mastery.get("lightning",0)),0,100)
	set(value): affinity_mastery["lightning"] = clampi(value,0,100)
var lightning: bool:
	get: return lightning_mastery>0
var bond: int = 0
var training: int = 0
var victories: int = 0
var fire: bool:
	get: return mastery > 0
	set(value): mastery = maxi(1, mastery) if value else 0
var counter: bool = false
var studied: bool = false
var blade: int = 1
var armour: int = 1
var fire_cap: int = 20
var looted: Dictionary = {}
var inventory: Dictionary = {}
var location: Dictionary = {}
# Where the prologue stands. Journeys saved before it existed are past it.
var prologue: String = Quests.COMPLETE
var marks: Dictionary = {}
# Seconds played, or -1 for journeys begun before this was counted.
var played: float = -1.0

func play_time() -> String:
	if played<0: return ""
	var minutes=int(played/60.0)
	return "%d min" % minutes if minutes<60 else "%d h %02d min" % [minutes/60,minutes%60]

func in_prologue() -> bool:
	return prologue!=Quests.COMPLETE

## No companion, command, bond or affinity exists before the pact.
func has_companion() -> bool:
	return Quests.order(prologue)>=Quests.order("assess")

## "What the Sentinel Kept". Waits on its first step until the boss falls.
var ruin: String = Quests.RUIN[0].id

func in_ruin() -> bool:
	return stage>=4 and fire and not in_prologue() and ruin!=Quests.COMPLETE

## The step the player is on now, whichever story it belongs to.
func story_step() -> String:
	return prologue if in_prologue() else ruin if in_ruin() else tide if in_tide() else roots if in_roots() else bell if in_bell() else Quests.COMPLETE

func complete_ruin(step: String) -> bool:
	if not in_ruin() or step!=ruin: return false
	if step=="gate" and marks.get("v_gate",false)!=true or step=="vault" and marks.get("v_map",false)!=true: return false
	ruin=Quests.after_ruin(step)
	return true

## Chapter Two, "What the River Remembers". Follows the vault.
var tide: String = Quests.TIDE[0].id

func in_tide() -> bool:
	return stage>=4 and fire and not in_prologue() and ruin==Quests.COMPLETE and tide!=Quests.COMPLETE

func complete_tide(step: String) -> bool:
	if not in_tide() or step!=tide: return false
	if step=="sluice" and marks.get("t_gate",false)!=true or step=="drown" and marks.get("t_stranger",false)!=true: return false
	tide=Quests.after_in(Quests.TIDE,step)
	return true

## Set a flooded-hall flag once, and only after everything it depends on.
func tide_mark(key: String) -> bool:
	if ruin!=Quests.COMPLETE or tide=="call" or not Quests.TIDE_NEEDS.has(key) or marks.get(key,false)==true: return false
	for need in Quests.TIDE_NEEDS[key]:
		if marks.get(need,false)!=true: return false
	marks[key]=true
	if key=="t_chest":
		add_item("core_water",2)
		coins+=40
	return true

## Chapter Three, "What the Roots Answer". Follows the river.
var roots: String = Quests.ROOTS[0].id

func in_roots() -> bool:
	return stage>=4 and water and not in_prologue() and ruin==Quests.COMPLETE and tide==Quests.COMPLETE and roots!=Quests.COMPLETE

func complete_roots(step: String) -> bool:
	if not in_roots() or step!=roots: return false
	if step=="hill" and marks.get("e_roots",false)!=true or step=="cave" and marks.get("e_rest",false)!=true: return false
	roots=Quests.after_in(Quests.ROOTS,step)
	return true

## Set a cave flag once, and only after everything it depends on.
func roots_mark(key: String) -> bool:
	if tide!=Quests.COMPLETE or not water or roots=="scratch" or not Quests.ROOTS_NEEDS.has(key) or marks.get(key,false)==true: return false
	for need in Quests.ROOTS_NEEDS[key]:
		if marks.get(need,false)!=true: return false
	marks[key]=true
	match key:
		"e_chest":
			add_item("core_earth",3)
			add_item("core_ember",2)
			coins+=40
		"e_fetch":
			add_item("herb",2)
			coins+=25
	return true

## Earth is taken from the strong core won together. The wounds close as well.
func awaken_earth() -> bool:
	if earth or not water or not roots_mark("e_awake"): return false
	earth_mastery=1
	injury=0
	hp=max_hp()
	return true

## Between the third awakening and the Warden's fall, no voice answers.
func silent() -> bool:
	return marks.get("e_awake",false)==true and marks.get("e_bit",false)!=true

## Chapter Four, "What the Bell Counts". Follows the cave.
var bell: String = Quests.BELL[0].id

func in_bell() -> bool:
	return stage>=4 and earth and not in_prologue() and ruin==Quests.COMPLETE and tide==Quests.COMPLETE and roots==Quests.COMPLETE and bell!=Quests.COMPLETE

func complete_bell(step: String) -> bool:
	if not in_bell() or step!=bell: return false
	if step=="trial" and marks.get("b_pass",false)!=true: return false
	bell=Quests.after_in(Quests.BELL,step)
	return true

## Set a trial-hall flag once, and only after everything it depends on.
func bell_mark(key: String) -> bool:
	if roots!=Quests.COMPLETE or not earth or bell in ["term","line","yard"] or not Quests.BELL_NEEDS.has(key) or marks.get(key,false)==true: return false
	for need in Quests.BELL_NEEDS[key]:
		if marks.get(need,false)!=true: return false
	marks[key]=true
	match key:
		"b_chest":
			add_item("core_lightning",2)
			add_item("core_ember",1)
			coins+=50
		"b_pell":
			add_item("herb",2)
			coins+=10
	return true

## Lightning is taken from the strong core won together, as Earth was.
func awaken_lightning() -> bool:
	if lightning or not earth or not bell_mark("b_awake"): return false
	lightning_mastery=1
	injury=0
	hp=max_hp()
	return true

## Which elements can be brought to a fight, in the order they were learned.
func elements() -> Array:
	var list=[]
	if fire: list.append("ember")
	if water: list.append("water")
	if earth: list.append("earth")
	if lightning: list.append("lightning")
	return list

## The water offers itself: no core is spent, and it closes every wound.
func awaken_water() -> bool:
	if water or not fire or not tide_mark("t_awake"): return false
	water_mastery=1
	injury=0
	hp=max_hp()
	return true

## Set a vault flag once, and only after everything it depends on.
func vault_mark(key: String) -> bool:
	if stage<4 or not fire or ruin=="tell" or not Quests.VAULT_NEEDS.has(key) or marks.get(key,false)==true: return false
	for need in Quests.VAULT_NEEDS[key]:
		if marks.get(need,false)!=true: return false
	marks[key]=true
	if key=="v_chest":
		add_item("core_ember",2)
		coins+=40
	return true

func start_prologue() -> void:
	prologue=Quests.PROLOGUE[0].id
	marks={}

func can_complete(step: String) -> bool:
	if not in_prologue() or step!=prologue: return false
	match step:
		"spar": return training>=1
		"patrol": return marks.get("guarded",false)==true
		"moss": return Quests.moss_count(marks)>=Quests.MOSS.size()
		"stones": return Quests.stones_lit(marks)>=Quests.STONES.size()
		"bloom": return marks.get("bloom",false)==true
		"hatch": return valid_name(beast_name)
	return true

## Steps finish once, in order, and only when their work is really done.
func complete(step: String) -> bool:
	if not can_complete(step): return false
	prologue=Quests.after(step)
	match step:
		"night","brew":
			# A night at the infirmary.
			injury=0
			hp=max_hp()
		"hatch": bond+=5
	return true

func gather_moss(index: int) -> bool:
	var key="moss%d" % index
	if prologue!="moss" or index<0 or index>=Quests.MOSS.size() or marks.get(key,false)==true: return false
	marks[key]=true
	return true

## The right stone catches; the wrong one puts them all out.
func light_stone(id: String) -> bool:
	if prologue!="stones": return false
	var lit=Quests.stones_lit(marks)
	if lit>=Quests.STONES.size(): return false
	if Quests.STONES[lit].id==id:
		marks["stones"]=lit+1
		return true
	marks["stones"]=0
	return false

func take_bloom() -> bool:
	if prologue!="bloom" or marks.get("bloom",false)==true: return false
	marks["bloom"]=true
	return true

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

func count_item(id: String) -> int:
	return int(inventory.get(id,0))

func add_item(id: String, amount: int = 1) -> bool:
	if not Items.DEFINITIONS.has(id) or amount <= 0: return false
	inventory[id] = count_item(id) + amount
	return true

func spend_item(id: String, amount: int = 1) -> bool:
	if not Items.DEFINITIONS.has(id) or amount <= 0 or count_item(id)<amount: return false
	inventory[id] = count_item(id)-amount
	return true

func save(path: String = SAVE_PATH) -> bool:
	var temporary = path+".tmp"
	var f = FileAccess.open(temporary, FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify(snapshot()))
	f.flush()
	var ok = f.get_error()==OK
	f.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(temporary),ProjectSettings.globalize_path(path))==OK

func snapshot() -> Dictionary:
	return {"version": 2, "stage": stage, "player_name":player_name, "beast_name":beast_name, "hp": hp, "injury": injury, "coins": coins, "affinity_mastery": affinity_mastery.duplicate(true), "fire_cap":fire_cap, "bond": bond, "training": training, "victories": victories, "counter": counter, "studied": studied, "blade": blade, "armour":armour, "looted": looted.duplicate(true), "inventory": inventory.duplicate(true), "location": location.duplicate(true), "prologue": prologue, "marks": marks.duplicate(true), "played": played, "ruin": ruin, "tide": tide, "roots": roots, "bell": bell}

func load_save(path: String = SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path): return false
	return restore_snapshot(JSON.parse_string(FileAccess.get_file_as_string(path)))

## Copy the file, readable or not, before anything overwrites it.
static func archive(path: String = SAVE_PATH, previous: String = PREVIOUS_PATH) -> bool:
	if not FileAccess.file_exists(path): return true
	return DirAccess.copy_absolute(ProjectSettings.globalize_path(path),ProjectSettings.globalize_path(previous))==OK

static func has_previous(previous: String = PREVIOUS_PATH) -> bool:
	var probe = new()
	return probe.load_save(previous) and probe.stage>0

## Exchange the two journeys, so returning to one never loses the other.
func swap_previous(path: String = SAVE_PATH, previous: String = PREVIOUS_PATH) -> bool:
	if not has_previous(previous): return false
	var other = new()
	other.load_save(previous)
	if not archive(path,previous): return false
	if not other.save(path):
		# Put the backup back: the current journey is still intact at `path`.
		other.save(previous)
		return false
	return load_save(path)

## Portable text copy of a journey, for moving between installs.
func to_code() -> String:
	var packed = JSON.stringify(snapshot()).to_utf8_buffer()
	return CODE_PREFIX+Marshalls.raw_to_base64(packed.compress(FileAccess.COMPRESSION_DEFLATE))+"-"+str(packed.size())

static func from_code(code: String):
	var text = code.strip_edges()
	if not text.begins_with(CODE_PREFIX) or text.length()>60000: return null
	var cut = text.rfind("-")
	var size = text.substr(cut+1)
	if cut<=CODE_PREFIX.length() or not size.is_valid_int() or int(size)<=0 or int(size)>200000: return null
	var body = text.substr(CODE_PREFIX.length(),cut-CODE_PREFIX.length())
	if RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$").search(body)==null or body.length()%4!=0: return null
	var raw = Marshalls.base64_to_raw(body).decompress(int(size),FileAccess.COMPRESSION_DEFLATE)
	if raw.size()!=int(size): return null
	var journey = new()
	if not journey.restore_snapshot(JSON.parse_string(raw.get_string_from_utf8())) or journey.stage<=0: return null
	return journey

func restore_snapshot(data) -> bool:
	if not data is Dictionary: return false
	var version=data.get("version",0)
	if not (version is int or version is float) or version!=1 and version!=2: return false
	for key in ["stage","hp","injury","coins","bond","training","victories","blade","armour"]:
		if data.get(key) is float or data.get(key) is int: set(key,maxi(0,int(data[key])))
	for key in ["counter","studied"]:
		set(key,data.get(key,false)==true)
	for key in ["player_name","beast_name"]:
		var val=str(data.get(key,""))
		set(key,val.strip_edges() if valid_name(val) else "")
	for key in ["affinity_mastery","looted","location","marks"]:
		var val=data.get(key,{})
		set(key,val.duplicate(true) if val is Dictionary else {})
	# Legacy counts are never silently turned into scarce elemental cores.
	inventory={}
	var saved_items=data.get("inventory",{})
	if saved_items is Dictionary:
		for id in saved_items:
			if saved_items[id] is float or saved_items[id] is int:
				inventory[id]=maxi(0,int(saved_items[id]))
	if version==1:
		add_item("core_legacy",maxi(0,int(data.get("cores",0))))
		if not data.has("affinity_mastery") and data.get("fire",false)==true:
			mastery=maxi(1,int(data.get("mastery",1)))
	var seconds=data.get("played",-1.0)
	played=maxf(-1.0,float(seconds)) if seconds is float or seconds is int else -1.0
	# An unknown step must never lock a journey: treat it as finished.
	prologue=str(data.get("prologue",Quests.COMPLETE))
	ruin=str(data.get("ruin",Quests.RUIN[0].id))
	if ruin!=Quests.COMPLETE and not Quests.RUIN.any(func(s): return s.id==ruin): ruin=Quests.RUIN[0].id
	tide=str(data.get("tide",Quests.TIDE[0].id))
	if tide!=Quests.COMPLETE and not Quests.TIDE.any(func(s): return s.id==tide): tide=Quests.TIDE[0].id
	roots=str(data.get("roots",Quests.ROOTS[0].id))
	if roots!=Quests.COMPLETE and not Quests.ROOTS.any(func(s): return s.id==roots): roots=Quests.ROOTS[0].id
	bell=str(data.get("bell",Quests.BELL[0].id))
	if bell!=Quests.COMPLETE and not Quests.BELL.any(func(s): return s.id==bell): bell=Quests.BELL[0].id
	if Quests.order(prologue)>=Quests.PROLOGUE.size(): prologue=Quests.COMPLETE
	mastery=mastery
	var minimum_cap=maxi(20,ceili(mastery/20.0)*20)
	fire_cap=clampi(maxi(minimum_cap,int(data.get("fire_cap",20))),20,100)
	fire_cap=mini(100,ceili(fire_cap/20.0)*20)
	blade=clampi(blade,1,3)
	armour=clampi(armour,1,3)
	injury=clampi(injury,0,5)
	hp=clampi(hp,1,max_hp())
	return true

func practice(casts: int, points: int) -> void:
	if fire and casts>0: mastery=maxi(mastery,mini(fire_cap,mastery+casts*points))

## Say what training achieved, or what to do when it achieved nothing.
func mastery_note(gained: int, casts: int) -> String:
	if gained>0: return "Fire mastery +%d (%d/100)." % [gained,mastery]
	if not fire: return ""
	if mastery>=100: return "Fire is fully mastered."
	if mastery>=fire_cap:
		var cost=breakthrough_cost()
		return "Fire mastery is at its cap of %d. Break through at the lab for %d Fire core%s." % [fire_cap,cost,"" if cost==1 else "s"]
	if casts<=0: return "No Fire mastery: hit with Ember during a fight to train it."
	return ""

func practice_water(tides: int, points: int) -> int:
	var before=water_mastery
	if water and tides>0: water_mastery=maxi(before,mini(WATER_CAP,before+tides*points))
	return water_mastery-before

## Holding real blows with Stone is what trains it.
func practice_earth(blocks: int, points: int) -> int:
	var before=earth_mastery
	if earth and blocks>0: earth_mastery=maxi(before,mini(EARTH_CAP,before+blocks*points))
	return earth_mastery-before

## Lightning is trained by every Jolt that reaches its target.
func practice_lightning(jolts: int, points: int) -> int:
	var before=lightning_mastery
	if lightning and jolts>0: lightning_mastery=maxi(before,mini(LIGHTNING_CAP,before+jolts*points))
	return lightning_mastery-before

func reward(kind: String, won: bool, remaining_hp: int, casts: int, tides: int = 0, stones: int = 0, jolts: int = 0) -> String:
	var note=_reward(kind,won,remaining_hp,casts)
	if won:
		var gained=practice_water(tides,2 if kind=="Training" else 3)
		if gained>0: note+=("  " if note.contains("\n") or kind=="Training" else "\n")+"Water mastery +%d (%d/%d)." % [gained,water_mastery,WATER_CAP]
		var firmer=practice_earth(stones,2 if kind=="Training" else 3)
		if firmer>0: note+=("  " if note.contains("\n") or kind=="Training" else "\n")+"Earth mastery +%d (%d/%d)." % [firmer,earth_mastery,EARTH_CAP]
		var quicker=practice_lightning(jolts,2 if kind=="Training" else 3)
		if quicker>0: note+=("  " if note.contains("\n") or kind=="Training" else "\n")+"Lightning mastery +%d (%d/%d)." % [quicker,lightning_mastery,LIGHTNING_CAP]
	return note

func _reward(kind: String, won: bool, remaining_hp: int, casts: int) -> String:
	var starting_mastery=mastery
	if kind == "Training":
		if won:
			training += 1
			if has_companion(): bond += 5
			coins += 8
			practice(casts,2)
		return ("Training complete. "+("Bond +5, coins" if has_companion() else "Coins")+" +8. "+mastery_note(mastery-starting_mastery,casts)).strip_edges() if won else "Training ended. No injuries or lost resources."
	hp = clampi(remaining_hp, 1, max_hp())
	if not won:
		injury = mini(injury + 1, 5)
		hp = mini(hp, max_hp())
		return "Retreated with injuries. Visit the infirmary."
	victories += 1
	var gain = 3 if kind == "Ember Sentinel" else 1
	var core_id = "core_ember" if kind in ["Ember Sentinel","Cinderback","Vault Sentry","Stone Watcher"] else "core_earth"
	if kind in ["Drowned Husk","Silt Stalker","Tide Warden"]: core_id="core_water"
	if kind=="Wound Construct": core_id="core_lightning"
	if kind=="Tide Warden": gain=3
	# A hollow beast has nothing left to give.
	if kind in ["Hollow Thornback","Hollow Warden"]: gain=0
	if kind in ["Stone Coil","Wound Construct"]: gain=2
	# Some leave one great core. It is a story item, kept as a mark.
	var great={"Stoneback":"A strong Earth core, still warm","Steeple Ram":"A strong Lightning core, still humming"}.get(kind,"")
	# The academy's own machines are not for taking apart.
	var spare="The academy keeps its machines" if kind in ["Trial Construct","The Proctor"] else "No core left to take"
	if great!="" or kind in ["Trial Construct","The Proctor"]: gain=0
	if gain>0: add_item(core_id,gain)
	add_item("twig")
	var herbs = victories%3==0
	if herbs: add_item("herb")
	coins += 18 if kind == "Ember Sentinel" else 12
	if has_companion(): bond += 8
	practice(casts,3)
	if kind == "Ember Sentinel": stage = maxi(stage,4)
	elif stage < 3: stage = 3
	return ("%s · +%d coins%s · +1 twig%s\n" % [great if great!="" else spare if gain==0 else "+%d %s%s" % [gain,Items.item_name(core_id),"" if gain==1 else "s"],18 if kind=="Ember Sentinel" else 12," · +8 bond" if has_companion() else ""," · +1 herb" if herbs else ""]+mastery_note(mastery-starting_mastery,casts)).strip_edges()

func can_study() -> bool:
	return has_companion() and count_item("core_ember")>=1 and not studied

func study() -> bool:
	if not can_study(): return false
	studied=true
	return true

func calibrate_legacy() -> bool:
	var n=count_item("core_legacy")
	if n<=0: return false
	spend_item("core_legacy",n)
	add_item("core_ember",n)
	return true

func can_awaken() -> bool:
	return has_companion() and stage>=3 and count_item("core_ember")>=int(Affinities.DEFINITIONS["ember"]["core_cost"]) and bond>=int(Affinities.DEFINITIONS["ember"]["minimum_bond"]) and studied and not fire

func awaken() -> bool:
	if not can_awaken(): return false
	spend_item("core_ember",int(Affinities.DEFINITIONS["ember"]["core_cost"]))
	fire=true
	mastery=1
	return true

func breakthrough_cost() -> int:
	return fire_cap/20

func can_breakthrough() -> bool:
	return fire and fire_cap<100 and mastery>=fire_cap and count_item("core_ember")>=breakthrough_cost()

func breakthrough() -> bool:
	if not can_breakthrough(): return false
	spend_item("core_ember",breakthrough_cost())
	fire_cap+=20
	return true

func gear_cost(slot: String) -> Dictionary:
	if slot not in ["blade","armour"]: return {}
	var tier: int = get(slot)
	if tier>=3: return {}
	return {"twig":tier+1,"coins":(25 if slot=="blade" else 20)+15*(tier-1)}

func can_upgrade_gear(slot: String) -> bool:
	var cost=gear_cost(slot)
	return not cost.is_empty() and coins>=cost.coins and count_item("twig")>=cost.twig

func upgrade_gear(slot: String) -> bool:
	if not can_upgrade_gear(slot): return false
	var cost=gear_cost(slot)
	spend_item("twig",cost.twig)
	coins-=cost.coins
	set(slot,int(get(slot))+1)
	return true

const TREATMENT_PRICE=8
const TREATMENT_SECONDS={"standard":6.0,"herb":1.5,"charity":10.0}

func can_treat(kind: String) -> bool:
	if hp>=100 and injury==0: return false
	match kind:
		"standard": return coins>=TREATMENT_PRICE
		"herb": return coins>=TREATMENT_PRICE and count_item("herb")>0
		"charity": return coins<TREATMENT_PRICE
	return false

func treat(kind: String) -> bool:
	if not can_treat(kind): return false
	if kind!="charity": coins-=TREATMENT_PRICE
	if kind=="herb": spend_item("herb")
	injury=0
	hp=100
	return true

func collect(id: String, kind: String) -> String:
	if looted.has(id) or kind not in ["core","coins","twig","herb"]: return ""
	looted[id]=true
	match kind:
		"core":
			add_item("core_ember")
			return "Found a Fire core!"
		"coins":
			coins+=15
			return "Found 15 coins."
		"twig":
			add_item("twig")
			return "Collected a weathered twig."
		"herb":
			add_item("herb")
			return "Collected a Wildleaf herb."
	return ""
