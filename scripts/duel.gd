extends RefCounted
## Timing-based side-view combat. Nox has absolutely no combat abilities until
## awakening Fire. Guard, evade, stamina and attack recovery are independent.
var kind: String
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
var attack_count: int = 0
var notice: String = "Close in. Watch for the enemy's wind-up."
var notice_time: float = 3.5

func _init(p, opponent: String) -> void:
	kind = opponent
	max_hp = p.max_hp() if kind != "Training" else 100.0
	hp = p.hp if kind != "Training" else 100.0
	enemy_max = 105.0 if kind == "Training" else (290.0 if kind == "Ember Sentinel" else 145.0)
	enemy_hp = enemy_max
	fire = p.fire
	mastery = p.mastery
	counter = p.counter
	blade = p.blade

func direction() -> float:
	return 1.0 if enemy_x >= player_x else -1.0

func move_axis(axis: float, delta: float) -> void:
	if result != 0: return
	var velocity = 240.0
	if guard: velocity = 95.0
	if attack_windup > 0 or swing>0: velocity=80.0
	player_x = clampf(player_x + axis*velocity*delta,85,1195)
	if absf(player_x-enemy_x)<78:
		player_x=clampf(enemy_x-direction()*78,85,1195)

func attack() -> void:
	if attack_cd > 0 or stamina < 16 or result != 0 or evade>0 or guard: return
	stamina -= 16
	attack_cd = .67
	attack_windup = .19
	swing = .38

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
	player_x = destination
	notice="Evade"
	notice_time=.8

func command() -> void:
	# Also enforced in the simulation, not merely the button.
	if not fire:
		notice="Nox has no combat affinity yet."
		notice_time=1.6
		return
	if spell_cd>0 or stamina<22 or result!=0 or evade>0 or guard: return
	spell_cd=3.2
	stamina-=22
	cast=.45
	if absf(player_x-enemy_x)<=480:
		enemy_hp-=23+mini(mastery,50)*.75
		enemy_flash=.24
		casts+=1
		notice="Ember command!"
	else:
		notice="Companion out of range."
	notice_time=1.6

func _land_strike() -> void:
	if absf(player_x-enemy_x)<=153:
		var damage=13.0+blade*3
		if recovering>0: damage*=1.65
		elif kind=="Thornback": damage*=.62
		elif kind=="Ember Sentinel": damage*=.55
		elif warning>0: damage*=.75
		enemy_hp-=damage
		enemy_flash=.18
		notice="Punish the opening!" if recovering>0 else ("Armored · wait for an opening" if kind!="Training" else "Clean strike!")
	else:
		notice="Strike missed. Close the distance."
	notice_time=1.0

func step(delta: float) -> void:
	if result!=0:return
	if guard:
		guard_time+=delta
		stamina=maxf(0,stamina-delta*7)
	else:
		guard_time=0
	for prop in ["attack_cd","spell_cd","evade","swing","cast","hit_flash","enemy_flash","notice_time","recovering"]:
		set(prop,maxf(0,get(prop)-delta))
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
	if warning>0:
		warning-=delta
		if warning<=0:
			var reach=225.0 if heavy else 165.0
			if absf(player_x-enemy_x)<reach and evade<=0:
				var damage=27.0 if kind=="Ember Sentinel" else (12.0 if kind=="Training" else 22.0)
				if heavy:
					damage*=1.38
					notice="Guard break! Evade heavy attacks."
				elif guard and stamina>=18:
					stamina-=18
					if guard_time<=.33:
						damage=0
						notice="Perfect guard!"
						if counter:
							enemy_hp-=14+blade*2
							enemy_flash=.2
							notice="Perfect counter!"
					else:
						damage*=.40
						notice="Blocked · time your guard later."
				else:
					notice="Hit! Read the wind-up."
				hp-=damage
				hit_flash=.25 if damage>0 else 0
				notice_time=1.4
			else:
				notice="Dodged! Punish the opening."
				notice_time=1.0
			recovering=.95 if heavy else .63
			timer=1.15 if kind=="Ember Sentinel" else 1.45
			heavy=false
	else:
		timer-=delta
		var dist=absf(player_x-enemy_x)
		if dist>125 and recovering<=0:
			enemy_x=move_toward(enemy_x,player_x,delta*(210 if kind=="Ember Sentinel" else 170))
		if timer<=0 and dist<200:
			attack_count+=1
			heavy=attack_count%3==0
			warning=1.04 if heavy else (.63 if kind=="Ember Sentinel" else .82)
			notice="HEAVY ATTACK · EVADE!" if heavy else "Incoming attack · guard or evade"
			notice_time=warning
