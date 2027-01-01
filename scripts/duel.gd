extends RefCounted
## Timing-based side-view combat. Nox has absolutely no combat abilities until
## awakening Fire. Guard, evade, stamina and attack recovery are independent.
# Per-opponent tempo. Wind-ups stay above human reaction time (~.25 s), so
# every attack can be answered; what changes is how little time is wasted.
const TUNING = {
	"Training":{"hp":105.0,"light":.80,"heavy":1.04,"gap":1.35,"rest":.63,"heavy_rest":.95,"speed":170.0,"damage":12.0,"chain":.50,"lunge":0.0,
		"pattern":["light","light","heavy"]},
	"Thornback":{"hp":200.0,"light":.64,"heavy":.90,"gap":1.0,"rest":.56,"heavy_rest":.88,"speed":200.0,"damage":20.0,"chain":.44,"lunge":.72,
		"pattern":["light","light","heavy","combo","light","heavy"]},
	"Cinderback":{"hp":230.0,"light":.58,"heavy":.84,"gap":.88,"rest":.54,"heavy_rest":.84,"speed":220.0,"damage":21.0,"chain":.42,"lunge":.66,
		"pattern":["light","combo","heavy","light","combo","heavy"]},
	"Elder Thornback":{"hp":235.0,"light":.62,"heavy":.90,"gap":.95,"rest":.62,"heavy_rest":1.0,"speed":190.0,"damage":21.5,"chain":.44,"lunge":.70,
		"pattern":["light","heavy","combo","light","combo","heavy"]},
	"Vault Sentry":{"hp":300.0,"light":.56,"heavy":.80,"gap":.84,"rest":.58,"heavy_rest":.95,"speed":205.0,"damage":23.0,"chain":.40,"lunge":.64,
		"pattern":["heavy","light","triple","heavy","light","combo"]},
	"Stone Watcher":{"hp":265.0,"light":.57,"heavy":.80,"gap":.86,"rest":.58,"heavy_rest":.95,"speed":200.0,"damage":22.5,"chain":.40,"lunge":.65,
		"pattern":["light","combo","heavy","light","heavy","triple"]},
	# Emptied of its core: no fear, little rest, and it never stops coming.
	# `steady` opponents never leap twice in a row, so their rhythm can be learned.
	"Hollow Thornback":{"hp":315.0,"light":.57,"heavy":.84,"gap":.84,"rest":.60,"heavy_rest":.95,"speed":235.0,"damage":23.5,"chain":.42,"lunge":.84,"steady":true,
		"pattern":["light","combo","heavy","lunge","light","triple","heavy"]},
	"Drowned Husk":{"hp":285.0,"light":.55,"heavy":.80,"gap":.76,"rest":.56,"heavy_rest":.90,"speed":215.0,"damage":23.0,"chain":.40,"lunge":.64,
		"pattern":["heavy","light","combo","heavy","triple"]},
	"Silt Stalker":{"hp":270.0,"light":.53,"heavy":.80,"gap":.72,"rest":.54,"heavy_rest":.88,"speed":260.0,"damage":22.0,"chain":.42,"lunge":.80,"steady":true,
		"pattern":["light","lunge","combo","light","heavy"]},
	"Tide Warden":{"hp":400.0,"light":.57,"heavy":.84,"gap":.80,"rest":.58,"heavy_rest":.92,"speed":225.0,"damage":23.5,"chain":.42,"lunge":.80,"steady":true,
		"pattern":["light","heavy","combo","lunge","light","heavy"]},
	"Ember Sentinel":{"hp":420.0,"light":.55,"heavy":.84,"gap":.80,"rest":.56,"heavy_rest":.88,"speed":240.0,"damage":22.0,"chain":.40,"lunge":.64,
		"pattern":["light","combo","heavy","light","heavy","combo"]},
	# The Rooted Cave. A `quake` shakes the whole floor: only Stone holds it.
	# Quakes stand at least a full Stone cooldown apart; the tests enforce it.
	"Rootbound Thornback":{"hp":300.0,"light":.55,"heavy":.80,"gap":.78,"rest":.56,"heavy_rest":.90,"speed":210.0,"damage":23.0,"chain":.40,"lunge":.66,
		"pattern":["light","combo","heavy","light","triple","heavy"]},
	"Stoneback":{"hp":480.0,"light":.60,"heavy":.86,"gap":.84,"rest":.60,"heavy_rest":.98,"speed":170.0,"damage":23.5,"chain":.44,"lunge":.86,"steady":true,"quake":1.55,
		"pattern":["heavy","light","combo","quake","light","heavy","combo","quake"]},
	"Stone Coil":{"hp":275.0,"light":.54,"heavy":.82,"gap":.74,"rest":.54,"heavy_rest":.90,"speed":240.0,"damage":22.5,"chain":.42,"lunge":.80,"steady":true,"quake":1.45,
		"pattern":["light","combo","lunge","quake","light","heavy","combo"]},
	"Hollow Warden":{"hp":780.0,"light":.57,"heavy":.84,"gap":.80,"rest":.58,"heavy_rest":.92,"speed":215.0,"damage":24.0,"chain":.42,"lunge":.82,"steady":true,"quake":1.45,"sink":1.05,
		"pattern":["light","heavy","combo","quake"]},
	# The Trial Hall. A `bolt` comes down where the player was standing when it
	# locked; only moving, evading or grounded stone answers it. A `gather`
	# fills the whole room, and only Jolt breaks it. Gathers stand at least a
	# full Jolt cooldown apart; the tests enforce it.
	"Trial Construct":{"hp":330.0,"light":.58,"heavy":.82,"gap":.80,"rest":.58,"heavy_rest":.95,"speed":205.0,"damage":23.0,"chain":.42,"lunge":.68,"steady":true,
		"pattern":["light","combo","heavy","light","triple","heavy"]},
	"Steeple Ram":{"hp":520.0,"light":.56,"heavy":.84,"gap":.78,"rest":.58,"heavy_rest":.98,"speed":235.0,"damage":23.5,"chain":.42,"lunge":.80,"steady":true,"bolt":1.15,
		"pattern":["light","bolt","combo","heavy","bolt","light","lunge","heavy"]},
	"Wound Construct":{"hp":430.0,"light":.56,"heavy":.82,"gap":.80,"rest":.58,"heavy_rest":.95,"speed":205.0,"damage":23.0,"chain":.42,"lunge":.70,"steady":true,"gather":1.70,
		"pattern":["light","combo","gather","heavy","light","triple","gather","heavy"]},
	# It counts. One blow, two blows, three blows, and then the room.
	"The Proctor":{"hp":760.0,"light":.58,"heavy":.84,"gap":.80,"rest":.60,"heavy_rest":.95,"speed":205.0,"damage":24.0,"chain":.44,"lunge":.80,"steady":true,"bolt":1.05,"gather":1.65,"counts":true,
		"pattern":["light","combo","triple","gather"]}
}
# Below half health the Sentinel ignites: faster, and it chains three hits.
const ENRAGED = {"light":.49,"heavy":.77,"gap":.60,"pattern":["combo","heavy","triple","light","heavy","triple"]}
# At half health the Warden's shell thickens and it stops being patient.
const SURGE = {"light":.50,"heavy":.78,"gap":.62,"pattern":["combo","lunge","heavy","triple","light","heavy"]}
# Half empty, she stops standing still: she sinks, and comes up underfoot.
const DEEP = {"light":.51,"heavy":.78,"gap":.62,"pattern":["sink","combo","heavy","quake","light","sink","triple","heavy","combo","quake"]}
# At half, the Proctor starts again from one, and uses the roof.
const RECOUNT = {"light":.53,"gap":.66,"pattern":["bolt","combo","bolts","gather"]}
const TIDE_REACH = 430.0
const TIDE_COST = 24.0
const TIDE_COOLDOWN = 4.0
const SLOW_TIME = 3.2
# Stone: the companion's scales cover the player for a moment. While they do, a
# guard holds against heavy blows, and stops a quake dead.
const STONE_COST = 20.0
const STONE_COOLDOWN = 5.0
const STONE_TIME = 1.7
const STAGGER = 1.9
# Jolt: small damage and quick hands. It breaks a gather, and cuts short a run
# of blows that has already begun.
const JOLT_REACH = 430.0
const JOLT_COST = 24.0
const JOLT_COOLDOWN = 5.0
const BOLT_LOCK = .42
const BOLT_WIDE = 66.0
# The partner's kestrel comes down after a perfect guard, and then needs a rest.
const DIVE_DAMAGE = 15.0
const DIVE_COOLDOWN = 7.0
const DIVE_TIME = .55
# A quake loses strength with distance, but never reaches zero.
const QUAKE_NEAR = 170.0
const QUAKE_FAR = 620.0
# How long the Warden stays bare once its water shell is broken.
const SHELL_BREAK = 7.5
const PERFECT = .33
const LIGHT_REACH = 165.0
const HEAVY_REACH = 225.0
const LUNGE_TIME = .17
const LUNGE_SPEED = 1500.0
var tune: Dictionary
var warning_total: float = 1.0
var chain: int = 0
var lunging: bool = false
var last_leap: bool = false
var enraged: bool = false
var roar: float = 0.0
var power: float = 1.0
var kind: String
var beast_name: String
var hp: float
var max_hp: float
var enemy_hp: float
var enemy_max: float
var player_x: float = 320
var enemy_x: float = 920
var stamina: float = 100
var attack_cd: float = 0
var spell_cd: float = 0
var evade: float = 0
var swing: float = 0
var cast: float = 0
var hit_flash: float = 0
var enemy_flash: float = 0
var timer: float = 1.20
var warning: float = 0
var guard: bool = false
var guard_time: float = 0
var heavy: bool = false
var attack_windup: float = 0
var recovering: float = 0
var result: int = 0
var casts: int = 0
var fire: bool
var mastery: int
var counter: bool
var blade: int
var armour: int
var companion: bool = true
var water: bool = false
var water_mastery: int = 0
var tide_cd: float = 0.0
var tide_cast: float = 0.0
var tide_hit: bool = false
var tide_target: float = 0.0
var tides: int = 0
var slow: float = 0.0
# Layers of water around the Warden. While any remain, fire and steel barely hurt.
var shell: int = 0
var shell_max: int = 0
var shell_timer: float = 0.0
var earth: bool = false
var earth_mastery: int = 0
var stone: float = 0.0
var stone_total: float = 1.0
var stone_cd: float = 0.0
var stone_cast: float = 0.0
# Blows that Stone really held, which is what trains it.
var stones: int = 0
var quaking: bool = false
# She is under the floor: nothing reaches her until she comes up.
var sunk: bool = false
var lightning: bool = false
var lightning_mastery: int = 0
var jolt_cd: float = 0.0
var jolt_cast: float = 0.0
var jolt_hit: bool = false
var jolt_target: float = 0.0
var jolts: int = 0
# A bolt's marker follows the player, then stops following.
var bolting: bool = false
var bolt_x: float = 640.0
var gathering: bool = false
# Who is fighting beside the player, apart from their own beast.
var partner: String = ""
var dive_cd: float = 0.0
var dive: float = 0.0
var dives: int = 0
var progress
var core_uses: int = 0
var core_cd: float = 0.0
const CORE_HEAL: int = 25
const CORE_LIMIT: int = 2
const CORE_COOLDOWN: float = 8.0
const Items = preload("res://scripts/items.gd")
var attack_count: int = 0
var notice: String = "Close in. Watch for the enemy's wind-up."
var notice_time: float = 3.5

