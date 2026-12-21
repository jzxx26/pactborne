extends RefCounted
## Deterministic-ish side-view combat simulation, independent of rendering.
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
var timer: float = 1.7
var warning: float = 0
var guard: bool = false
var result: int = 0
var casts: int = 0
var fire: bool
var mastery: int
var counter: bool
var blade: int
var attack_count: int = 0
var notice: String = "Watch the enemy's attack wind-up."
var notice_time: float = 3.5

func _init(p, opponent: String) -> void:
	kind = opponent
	max_hp = p.max_hp() if kind != "Training" else 100.0
	hp = p.hp if kind != "Training" else 100.0
	enemy_max = 78.0 if kind == "Training" else (210.0 if kind == "Ember Sentinel" else 100.0)
	enemy_hp = enemy_max
	fire = p.fire
	mastery = p.mastery
	counter = p.counter
	blade = p.blade

func direction() -> float:
	return 1.0 if enemy_x >= player_x else -1.0

func move_axis(axis: float, delta: float) -> void:
	if result != 0:
		return
	player_x = clampf(player_x + axis * (110.0 if guard else 255.0) * delta, 100, 1180)
	if absf(player_x - enemy_x) < 78:
		player_x = clampf(enemy_x - direction() * 78, 100, 1180)

func attack() -> void:
	if attack_cd > 0 or stamina < 12 or result != 0:
		return
	stamina -= 12
	attack_cd = 0.45
	swing = 0.28
	if absf(player_x - enemy_x) <= 155:
		enemy_hp -= 19 + blade * 4
		enemy_flash = 0.18
		notice = "Clean strike!"
	else:
		notice = "Move closer to land a strike."
	notice_time = 1.4

func dodge() -> void:
	if evade > 0 or stamina < 25 or result != 0:
		return
	stamina -= 25
	evade = 0.42
	player_x = clampf(player_x - direction() * 170, 100, 1180)
	notice = "Evade"
	notice_time = 0.8

func command() -> void:
	if spell_cd > 0 or stamina < 18 or result != 0:
		return
	spell_cd = 2.5
	stamina -= 18
	cast = 0.45
	if absf(player_x - enemy_x) <= (540 if fire else 220):
		enemy_hp -= 12 if not fire else 27 + mini(mastery, 50)
		enemy_flash = 0.24
		casts += 1 if fire else 0
		notice = "Ember command!" if fire else "Companion bite!"
	else:
		notice = "Companion is out of range."
	notice_time = 1.6

func step(delta: float) -> void:
	if result != 0:
		return
	for prop in ["attack_cd", "spell_cd", "evade", "swing", "cast", "hit_flash", "enemy_flash", "notice_time"]:
		set(prop, maxf(0, get(prop) - delta))
	stamina = minf(100, stamina + delta * (10 if guard else 23))
	if enemy_hp <= 0:
		enemy_hp = 0
		result = 1
		return
	if hp <= 0:
		hp = 0
		result = -1
		return
	if warning > 0:
		warning -= delta
		if warning <= 0:
			if absf(player_x - enemy_x) < 195 and evade <= 0:
				var damage = 22.0 if kind == "Ember Sentinel" else (10.0 if kind == "Training" else 15.0)
				if guard and stamina >= 15:
					stamina -= 15
					damage *= 0.18
					notice = "Blocked"
					if counter:
						enemy_hp -= 15
						enemy_flash = 0.2
						notice = "Perfect counter!"
				else:
					notice = "Hit! Block or evade the next attack."
				hp -= damage
				hit_flash = 0.25
				notice_time = 1.6
			else:
				notice = "Dodged!"
				notice_time = 1.0
			timer = 1.0 if kind == "Ember Sentinel" else 1.45
	else:
		timer -= delta
		var dist = absf(player_x - enemy_x)
		if dist > 128:
			enemy_x = move_toward(enemy_x, player_x, delta * (185 if kind == "Ember Sentinel" else 140))
		if timer <= 0 and dist < 205:
			warning = 0.66 if kind == "Ember Sentinel" else 0.82
			attack_count += 1
			notice = "Incoming attack!"
			notice_time = warning