# Presentation-only state. No damage, cooldown or collision depends on it.
var effects: Array[Dictionary] = []
var strike_index: int = 0
var player_stride: float = 0.0
var enemy_stride: float = 0.0
var player_moving: bool = false
var enemy_moving: bool = false
var dodge_origin: float = 320.0
var dodge_face: float = 1.0
var enemy_impact: float = 0.0
var impact_heavy: bool = false
var impact_face: float = -1.0
var cast_origin: float = 0.0
var cast_target: float = 0.0
var cast_face: float = 1.0
var cast_hit: bool = false

func _effect(kind_id: String, x: float, amount: float = 0.0, face: float = 1.0) -> void:
	effects.append({"kind":kind_id, "x":x, "amount":amount, "face":face, "age":0.0})
	if effects.size() > 16: effects.pop_front()

func advance_visuals(delta: float) -> void:
	enemy_impact = maxf(0.0,enemy_impact-delta)
	for i in range(effects.size()-1,-1,-1):
		effects[i].age += delta
		if effects[i].age >= .82: effects.remove_at(i)

func visual_player_x() -> float:
	if evade <= 0.0: return player_x
	var progress = clampf((.38-evade)/.25,0.0,1.0)
	return lerpf(dodge_origin,player_x,smoothstep(0.0,1.0,progress))

func advance_result_visuals(delta: float) -> void:
	advance_visuals(delta)
	for prop in ["swing","cast","tide_cast","stone_cast","stone","jolt_cast","dive","evade","hit_flash","enemy_flash","notice_time","recovering"]:
		set(prop,maxf(0.0,get(prop)-delta))
	player_moving = false
	enemy_moving = false

func _init(p, opponent: String) -> void:
	progress=p
	kind = opponent
	beast_name=p.display_beast()
	max_hp = p.max_hp() if kind != "Training" else 100.0
	hp = p.hp if kind != "Training" else 100.0
	tune = TUNING.get(kind,TUNING["Thornback"]).duplicate()
	# The Wilds keep pace with Fire, so mastery adds options, not autopilot.
	var growth = float(p.mastery) if kind!="Training" else 0.0
	enemy_max = roundf(tune.hp*(1.0+growth*.006))
	power = 1.0+growth*.0025
	enemy_hp = enemy_max
	companion = p.has_companion()
	fire = p.fire and companion
	mastery = p.mastery
	water = p.water and companion
	water_mastery = p.water_mastery
	earth = p.earth and companion
	earth_mastery = p.earth_mastery
	lightning = p.lightning and companion
	lightning_mastery = p.lightning_mastery
	if kind=="Tide Warden":
		shell_max = 2
		shell = 2
	counter = p.counter
	blade = p.blade
	armour = p.armour

func can_use_core(id: String) -> bool:
	return kind!="Training" and result==0 and enemy_hp>0 and hp>0 and hp<max_hp and core_cd<=0 and core_uses<CORE_LIMIT and Items.is_core(id) and progress.count_item(id)>0

func use_core(id: String) -> bool:
	if not can_use_core(id): return false
	if not progress.spend_item(id): return false
	var gain=minf(CORE_HEAL,max_hp-hp)
	hp+=gain
	core_uses+=1
	core_cd=CORE_COOLDOWN
	progress.hp=clampi(int(hp),1,progress.max_hp())
	notice="Core recovery +%d HP" % int(gain)
	notice_time=2.0
	return true

func direction() -> float:
	return 1.0 if enemy_x >= player_x else -1.0

func move_axis(axis: float, delta: float) -> void:
	if result != 0: return
	var before = player_x
	var velocity = 240.0
	if guard: velocity = 95.0
	if attack_windup > 0 or swing>0: velocity=80.0
	player_x = clampf(player_x + axis*velocity*delta,85,1195)
	if absf(player_x-enemy_x)<78 and not sunk:
		player_x=clampf(enemy_x-direction()*78,85,1195)
	player_moving = absf(player_x-before)>.05
	player_stride += absf(player_x-before)/16.0

func attack() -> void:
	if attack_cd > 0 or stamina < 16 or result != 0 or evade>0 or guard: return
	stamina -= 16
	attack_cd = .67
	attack_windup = .19
	swing = .38
	strike_index += 1

func dodge(axis: float = 0.0) -> void:
	if evade > 0 or stamina < 25 or result != 0: return
	stamina -= 25
	evade = .38
	attack_windup=0
	swing=0
	# A neutral dodge retreats; a held movement direction chooses the roll.
	# At a corner, make an escape possible instead of trapping the player
	# between the opponent and an invisible wall.
	var facing = direction()
	var roll_dir = signf(axis) if absf(axis) > .12 else -facing
	var available = 1195.0-player_x if roll_dir > 0 else player_x-85.0
	var distance = absf(player_x-enemy_x)
	if roll_dir == -facing and available < 60.0 and distance <= 179.0:
		var escape = enemy_x + facing*78.0
		if escape >= 85.0 and escape <= 1195.0:
			roll_dir = facing
	var destination = clampf(player_x+roll_dir*179.0,85.0,1195.0)
	if roll_dir == facing:
		if distance <= 179.0:
			# Roll through a nearby foe, ending outside its collision space.
			var across = enemy_x+facing*78.0
			if across >= 85.0 and across <= 1195.0:
				destination = across if absf(destination-enemy_x)<78.0 else destination
			else:
				# The other wall is too close to cross safely.
				destination = player_x
		elif absf(destination-enemy_x)<78.0:
			destination = enemy_x-facing*78.0
	dodge_origin = player_x
	dodge_face = roll_dir
	player_x = destination
	_effect("dodge",dodge_origin,0.0,roll_dir)
	notice="Evade"
	notice_time=.8

func command() -> void:
	# Also enforced in the simulation, not merely the button.
	if not fire:
		notice="%s has no combat affinity yet." % beast_name if companion else "You are on your own for now."
		notice_time=1.6
		return
	if spell_cd>0 or stamina<22 or result!=0 or evade>0 or guard: return
	spell_cd=3.2
	stamina-=22
	cast=.45
	cast_origin=player_x
	cast_face=direction()
	cast_hit=absf(player_x-enemy_x)<=480 and not sunk
	cast_target=enemy_x if cast_hit else clampf(player_x+cast_face*480.0,85.0,1195.0)
	if cast_hit:
		var damage = (23+mini(mastery,50)*.75+maxi(0,mastery-50)*.35)*fire_factor()
		enemy_hp-=damage
		_effect("fire",enemy_x,damage,cast_face)
		enemy_flash=.24
		casts+=1
		notice="Ember command!" if shell==0 else "The water swallows the flame. Use Tide!"
	else:
		notice="It is under the floor." if sunk else "Companion out of range."
	notice_time=1.6

## Water: a wave that slows, mends a little, and strips away other water.
func tide() -> void:
	if not water:
		notice="%s has not learned Water yet." % beast_name if companion else "You are on your own for now."
		notice_time=1.6
		return
	if tide_cd>0 or stamina<TIDE_COST or result!=0 or evade>0 or guard: return
	tide_cd=TIDE_COOLDOWN
	stamina-=TIDE_COST
	tide_cast=.60
	tide_hit=absf(player_x-enemy_x)<=TIDE_REACH and not sunk
	tide_target=enemy_x if tide_hit else clampf(player_x+direction()*TIDE_REACH,85.0,1195.0)
	notice_time=1.6
	if not tide_hit:
		notice="It is under the floor." if sunk else "The wave falls short."
		return
	tides+=1
	enemy_flash=.24
	var damage=12.0+water_mastery*.35
	hp=minf(max_hp,hp+4.0+water_mastery*.10)
	if shell>0:
		damage*=.4
		shell-=1
		notice="The shell thins!"
		if shell==0:
			# Bare, and off balance: the opening everything is built around.
			shell_timer=SHELL_BREAK
			warning=0.0
			chain=0
			heavy=false
			lunging=false
			recovering=1.7
			timer=tune.gap
			notice="Its shell breaks! Strike now!"
			_effect("shell_break",enemy_x,0.0,direction())
	else:
		slow=SLOW_TIME
		notice="Tide! It slows down."
	enemy_hp-=damage
	_effect("tide",enemy_x,damage,direction())

## Earth: a skin of stone that only means something behind a raised guard.
## It can be called while already guarding, because the companion does it.
func call_stone() -> void:
	if not earth:
		notice="%s has not learned Earth yet." % beast_name if companion else "You are on your own for now."
		notice_time=1.6
		return
	if stone_cd>0 or stamina<STONE_COST or result!=0 or evade>0: return
	stone_cd=STONE_COOLDOWN
	stamina-=STONE_COST
	stone_total=STONE_TIME+mini(earth_mastery,40)*.01
	stone=stone_total
	stone_cast=.45
	notice="Stone! Hold your guard."
	notice_time=1.4
	_effect("stone_up",player_x,0.0,direction())

## Lightning: quick and light. Against a gather it is the whole answer.
func jolt() -> void:
	if not lightning:
		notice="%s has not learned Lightning yet." % beast_name if companion else "You are on your own for now."
		notice_time=1.6
		return
	if jolt_cd>0 or stamina<JOLT_COST or result!=0 or evade>0 or guard: return
	jolt_cd=JOLT_COOLDOWN
	stamina-=JOLT_COST
	jolt_cast=.42
	jolt_hit=absf(player_x-enemy_x)<=JOLT_REACH and not sunk
	jolt_target=enemy_x if jolt_hit else clampf(player_x+direction()*JOLT_REACH,85.0,1195.0)
	notice_time=1.6
	if not jolt_hit:
		notice="It is under the floor." if sunk else "Too far for Jolt."
		return
	jolts+=1
	enemy_flash=.24
	var damage=(13.0+lightning_mastery*.30)*(.4 if shell>0 else 1.0)
	notice="Jolt!"
	if slow>0 and shell==0:
		# Wet things carry it.
		damage*=1.5
		notice="Jolt runs through the water!"
	if gathering:
		gathering=false
		warning=0.0
		chain=0
		recovering=STAGGER
		timer=tune.gap
		_effect("stagger",enemy_x,0.0,direction())
		notice="Jolt breaks the charge! Strike now!"
	elif chain>0:
		chain=0
		notice="Jolt cuts it short!"
	enemy_hp-=damage
	_effect("jolt",enemy_x,damage,direction())

## The kestrel waits for the moment a guard is perfect.
func _dive() -> void:
	if partner.is_empty() or dive_cd>0 or sunk: return
	dive_cd=DIVE_COOLDOWN
	dive=DIVE_TIME
	dives+=1

func _surge() -> void:
	enraged=true
	tune.merge(SURGE,true)
	attack_count=0
	shell_max=3
	shell=3
	shell_timer=0.0
	_effect("shell_up",enemy_x,0.0,-direction())
	notice="The river answers it!"
	notice_time=1.8

## What gets through: water on the enemy smothers fire and turns steel.
func fire_factor() -> float:
	return .20 if shell>0 else .60 if kind=="Drowned Husk" else 1.0

func reach() -> float:
	return HEAVY_REACH if heavy else LIGHT_REACH

## How hard a quake hits at this distance: 1.5 blows up close, a third of one far away.
func quake_force() -> float:
	return lerpf(1.5,.35,smoothstep(QUAKE_NEAR,QUAKE_FAR,absf(player_x-enemy_x)))

func _wind_up(style: String) -> void:
	heavy = style=="heavy"
	sunk = style=="sink"
	lunging = style=="lunge" or sunk
	quaking = style=="quake"
	bolting = style in ["bolt","bolts"]
	gathering = style=="gather"
	if bolting: bolt_x = player_x
	last_leap = lunging
	chain = {"combo":1,"triple":2,"bolts":2}.get(style,0)
	warning_total = tune[{"heavy":"heavy","lunge":"lunge","quake":"quake","sink":"sink","bolt":"bolt","bolts":"bolt","gather":"gather"}.get(style,"light")]
	warning = warning_total
	notice = ("IT GATHERS · JOLT!" if lightning else "IT GATHERS · STONE, THEN GUARD!") if gathering else "LIGHTNING · MOVE OFF THE MARK!" if bolting else ("QUAKE · STONE, THEN GUARD!" if earth else "QUAKE · GET FAR AWAY!") if quaking else "It sinks · guard as it comes up" if sunk else "HEAVY ATTACK · EVADE!" if heavy else ("It is about to LEAP · guard as it lands" if lunging else ("Combo · keep defending" if chain>0 else "Incoming attack · guard or evade"))
	notice_time = warning
	if sunk: _effect("sink",enemy_x,0.0,-direction())

## At half health the Hollow Warden goes under the floor for the first time.
func _go_deep() -> void:
	enraged=true
	tune.merge(DEEP,true)
	attack_count=0
	warning=0.0
	chain=0
	heavy=false
	quaking=false
	lunging=false
	recovering=0.0
	roar=.8
	timer=.35
	_effect("quake",enemy_x,0.0,-direction())
	notice="The floor gives way beneath her."
	notice_time=1.8

## The Proctor loses count at half, and begins again from one.
func _recount() -> void:
	enraged=true
	tune.merge(RECOUNT,true)
	attack_count=0
	warning=0.0
	chain=0
	heavy=false
	lunging=false
	bolting=false
	gathering=false
	recovering=0.0
	roar=1.0
	timer=.35
	_effect("toll",enemy_x,0.0,-direction())
	notice="It begins again, from one."
	notice_time=1.8

## Which number the Proctor is on: 1 to 4, or 0 before the first.
func count_of() -> int:
	if not tune.get("counts",false) or attack_count==0: return 0
	return (attack_count-1)%4+1

func _ignite() -> void:
	enraged = true
	tune.merge(ENRAGED,true)
	attack_count = 0
	warning = 0.0
	chain = 0
	heavy = false
	lunging = false
	recovering = 0.0
	roar = 1.0
	timer = .35
	_effect("ignite",enemy_x,0.0,-direction())
	notice = "The Sentinel ignites!"
	notice_time = 1.8

func _land_strike() -> void:
	if absf(player_x-enemy_x)<=153 and not sunk:
		var damage=13.0+blade*3
		if shell>0: damage*=.25
		elif recovering>0: damage*=1.65
		elif roar>0: damage*=.35
		elif kind in ["Thornback","Cinderback","Elder Thornback","Vault Sentry","Stone Watcher","Hollow Thornback","Drowned Husk","Silt Stalker","Rootbound Thornback","Stoneback","Stone Coil","Trial Construct","Steeple Ram","Wound Construct"]: damage*=.62
		elif kind in ["Ember Sentinel","Hollow Warden","The Proctor"]: damage*=.55
		elif warning>0: damage*=.75
		enemy_hp-=damage
		_effect("strike",enemy_x,damage,direction())
		enemy_flash=.18
		notice="The water turns your blade. Use Tide!" if shell>0 else "Punish the opening!" if recovering>0 else ("Armored · wait for an opening" if kind!="Training" else "Clean strike!")
	else:
		notice="Strike missed. Close the distance."
	notice_time=1.0

## The whole floor moves. Evading does nothing; distance helps a little.
func _land_quake() -> void:
	warning=0.0
	quaking=false
	enemy_impact=.32
	impact_heavy=true
	impact_face=-direction()
	_effect("quake",enemy_x,0.0,impact_face)
	timer=tune.gap
	recovering=tune.heavy_rest
	var damage:float=tune.damage*power*quake_force()*(1.0-.12*(armour-1))
	if stone>0 and guard:
		stones+=1
		damage=0.0
		# The shock runs back the way it came.
		recovering=STAGGER
		enemy_flash=.24
		_effect("stone_block",player_x,0.0,direction())
		_effect("stagger",enemy_x,0.0,direction())
		notice="Stone holds! It staggers. Strike now!"
	else:
		notice="The ground throws you! Only Stone can hold it." if earth else "The ground throws you! Keep your distance."
		_effect("hurt",player_x,damage,-direction())
		hit_flash=.25
	hp-=damage
	notice_time=1.6

## It falls on the mark. Steel can't stop it, but stone carries it away.
func _land_bolt() -> void:
	warning=0.0
	enemy_impact=.24
	impact_heavy=false
	impact_face=-direction()
	_effect("bolt",bolt_x,0.0,impact_face)
	if absf(player_x-bolt_x)<BOLT_WIDE and evade<=0:
		var damage:float=tune.damage*power*1.25*(1.0-.12*(armour-1))
		if stone>0 and guard:
			stones+=1
			damage=0.0
			_effect("stone_block",player_x,0.0,direction())
			notice="Stone carries it into the floor!"
		else:
			_effect("hurt",player_x,damage,-direction())
			hit_flash=.25
			notice="It can't be guarded. Move off the mark!"
		hp-=damage
	else:
		notice="It strikes where you were."
	notice_time=1.3
	if chain>0:
		chain-=1
		warning_total=tune.bolt*.66
		warning=warning_total
		bolt_x=player_x
	else:
		bolting=false
		recovering=tune.rest
		timer=tune.gap

## Everything it was holding, all at once, everywhere.
func _land_gather() -> void:
	warning=0.0
	gathering=false
	enemy_impact=.32
	impact_heavy=true
	impact_face=-direction()
	_effect("discharge",enemy_x,0.0,impact_face)
	recovering=tune.heavy_rest
	timer=tune.gap
	var damage:float=tune.damage*power*1.55*(1.0-.12*(armour-1))
	if stone>0 and guard:
		stones+=1
		damage*=.35
		_effect("stone_block",player_x,0.0,direction())
		notice="Stone takes most of it."
	else: notice="It fills the room! Jolt it before it lets go." if lightning else "It fills the whole room!"
	_effect("hurt",player_x,damage,-direction())
	hit_flash=.25
	hp-=damage
	notice_time=1.6

func step(delta: float) -> void:
	if result!=0:return
	advance_visuals(delta)
	var previous_enemy_x = enemy_x
	enemy_moving=false
	if guard:
		guard_time+=delta
		stamina=maxf(0,stamina-delta*7)
	else:
		guard_time=0
	for prop in ["attack_cd","spell_cd","evade","swing","cast","hit_flash","enemy_flash","notice_time","recovering","core_cd","tide_cd","tide_cast","slow","stone","stone_cd","stone_cast","jolt_cd","jolt_cast","dive_cd"]:
		set(prop,maxf(0,get(prop)-delta))
	if dive>0:
		dive=maxf(0,dive-delta)
		if dive<=0 and not sunk:
			enemy_hp-=DIVE_DAMAGE
			enemy_flash=.2
			_effect("dive",enemy_x,DIVE_DAMAGE,direction())
	if attack_windup>0:
		attack_windup-=delta
		if attack_windup<=0:
			_land_strike()
	if not guard and attack_cd<=.15 and evade<=0:
		stamina=minf(100,stamina+delta*26)
	if enemy_hp<=0:
		enemy_hp=0
		result=1
		return
	if hp<=0:
		hp=0
		result=-1
		return
	if kind=="Ember Sentinel" and not enraged and enemy_hp<=enemy_max*.5: _ignite()
	if kind=="Hollow Warden" and not enraged and enemy_hp<=enemy_max*.5: _go_deep()
	if kind=="The Proctor" and not enraged and enemy_hp<=enemy_max*.5: _recount()
	if kind=="Tide Warden":
		if not enraged and enemy_hp<=enemy_max*.5: _surge()
		elif shell==0:
			shell_timer-=delta
			if shell_timer<=0 and warning<=0 and recovering<=0:
				shell=shell_max
				_effect("shell_up",enemy_x,0.0,-direction())
				notice="The water closes over it again."
				notice_time=1.6
	# Everything the enemy does takes longer in deep water.
	var pace=delta*(.66 if slow>0 else 1.0)
	if roar>0:
		roar=maxf(0,roar-delta)
		# A burst of heat shoves the player out of reach before phase two.
		if roar>.62 and evade<=0: player_x=clampf(player_x-direction()*430.0*delta,85.0,1195.0)
	elif warning>0:
		warning-=pace
		if lunging and warning<LUNGE_TIME:
			var landing=clampf(player_x-direction()*92.0,85.0,1195.0)
			if absf(player_x-enemy_x)>92.0: enemy_x=move_toward(enemy_x,landing,LUNGE_SPEED*pace)
			enemy_moving=true
		if bolting and warning>BOLT_LOCK: bolt_x=player_x
		if warning<=0 and quaking: _land_quake()
		elif warning<=0 and bolting: _land_bolt()
		elif warning<=0 and gathering: _land_gather()
		elif warning<=0:
			if sunk:
				sunk=false
				# She never comes up inside the player.
				if absf(player_x-enemy_x)<78.0: enemy_x=player_x+78.0 if player_x<640.0 else player_x-78.0
				_effect("sink",enemy_x,0.0,-direction())
			enemy_impact=.32
			impact_heavy=heavy
			impact_face=-direction()
			_effect("enemy_swing",enemy_x,0.0,impact_face)
			if absf(player_x-enemy_x)<reach() and evade<=0:
				var damage:float=tune.damage*power
				if heavy and guard and stone>0:
					# It holds, but some of the weight still comes through.
					damage*=1.38*.42
					stamina=maxf(0,stamina-18)
					stones+=1
					_effect("stone_block",player_x,0.0,direction())
					notice="Stone holds!"
				elif heavy:
					damage*=1.38
					notice="Guard break! Evade heavy attacks."
				elif guard and (stamina>=18 or guard_time<=PERFECT):
					if guard_time<=PERFECT:
						# Good timing pays for itself, so defence can go on forever.
						damage=0
						stamina=minf(100,stamina+12)
						_effect("perfect_guard",player_x,0.0,direction())
						notice="Perfect guard!"
						_dive()
						if counter:
							enemy_hp-=14+blade*2
							_effect("counter",enemy_x,14+blade*2,direction())
							enemy_flash=.2
							notice="Perfect counter!"
					else:
						stamina-=18
						damage*=.40
						_effect("block",player_x,0.0,direction())
						notice="Blocked · time your guard later."
				else:
					notice="Hit! Read the wind-up."
				damage*=1.0-.12*(armour-1)
				hp-=damage
				if damage>0: _effect("hurt",player_x,damage,-direction())
				hit_flash=.25 if damage>0 else 0
				notice_time=1.4
			else:
				_effect("miss",player_x,0.0,direction())
				notice="Dodged! Punish the opening."
				notice_time=1.0
			if chain>0:
				# Follow-ups come fast but always as light, guardable hits.
				chain-=1
				warning_total=tune.chain
				warning=warning_total
			else:
				recovering=tune.heavy_rest if heavy else tune.rest
				timer=tune.gap
				heavy=false
				lunging=false
	else:
		timer-=pace
		var dist=absf(player_x-enemy_x)
		if dist>125 and recovering<=0:
			enemy_x=move_toward(enemy_x,player_x,pace*tune.speed)
		if timer<=0 and dist<200:
			var style:String=tune.pattern[attack_count%tune.pattern.size()]
			# After a leap across the arena, the next one in the pattern is skipped.
			if style in ["lunge","sink"] and last_leap and tune.get("steady",false):
				attack_count+=1
				style=tune.pattern[attack_count%tune.pattern.size()]
			_wind_up(style)
			attack_count+=1
		elif timer<=(-1.5 if last_leap and tune.get("steady",false) else -.45) and dist<430 and recovering<=0 and tune.lunge>0:
			# Keeping away and casting is safe only for a moment.
			_wind_up("sink" if enraged and tune.has("sink") else "bolt" if tune.has("bolt") and last_leap else "lunge")

	enemy_moving=absf(enemy_x-previous_enemy_x)>.05
	enemy_stride+=absf(enemy_x-previous_enemy_x)/22.0
