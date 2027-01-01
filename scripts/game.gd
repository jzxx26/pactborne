extends Node2D
const Art = preload("res://scripts/art.gd")
const BattleArt = preload("res://scripts/battle_art.gd")
const Items = preload("res://scripts/items.gd")
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
const Ground = preload("res://scripts/woodland_ground.gd")
const World = preload("res://scripts/world.gd")
const Flora = preload("res://scripts/woodland_flora.gd")
const Rig = preload("res://scripts/sprite_rig.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
const Touch = preload("res://scripts/touch_controls.gd")
const FIGHT_LIFT = 46.0
const Sound = preload("res://scripts/sound.gd")
const Quests = preload("res://scripts/quests.gd")
const QuestArt = preload("res://scripts/quest_art.gd")
const Settings = preload("res://scripts/settings.gd")
# One colour per core, shared by the minimap, its key and the guide.
const FIRE_DOT = Color("#ffb35e")
const EARTH_DOT = Color("#dc786e")
const GOLD = Color("#deb879")
const TEXT = Color("#f0e8d5")
const MINT = Color("#99c9b0")
const DIM = Color("#a0b6b2")
const RED = Color("#dc786e")
const SURFACE = Color("#14252d")
const DARK = Color("#0d1b24")
const INTRO = [
	["The Lantern Compact","Beast cores power the cities of Brackenreach. A bond with a spirit creature can change a person's fate.","Yet the most powerful bonds are freely chosen."],
	["The serpent’s debt","You spent days searching the forest for a rare herb to heal a wounded young serpent. His mother never forgot your promise.","At last, her son recovered completely."],
	["The guardian’s gift","The mother serpent entrusts you with an ancient egg found in a chamber without elemental energy. It hatches into a tiny black snake.","Your new companion deserves a name."],
	["Two souls, one fate","The assessment returns F-rank and Null Affinity. Your companion is an ordinary, powerless snake, but the absence of a natural affinity leaves its potential unknown.","You establish a pact. Together, you will earn every power."]
]
const TALK_SPEED = 62.0
var model = Progress.new()
# The conversation on screen, and which one follows the next result.
var talk_id: String = ""
var talk_lines: Array = []
var talk_line: int = 0
var talk_age: float = 0.0
var after_result: String = ""
var elder_alert: float = 0.0
# Seconds into the awakening: the cores gather, then Fire takes hold.
var awaken_age: float = 0.0
const AWAKEN_FLASH = 2.6
# When the title card takes over from the falling Sentinel.
const FINALE_CARD = 4.6
var dusk: float = 0.0
# Someone who has finished the rescue before may take the short version.
var replaying: bool = false
# Below ground `hero` walks the vault, and `surface_spot` keeps their place above.
const Vault = preload("res://scripts/vault.gd")
var vault = Vault.new()
var in_vault: bool = false
const Drowned = preload("res://scripts/drowned.gd")
const Cave = preload("res://scripts/cave.gd")
const Hall = preload("res://scripts/hall.gd")
# Which place away from the open world: "vault", "tide", "cave" or "hall".
var below: String = "vault"
var awaken_kind: String = "ember"
# What the companion is saying aloud while walking, and when it speaks next.
var bark: String = ""
var bark_time: float = 25.0
var bark_seen: Dictionary = {}
# How much storm hangs over the town, and sounds that are due a little later.
var storm: float = 0.0
var storm_flash: float = 0.0
var storm_next: float = 6.0
var due: Array = []
var surface_spot: Vector2 = Vector2.ZERO
# Vesper's flame travelling to whatever it is asked to burn.
var breath: Dictionary = {}
var gate_burn: float = 9.0
var root_burn: float = 9.0
# How far along his way the young serpent has led.
var son_walk: float = -1.0
var son_face: float = 1.0
var son_at: Vector2 = Vector2.INF
var small_moving: bool = false
# The element a tap will use, and the touch that may be choosing another.
var ready_element: String = "ember"
var element_index: int = -99
var element_from: Vector2 = Vector2.ZERO
var element_pos: Vector2 = Vector2.ZERO
var element_age: float = 0.0
const ELEMENTS = {"ember":{"action":"command","icon":"ember","label":"EMBER"},"water":{"action":"tide","icon":"tide","label":"TIDE"},"earth":{"action":"stone","icon":"stone","label":"STONE"},"lightning":{"action":"jolt","icon":"jolt","label":"JOLT"}}
var settings = Settings.new()
var sound: Sound
var previous_available: bool = false
var mode: String = "title"
var dialogue_index: int = 0
var elapsed: float = 0
var world = World.new()
var ground_layer: Ground
var flora_layer: Flora
# Presentation only: the camera eases behind the hero and leads its movement.
var view_focus: Vector2 = World.SPAWN
var dust: Array[Dictionary] = []
# On PC the stick stays hidden until someone actually touches the screen.
var touch_mode: bool = OS.has_feature("mobile")
var rebinding: String = ""
var hit_pause: float = 0.0
var fight_zoom: float = 1.0
var vignette = Woodland.vignette_texture()
var hero: Vector2 = World.SPAWN
var companion_pos: Vector2 = World.SPAWN + Vector2(-36,20)
var active_encounter: String = ""
var joy_index: int = -99
var joy_value: Vector2 = Vector2.ZERO
var joy_base: Vector2 = Vector2.ZERO
var joy_knob: Vector2 = Vector2.ZERO
var joy_start: Vector2 = Vector2.ZERO
var joy_age: float = 0.0
var safe: Rect2 = Rect2(22,22,1236,676)
# An action tapped slightly early waits here until it becomes available.
var queued_action: String = ""
var queued_time: float = 0.0
var retreat_held: float = 0.0
var bounds: Rect2 = Rect2(0,0,1280,720)
var duel
var round_kind: String = ""
var result_text: String = ""
var toast: String = ""
var toast_time: float = 0
var hits: Array = []
var holds: Dictionary = {}
var mouse_hold: String = ""
var current_site: String = ""
var player_face: float = 1
var walk_time: float = 0
var world_direction: Vector2 = Vector2.DOWN
var world_moving: bool = false
var result_elapsed: float = 0.0
var name_for_resume: bool = false
var name_edit: LineEdit
var name_error: String = ""
var name_layout: Dictionary = {}
var layout_size: Vector2 = Vector2.ZERO
var selected_core: String = "core_earth"
var treatment_kind: String = ""
var treatment_remaining: float = 0.0

# Keep all essential naming controls in a top-anchored band. In landscape
# Android IMEs may cover the bottom of the game without resizing its viewport.
# This layout also accommodates resized windows and simulated bottom insets.
static func naming_layout_for(view: Rect2, keyboard_height: float = 0.0) -> Dictionary:
	var available = maxf(0.0, view.size.y - maxf(0.0,keyboard_height))
	var compact = available < 184.0
	var left = view.get_center().x - minf(880.0,view.size.x-32.0)*.5
	var width = minf(880.0,view.size.x-32.0)
	var top = view.position.y + (6.0 if compact else 12.0)
	var row_y = top + (42.0 if compact else 56.0)
	var row_h = 48.0 if compact else 62.0
	var confirm_w = minf(192.0,width*.27)
	var back_w = minf(134.0,width*.20)
	var inset = 18.0
	return {
		"panel":Rect2(left,top,width,122.0 if compact else 172.0),
		"heading":Vector2(left+inset,top+(30.0 if compact else 36.0)),
		"back":Rect2(left+width-inset-back_w,top+5.0,back_w,32.0 if compact else 40.0),
		"field":Rect2(left+inset,row_y,width-2*inset-confirm_w-12,row_h),
		"confirm":Rect2(left+width-inset-confirm_w,row_y,confirm_w,row_h),
		"hint":Vector2(left+inset,row_y+row_h+(19.0 if compact else 32.0)),
		"art_visible":keyboard_height<=0.0 and available>=440.0,
		"compact":compact
	}

func update_name_layout() -> void:
	var keyboard_height:float=0.0
	if OS.has_feature("mobile") and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var scale_y=absf(get_viewport().get_screen_transform().get_scale().y)
		keyboard_height=float(DisplayServer.virtual_keyboard_get_height())/maxf(.001,scale_y)
	name_layout=naming_layout_for(bounds,keyboard_height)
	if is_instance_valid(name_edit):
		name_edit.position=name_layout.field.position
		name_edit.size=name_layout.field.size
		var font_size=26 if name_layout.compact else 32
		if name_edit.get_theme_font_size("font_size")!=font_size:
			name_edit.add_theme_font_size_override("font_size",font_size)

func close_name_editor() -> void:
	name_edit.release_focus()
	name_edit.hide()
	if OS.has_feature("mobile") and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		DisplayServer.virtual_keyboard_hide()

func create_name_editor() -> void:
	name_edit=LineEdit.new()
	name_edit.name="PactNameInput"
	name_edit.max_length=20
	name_edit.placeholder_text="Enter a name"
	name_edit.add_theme_font_size_override("font_size",32)
	name_edit.add_theme_color_override("font_color",TEXT)
	name_edit.add_theme_color_override("caret_color",GOLD)
	var style=StyleBoxFlat.new()
	style.bg_color=Color("#223840")
	style.border_color=GOLD
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left=20
	style.content_margin_right=20
	name_edit.add_theme_stylebox_override("normal",style)
	name_edit.add_theme_stylebox_override("focus",style)
	name_edit.position=Vector2(218,68)
	name_edit.size=Vector2(620,62)
	name_edit.text_submitted.connect(func(_value): confirm_name())
	name_edit.text_changed.connect(func(_value): name_error="")
	name_edit.hide()
	add_child(name_edit)

func open_name(which: String) -> void:
	mode="name_"+which
	name_error=""
	name_edit.text=model.player_name if which=="player" else model.beast_name
	name_edit.placeholder_text="Your name" if which=="player" else "Your companion's name"
	update_name_layout()
	name_edit.show()
	# Do not summon the mobile keyboard until the player taps the field.
	if not OS.has_feature("mobile"): name_edit.grab_focus()

func confirm_name() -> void:
	if not mode in ["name_player","name_beast"]: return
	var is_player=mode=="name_player"
	if not model.set_name("player" if is_player else "beast",name_edit.text):
		name_error="Enter a name between 1 and 20 characters."
		return
	close_name_editor()
	if name_for_resume:
		if model.beast_name.is_empty():
			open_name("beast")
		else:
			name_for_resume=false
			mode="hub"
			save_game()
	elif is_player:
		mode="intro"
		dialogue_index=0
	else:
		mode="intro"
		dialogue_index=3

func fit_caption(value:String,width:float,max_size:int) -> int:
	var size=max_size
	while size>14 and ThemeDB.fallback_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width:
		size-=1
	return size

func _ready() -> void:
	# Painted sprites are always minified here; mipmaps stop them shimmering.
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# The dev APK targets sustainable 60 Hz on mobile instead of burning
	# resources trying to redraw the whole HUD at a 120 Hz display rate.
	if OS.has_feature("mobile"): Engine.max_fps=60
	ground_layer=Ground.new()
	add_child(ground_layer)
	ground_layer.hide()
	flora_layer=Flora.new()
	add_child(flora_layer)
	flora_layer.hide()
	create_name_editor()
	update_layout()
	settings.load_from()
	sound=Sound.new()
	add_child(sound)
	sound.apply(settings)
	# Back closes the current screen; only the title screen leaves the game.
	get_tree().quit_on_go_back=false
	model.load_save()
	previous_available=Progress.has_previous()
	if not model.location.is_empty():
		hero = Vector2(float(model.location.get("x",World.SPAWN.x)),float(model.location.get("y",World.SPAWN.y))).clamp(Vector2(42,42),World.SIZE-Vector2(42,42))
	hero = world.free_spot(hero)
	companion_pos = hero + Vector2(-36,20)
	settle_view()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	update_layout()
	elapsed += delta
	if model.played>=0.0 and mode in ["hub","vault","talk","fight","result","awakening","arena","mentor","lab","heal","forge","terminal","inventory","guide"]: model.played += minf(delta,.25)
	toast_time = maxf(0, toast_time - delta)
	advance_storm(delta)
	sound.scene(mode,hero.x,delta,.62 if in_hall() and mode in ["hub","vault","talk","awakening"] else .34 if in_hall() else .55*smoothstep(.4,1.0,storm) if mode in ["hub","talk"] and not in_vault else 0.0)
	gate_burn += delta
	root_burn += delta
	if element_index!=-99: element_age += delta
	advance_barks(delta)
	if not breath.is_empty():
		breath.age += delta
		if breath.age>.7: breath = {}
	dusk = move_toward(dusk,Quests.DUSK.get(model.prologue,0.0),delta*.5)
	refresh_quest()
	if mode == "hub":
		world.step(delta)
		var axis = Vector2(_axis("right","left"),_axis("down","up"))
		if axis.length() > 1: axis = axis.normalized()
		if joy_value.length() > .01: axis = joy_value
		joy_age+=delta
		advance_explorer(axis,delta)
		advance_son(delta)
		collect_nearby()
		advance_elder(delta)
	elif mode == "vault":
		vault.marks = model.marks
		if below in ["cave","hall"]:
			vault.hero_at = hero
			vault.scene = ""
		var event: String = vault.step(delta)
		if below=="hall": hall_event(event)
		match event:
			"out":
				sound.play("dodge",.6)
				notify("The draught snuffs a flame out. Try starting somewhere else.")
			"back": companion_pos = vault.snake if vault.snake.distance_to(hero)<760.0 else hero+Vector2(-36,20)
			"lift": sound.play("slab",1.25)
			"drop": sound.play("slab",.95)
		var axis = Vector2(_axis("right","left"),_axis("down","up"))
		if axis.length() > 1: axis = axis.normalized()
		if joy_value.length() > .01: axis = joy_value
		joy_age+=delta
		if steering(): advance_small(axis,delta)
		else: advance_explorer(axis,delta)
		var waiting: String = vault.ambush(hero)
		if not waiting.is_empty(): start_talk(waiting)
	elif mode == "awakening":
		var before = awaken_age
		awaken_age += delta
		if before<AWAKEN_FLASH and awaken_age>=AWAKEN_FLASH:
			sound.play("awaken",1.0,0.0)
			sound.play({"water":"tide_hit","earth":"quake","lightning":"bolt"}.get(awaken_kind,"fire_cast"),.8,0.0)
	elif mode == "talk":
		if in_vault:
			vault.marks = model.marks
			if below in ["cave","hall"]:
				vault.hero_at = hero
				var line_before: int = vault.scene_line if vault.scene==talk_id else -1
				vault.scene = talk_id
				vault.scene_line = talk_line
				if talk_line!=line_before:
					if below=="cave": cave_cue(talk_id,talk_line)
					else: hall_cue(talk_id,talk_line)
				var focus: Vector2 = vault.focus()
				if focus!=Vector2.INF: view_focus = view_focus.lerp(focus,1.0-exp(-2.2*minf(delta,.15)))
			var event: String = vault.step(delta)
			if event in ["thunder","gate"]: hall_event(event)
			# Lift the view so the waking map is on screen.
			if talk_id=="map": view_focus = view_focus.lerp(Vector2(810,400),1.0-exp(-1.8*minf(delta,.15)))
			elif talk_id=="grey": view_focus = view_focus.lerp(Vector2(970,400),1.0-exp(-1.8*minf(delta,.15)))
		world.step(delta)
		talk_age += delta
	elif mode == "fight" and duel != null:
		fight_zoom=lerpf(fight_zoom,fight_zoom_goal(),1.0-exp(-3.0*minf(delta,.15)))
		duel.guard = _held("guard")
		var axis = _axis("right","left")
		# Only sideways intent matters here, so a loose diagonal still runs.
		if absf(joy_value.x)>.12: axis = clampf(joy_value.x*1.35,-1.0,1.0)
		advance_retreat(delta)
		if hit_pause>0.0:
			hit_pause-=delta
		else:
			advance_queue(delta)
			var newest=duel.effects.back() if not duel.effects.is_empty() else null
			duel.move_axis(axis, minf(delta,.065))
			duel.step(minf(delta,.065))
			if not duel.effects.is_empty() and duel.effects.back()!=newest:
				for event in duel.effects:
					if event.age==0.0: hit_pause=maxf(hit_pause,BattleArt.hit_stop(event.kind))
			sound.listen(duel)
		if duel.result != 0:
			finish_duel(duel.result == 1)
	elif mode=="heal" and not treatment_kind.is_empty():
		treatment_remaining=maxf(0,treatment_remaining-delta)
		if treatment_remaining<=0:
			if model.treat(treatment_kind):
				save_game()
				notify("Health restored. All injuries treated.")
				sound.play("heal")
			treatment_kind=""
	elif mode=="result" and duel!=null:
		var before=result_elapsed
		result_elapsed+=delta
		duel.advance_result_visuals(minf(delta,.065))
		if is_finale():
			# The camera leans in on the beast, then lets the light out.
			fight_zoom=lerpf(fight_zoom,1.42 if result_elapsed<BattleArt.BURST else 1.12,1.0-exp(-2.6*minf(delta,.15)))
			for cue in [[.05,"roar",.62],[1.0,"growl",.55],[BattleArt.BURST,"slam",.6],[BattleArt.BURST,"fire_hit",.6],[BattleArt.BURST+.05,"awaken",.8],[FINALE_CARD,"victory",.9]]:
				if before<cue[0] and result_elapsed>=cue[0]: sound.play(cue[1],cue[2],0.0)
	queue_redraw()

func advance_explorer(axis:Vector2,delta:float) -> void:
	var previous=hero
	if axis.length_squared()>.0001:
		hero=area().advance_walk(hero,axis.limit_length(1.0),delta)
		var traveled=hero-previous
		world_direction=Woodland.walk_direction(world_direction,traveled if traveled.length_squared()>.0001 else axis)
		if absf(world_direction.x)>.1: player_face=world_direction.x
	var distance=previous.distance_to(hero)
	world_moving=distance>.01
	if world_moving:
		var step=floori(walk_time*Woodland.STRIDES*2.0)
		walk_time=Woodland.advance_gait(walk_time,distance)
		if floori(walk_time*Woodland.STRIDES*2.0)!=step:
			dust.append({"at":hero-world_direction*6.0,"age":0.0})
			sound.step_on(area().surface(hero))
	for i in range(dust.size()-1,-1,-1):
		dust[i].age+=delta
		if dust[i].age>=.5: dust.remove_at(i)
	var lead=hero+(axis.limit_length(1.0)*58.0 if world_moving else Vector2.ZERO)
	view_focus=hero if view_focus.distance_to(hero)>420.0 else view_focus.lerp(lead,1.0-exp(-4.5*minf(delta,.15)))
	var follow=hero+Vector2(-player_face*38,19)
	# Exponential smoothing is independent of render frame rate.
	companion_pos=companion_pos.lerp(follow,1.0-exp(-5.0*minf(delta,.15)))

func refresh_quest() -> void:
	var step = model.story_step()
	var usable = Quests.places(step,model.marks)
	# Once opened, the steps stay open.
	if step!="gate" and step!="vault" and model.marks.get("v_gate",false)==true and not model.in_prologue(): usable.append_array(Quests.places("gate",model.marks))
	if step!="hill" and step!="cave" and model.marks.get("e_roots",false)==true: usable.append_array(Quests.places("cave",model.marks))
	if step!="sluice" and step!="drown" and model.marks.get("t_gate",false)==true and not model.in_prologue(): usable.append_array(Quests.places("sluice",model.marks))
	world.quest = {"step":model.prologue,"marks":model.marks,"places":usable,"burn":gate_burn,
		"drain":model.tide!="call" and model.ruin==Quests.COMPLETE,"elder":Quests.elder(world.clock),"alert":elder_alert,"talk":talk_id,"line":talk_line,"roots":root_burn,
		"school":model.roots==Quests.COMPLETE and model.earth and model.bell!="term","yard":yard_phase()}
	if model.has_companion() and not model.in_prologue():
		for place in Quests.academy(step,model.marks,world.quest.school,yard_phase()=="over"):
			place.desc = place.desc.format({"beast":model.display_beast()})
			usable.append(place)
	son_at = Vector2.INF
	if step=="scratch": son_at = Quests.LEAD[0]+Vector2(-112,-6)
	elif step=="hill": son_at = Quests.lead_at(maxf(0.0,son_walk))
	elif talk_id=="outside": son_at = Quests.CAVE+Vector2(62,22)
	if son_at!=Vector2.INF:
		world.quest["son"] = son_at
		world.quest["son_face"] = son_face if step=="hill" else signf(hero.x-son_at.x+.1)

## Who is standing in the academy yard at this point in the story.
func yard_phase() -> String:
	if model.roots!=Quests.COMPLETE or not model.earth or model.in_prologue(): return ""
	return {"term":"","yard":"pairs","trial":"trial","marks":"results",Quests.COMPLETE:"over"}.get(model.bell,"open")

func in_hall() -> bool:
	return in_vault and below=="hall" or round_kind in ["Trial Construct","Steeple Ram","Wound Construct","The Proctor"] and mode in ["fight","result"]

## Cloud before the trial, rain during it, and less of it afterwards.
func advance_storm(delta: float) -> void:
	var goal: float = {"yard":.38,"trial":1.0,"marks":1.0,"dry":.72}.get(model.bell,0.0) if model.in_bell() else 0.0
	storm = move_toward(storm,goal,delta*(.5 if mode in ["hub","talk"] else 4.0))
	storm_flash = maxf(0.0,storm_flash-delta*2.0)
	if storm>.6 and not in_vault and mode in ["hub","talk"]:
		storm_next -= delta
		if storm_next<=0.0:
			storm_next = randf_range(7.0,14.0)
			storm_flash = 1.0
			due.append([randf_range(.3,1.1),"thunder",randf_range(.85,1.1)])
	for i in range(due.size()-1,-1,-1):
		due[i][0] -= delta
		if due[i][0]<=0.0:
			sound.play(due[i][1],due[i][2],0.0)
			due.remove_at(i)

## He keeps a little ahead, and waits when the player falls behind.
func advance_son(delta: float) -> void:
	if model.story_step()!="hill":
		son_walk = -1.0
		return
	var goal = minf(Quests.lead_near(hero)+165.0,Quests.lead_length())
	if son_walk<0.0: son_walk = 0.0 if hero.distance_to(Quests.LEAD[0])<300.0 else goal
	var before = Quests.lead_at(son_walk)
	son_walk = move_toward(son_walk,maxf(son_walk,goal),delta*330.0)
	var moved = Quests.lead_at(son_walk).x-before.x
	if absf(moved)>.2: son_face = signf(moved)
	elif goal<=son_walk and absf(hero.x-before.x)>30.0: son_face = signf(hero.x-before.x)

func steering() -> bool:
	return in_vault and below=="cave" and vault.steer

## Small Vesper goes where the stick says, and the player stays where they are.
func advance_small(axis: Vector2, delta: float) -> void:
	var before = vault.snake
	vault.advance_snake(axis.limit_length(1.0),delta)
	small_moving = vault.snake.distance_to(before)>.05
	world_moving = false
	if absf(axis.x)>.15: player_face = signf(axis.x)
	companion_pos = vault.snake
	var middle = vault.snake.lerp(hero,.22) if vault.snake.distance_to(hero)<900.0 else vault.snake
	view_focus = view_focus.lerp(middle,1.0-exp(-4.5*minf(delta,.15)))

func toggle_small() -> void:
	if not in_vault or below!="cave" or mode!="vault" or model.marks.get("e_quiet",false)!=true: return
	reset_joy()
	if vault.steer:
		vault.drop_reins()
		companion_pos = vault.snake
		sound.play("dodge",1.3)
	else:
		vault.take_reins(companion_pos,hero)
		companion_pos = vault.snake
		sound.play("dodge",1.7)

func cave_cue(id: String, line: int) -> void:
	match [id,line]:
		["wedge",4]:
			sound.play("slab")
			vault.tremble = .4
		["roof",0]: sound.play("slab",.9)
		["bit",5]: sound.play("glass")
		["give",8]:
			sound.play("quake",1.15)
			vault.tremble = 1.4
		["roof",3]: sound.play("awaken",.7,0.0)
		["roof",7]:
			sound.play("quake",.85)
			vault.tremble = 2.0
		["facing",3]:
			sound.play("quake",.9)
			vault.tremble = 1.2

func hall_cue(id: String, line: int) -> void:
	match [id,line]:
		["arch",0]: sound.play("ring",1.0,0.0)
		["arch",3]:
			for i in range(3): due.append([.05+i*.62,"ring",1.0])
			due.append([.5,"thunder",1.15])
			vault.flash = 1.0
		["arch",7]: sound.play("creak",.8)
		["alone",1]: sound.play("slab",1.1)
		["vane",3]: sound.play("flap")
		["goat",3]: sound.play("growl",.62)
		["seen",0]: sound.play("growl",.8)
		["doors",0]: sound.play("toll",.7,0.0)
		["doors",1]: sound.play("slam",.8)
		["humming",0]: sound.play("defeat",1.5,0.0)
		["count",3],["count",4],["count",5],["count",7],["pass",1]: sound.play("toll",1.0,0.0)
		["pass",5]: sound.play("pickup",.8)

## What the hall itself has just done.
func hall_event(event: String) -> void:
	match event:
		"thunder": due.append([.25,"thunder",randf_range(.9,1.15)])
		"gate": sound.play("slab",1.2)
		"span": sound.play("wheel",1.1)
		"empty": notify("The jar empties. They both have to hold at once.")
		"plates":
			if model.bell_mark("b_plates"):
				sound.play("perfect",.7)
				save_game()
				notify("Both plates sink, and the gate goes up.")
		"jar0","jar1":
			sound.play("heal",1.3)
			if vault.jars[0]>0.0 and vault.jars[1]>0.0 and model.bell_mark("b_gate"):
				sound.play("awaken",1.2,0.0)
				save_game()
				notify("Both jars hold. The north gate goes up.")
		"short":
			if model.bell_mark("b_short"):
				save_game()
				notify("The south gate goes up. That's the short way back.")
			else: notify("That way is already open.")
		"east":
			if model.bell_mark("b_pell"):
				save_game()
				start_talk("pell")

## Being seen fills a short alarm; the fight starts when it is full.
func advance_elder(delta: float) -> void:
	if model.prologue!="bloom" or model.marks.get("elder",false)==true:
		elder_alert = 0.0
		return
	var seen = Quests.sees(Quests.elder(world.clock),hero)
	var before = elder_alert
	elder_alert = clampf(elder_alert+(delta/Quests.NOTICE if seen else -delta/1.6),0.0,1.0)
	if seen and before<=0.0: sound.play("growl",.8)
	if elder_alert>=1.0:
		elder_alert = 0.0
		notify("The guardian of the glade has seen you!")
		start_duel("Elder Thornback","q_elder")

func start_talk(id: String) -> void:
	reset_joy()
	talk_id = id
	talk_lines = Quests.talk(id,model.display_player(),model.display_beast(),model.marks)
	# Every chat with Tova ends where the player can say how things stand.
	if id.begins_with("tova"): talk_lines.append(Quests.tova_choice(model.marks.get("b_close",false)==true))
	talk_line = 0
	talk_age = 0.0
	mode = "talk"
	refresh_quest()
	if id=="results":
		for i in range(5): due.append([.2+i*.55,"ring",1.0])

func talk_text() -> String:
	var line = talk_lines[talk_line]
	return "" if line[0]=="choice" else line[2] if line[0]=="day" else line[1]

func talk_next() -> void:
	if mode!="talk" or talk_lines[talk_line][0]=="choice": return
	# The first tap finishes the sentence, the second moves on.
	if talk_age*TALK_SPEED<talk_text().length():
		talk_age = 999.0
		return
	talk_step()

func talk_step() -> void:
	talk_line += 1
	talk_age = 0.0
	if talk_line>=talk_lines.size():
		talk_line = 0
		finish_talk()
	elif talk_lines[talk_line][0]=="day": sound.play("heal",.8,0.0)

func talk_choose(index: int) -> void:
	if mode!="talk" or talk_lines[talk_line][0]!="choice" or index<0 or index>=talk_lines[talk_line][1].size(): return
	var pick = talk_lines[talk_line][1][index]
	model.marks[pick[1]] = true
	talk_lines[talk_line] = [pick[2],pick[3]]
	talk_age = 0.0

## Jump past the reading, but never past a decision.
func talk_skip() -> void:
	if mode!="talk": return
	while talk_line<talk_lines.size() and talk_lines[talk_line][0]!="choice": talk_line += 1
	talk_age = 0.0
	if talk_line>=talk_lines.size():
		talk_line = 0
		finish_talk()

func finish_talk() -> void:
	var id = talk_id
	talk_id = ""
	mode = "hub"
	match id:
		"arrive":
			model.complete("arrive")
			# Someone who trained before being told to has already passed.
			if model.complete("spar"):
				save_game()
				start_talk("sent")
				return
		"cry":
			save_game()
			start_duel("Thornback","q_guard")
			return
		"found": model.complete("patrol")
		"heal":
			model.complete("heal")
			save_game()
			resume_hatching()
			return
		"burned":
			model.complete_ruin("gate")
			save_game()
			return
		"tell","debrief":
			model.complete_ruin(id)
			save_game()
			if id=="debrief": notify("The river is next. That story is still being written.")
			return
		"hollow":
			mode = "vault"
			start_duel("Hollow Thornback","v_hollow")
			return
		"enter","mural1","mural2","camp","waking","map":
			mode = "vault"
			save_game()
			if id=="waking" and model.hp>=20: start_duel("Vault Sentry","v_sentry")
			return
		"call","ashore":
			model.complete_tide(id)
			save_game()
			if id=="ashore": notify("%s will talk to you now, whether you ask or not." % model.display_beast())
			return
		"open_drain":
			model.complete_tide("sluice")
			save_game()
			return
		"enter_tide":
			mode = "vault"
			return
		"basin":
			mode = "vault"
			if model.awaken_water():
				save_game()
				mode = "awakening"
				awaken_kind = "water"
				awaken_age = 0.0
				sound.play("tide_cast",.7,0.0)
			return
		"words":
			mode = "vault"
			model.marks["t_words"] = true
			save_game()
			start_duel("Tide Warden","t_warden")
			return
		"grey":
			mode = "vault"
			if model.tide_mark("t_stranger"): model.complete_tide("drown")
			save_game()
			return
		"term","line","yard","results","dry":
			model.complete_bell("marks" if id=="results" else id)
			save_game()
			if id=="yard": notify("Tova is waiting for you at the hall doors.")
			if id=="dry": notify("The story rests here for now. Tova is usually on the bench by the fountain.")
			return
		"enter_hall","vane","alone","seen","humming","pell":
			mode = "vault"
			var flag: String = {"enter_hall":"b_in","humming":"b_hum"}.get(id,"b_"+id)
			if model.bell_mark(flag) and id=="humming": notify("%s learned Spark. Use the copper post to send it along the floor." % model.display_beast())
			save_game()
			return
		"arch","goat","count":
			mode = "vault"
			model.bell_mark({"arch":"b_arch","goat":"b_goat","count":"b_faced"}[id])
			save_game()
			var foe = {"arch":["Trial Construct","b_trial"],"goat":["Steeple Ram","b_ram"],"count":["The Proctor","b_proctor"]}[id]
			tide_fight(foe[0],foe[1])
			return
		"doors":
			mode = "vault"
			if model.awaken_lightning():
				save_game()
				mode = "awakening"
				awaken_kind = "lightning"
				awaken_age = 0.0
				sound.play("gather",.8,0.0)
			return
		"pass":
			model.bell_mark("b_pass")
			model.complete_bell("trial")
			surface_spot = Quests.YARD+Vector2(0,26)
			leave_vault()
			world_direction = Vector2.UP
			save_game()
			start_talk("results")
			return
		"tova0","tova1","tova2","tova3","tova4":
			if model.marks.get("b_love",false)==true: model.marks["b_close"] = true
			elif model.marks.get("b_friend",false)==true: model.marks["b_close"] = false
			for key in ["b_love","b_friend","b_later","b_stay"]: model.marks.erase(key)
			model.marks["b_chat"] = (int(id.right(1))+1)%Quests.TOVA_CHATS
			save_game()
			return
		"osric0","osric1","osric2","pell0","pell1","pell2": return
		"scratch","lamp":
			model.complete_roots(id)
			save_game()
			if id=="lamp": notify("The story rests here for now. %s has more to say, all over town." % model.display_beast())
			return
		"root_stone":
			if model.roots_mark("e_roots"):
				breathe_at(Quests.CAVE-Vector2(0,60))
				root_burn = 0.0
				sound.play("fire_hit",.8)
				model.complete_roots("hill")
			save_game()
			return
		"enter_cave","holding","quiet","wedge","left","gate":
			mode = "vault"
			finish_cave_talk(id)
			save_game()
			return
		"offer":
			mode = "vault"
			if model.awaken_earth():
				save_game()
				mode = "awakening"
				awaken_kind = "earth"
				awaken_age = 0.0
				sound.play("slab",.7,0.0)
			return
		"facing":
			mode = "vault"
			model.roots_mark("e_faced")
			save_game()
			tide_fight("Hollow Warden","e_warden")
			return
		"bit":
			mode = "vault"
			model.roots_mark("e_bit")
			companion_pos = Cave.LAMP_FELL+Vector2(30,24)
			save_game()
			return
		"give":
			# Back to the middle of the cave, where the roof is coming down.
			mode = "vault"
			hero = Cave.COLUMN+Vector2(210,120)
			companion_pos = Cave.COLUMN+Vector2(120,96)
			world_direction = Vector2.LEFT
			settle_view()
			start_talk("roof")
			return
		"roof":
			model.roots_mark("e_rest")
			surface_spot = Quests.CAVE+Vector2(-20,34)
			leave_vault()
			companion_pos = hero+Vector2(-70,14)
			save_game()
			start_talk("outside")
			return
		"outside":
			model.complete_roots("cave")
			save_game()
			return
		"theory":
			mode = "lab"
			return
		"trial":
			# The cores are spent only once the scene has been seen through.
			mode = "lab"
			if model.awaken():
				save_game()
				mode = "awakening"
				awaken_kind = "ember"
				awaken_age = 0.0
				sound.play("heal",.7,0.0)
			return
		"ember":
			save_game()
			notify("%s learned Ember. Practise it in training or in the Wilds." % model.display_beast())
			return
		"assess":
			model.complete("assess")
			notify("The prologue is complete. Everything in Brackenreach is open to you.")
		_: model.complete(id)
	save_game()

func finish_cave_talk(id: String) -> void:
	match id:
		"enter_cave": model.marks["e_seen"] = true
		"holding": model.roots_mark("e_met")
		"wedge":
			model.roots_mark("e_slab")
		"quiet":
			if model.roots_mark("e_quiet"): notify("%s can be Small now. Tap SMALL to go where you can't." % model.display_beast() if touch_mode else "%s can be Small now. Press %s to go where you can't." % [model.display_beast(),settings.bindings.label("command")])
		"left":
			if model.roots_mark("e_stone"): sound.play("slab",1.1)

func resume_hatching() -> void:
	mode = "intro"
	dialogue_index = 2

func interact_quest(place: Dictionary) -> void:
	match place.id:
		"q_notice":
			notify("\"Closed for the long recess. The bell will say when.\"")
			return
		"q_yard":
			start_talk(Quests.find(model.bell).talk)
			return
		"q_hall":
			var fresh: bool = model.marks.get("b_in",false)!=true
			enter_vault("hall")
			if fresh: start_talk("enter_hall")
			return
		"q_tova":
			start_talk("tova%d" % (int(model.marks.get("b_chat",0))%Quests.TOVA_CHATS))
			return
		"q_osric","q_pell":
			# One line each time, going round.
			bark_seen[place.id] = (int(bark_seen.get(place.id,-1))+1)%3
			start_talk(place.id.trim_prefix("q_")+str(bark_seen[place.id]))
			return
	if place.id=="q_cave":
		if model.marks.get("e_roots",false)!=true: start_talk("root_stone")
		elif model.roots=="cave" and model.marks.get("e_rest",false)==true: start_talk("outside")
		else:
			var fresh: bool = model.marks.get("e_seen",false)!=true
			enter_vault("cave")
			if fresh: start_talk("enter_cave")
		return
	if place.id=="q_sluice":
		if model.tide_mark("t_gate"):
			sound.play("wheel",.7)
			save_game()
			start_talk("open_drain")
		elif model.marks.get("t_gate",false)==true:
			var fresh: bool = model.marks.get("t_seen",false)!=true
			model.marks["t_seen"] = true
			enter_vault("tide")
			if fresh: start_talk("enter_tide")
		return
	if place.id=="q_gate":
		if model.vault_mark("v_gate"):
			breathe_at(place.at-Vector2(0,60))
			gate_burn = 0.0
			sound.play("fire_hit",.8)
			save_game()
			start_talk("burned")
		elif model.marks.get("v_gate",false)==true:
			var first: bool = model.marks.get("v_thorn1",false)!=true
			enter_vault()
			if first: start_talk("enter")
		return
	if place.id=="q_hollow":
		if model.prologue!="patrol": start_talk(Quests.find(model.prologue).talk)
		elif model.marks.get("guarded",false)==true: start_talk("found")
		elif model.hp<20: notify("Too injured to help. Visit the infirmary first.")
		else: start_talk("cry")
	elif place.id.begins_with("q_moss"):
		if model.gather_moss(int(place.id.trim_prefix("q_moss"))):
			sound.play("pickup")
			if model.complete("moss"): notify("That's enough moonmoss. The young serpent is waiting.")
			else: notify("Gathered moonmoss (%d/3)." % Quests.moss_count(model.marks))
			save_game()
	elif place.id=="q_bloom":
		if model.take_bloom():
			sound.play("pickup",.8)
			save_game()
			start_talk("bloom")
	else:
		if model.light_stone(place.id.trim_prefix("q_")):
			sound.play("fire_cast",1.25)
			if model.complete("stones"):
				save_game()
				start_talk("lit")
				return
			notify("%s wakes, and stays lit." % place.name)
		else:
			sound.play("back",.6)
			notify("%s flickers and goes dark. The order was wrong." % place.name)
		save_game()

## Where the current step wants the player, or INF when it is a riddle.
func quest_target() -> Vector2:
	if in_vault: return Vector2.INF
	var step = Quests.find(model.story_step())
	if step.is_empty() or model.prologue=="stones": return Vector2.INF
	for site in World.SITES:
		if site.id==step.get("site",""): return site.at
	var best = Vector2.INF
	for place in Quests.places(model.story_step(),model.marks):
		if best==Vector2.INF or hero.distance_to(place.at)<hero.distance_to(best): best = place.at
	return best

func is_finale() -> bool:
	return mode=="result" and duel!=null and duel.result==1 and round_kind=="Ember Sentinel"

## The first tap moves on to the card; the card's button leaves.
func hurry_finale() -> void:
	if is_finale() and result_elapsed>.6 and result_elapsed<FINALE_CARD: result_elapsed=FINALE_CARD-.001

func fight_zoom_goal() -> float:
	return clampf(960.0/(absf(duel.visual_player_x()-duel.enemy_x)+520.0),1.0,1.42)

func area():
	return vault if in_vault else world

func enter_vault(place: String = "vault") -> void:
	surface_spot = hero
	in_vault = true
	below = place
	vault = Drowned.new() if place=="tide" else Cave.new() if place=="cave" else Hall.new() if place=="hall" else Vault.new()
	vault.marks = model.marks
	vault.refresh()
	hero = vault.entry()
	companion_pos = hero+Vector2(-36,20)
	world_direction = Vector2.UP
	settle_view()
	reset_joy()
	mode = "vault"
	save_game()

func leave_vault() -> void:
	in_vault = false
	small_moving = false
	hero = surface_spot
	companion_pos = hero+Vector2(-36,20)
	world_direction = Vector2.DOWN
	settle_view()
	reset_joy()
	mode = "hub"

func breathe_at(at: Vector2) -> void:
	breath = {"to":at,"age":0.0}
	sound.play("fire_cast",1.1)

func tide_fight(kind: String, mark: String) -> void:
	if model.hp<20: notify("Too injured for this fight. Rest at the infirmary first.")
	else: start_duel(kind,mark)

func interact_tide(id: String) -> void:
	if id.begins_with("wheel"):
		if vault.moving(): return
		model.marks["t_high"] = not vault.high()
		sound.play("wheel")
		sound.play("tide_cast",.6)
		save_game()
		notify("The water rises. The rafts are floating." if vault.high() else "The water drains away. The low paths are open.")
	elif id.begins_with("seal"):
		if model.tide_mark("t_seal1" if id=="seal0" else "t_seal2"):
			sound.play("heal",.8)
			save_game()
			if vault.seals()==2:
				sound.play("wheel",.6)
				notify("Both seals are awake. A heavy gate opens to the north.")
			else: notify("The seal wakes. One more to find.")
	elif id=="chest":
		if model.tide_mark("t_chest"):
			sound.play("coins")
			save_game()
			notify("Found 2 Water cores and 40 coins.")
	elif id=="husk": tide_fight("Drowned Husk","t_husk")
	elif id=="stalker": tide_fight("Silt Stalker","t_stalker")
	elif id=="pool":
		if vault.seals()==2: start_talk("basin")
	elif id=="warden":
		if model.marks.get("t_words",false)!=true: start_talk("words")
		else: tide_fight("Tide Warden","t_warden")

func interact_cave(id: String) -> void:
	match id:
		"slab": start_talk("wedge")
		"rootbound": tide_fight("Rootbound Thornback","e_root")
		"stoneback": tide_fight("Stoneback","e_stoneback")
		"coil": tide_fight("Stone Coil","e_coil")
		"warden": tide_fight("Hollow Warden","e_warden")
		"give": start_talk("give")
		"loose": start_talk("left")
		"chest":
			if model.roots_mark("e_chest"):
				sound.play("coins")
				save_game()
				notify("Found 3 Earth cores, 2 Fire cores and 40 coins.")
		"fetch":
			if model.roots_mark("e_fetch"):
				sound.play("coins")
				save_game()
				notify("%s drags out an old purse: 25 coins and 2 herbs." % model.display_beast())
		"nook_wedge":
			if model.roots_mark("e_nook"):
				sound.play("slab")
				vault.tremble = .5
				save_game()
				notify("The slab leans over and lies down. The way east is open.")
		"gate_wedge":
			if model.roots_mark("e_wedge"):
				sound.play("slab",.8)
				sound.play("slam",.8)
				vault.tremble = 1.0
				vault.drop_reins()
				vault.away = false
				companion_pos = vault.snake
				save_game()
				start_talk("gate")

func interact_hall(id: String) -> void:
	if id.begins_with("ask"):
		vault.ask(int(id.right(1)))
		sound.play("tap",1.2)
		notify("Tova goes to stand on it.")
	elif id.begins_with("turn"):
		vault.turn(int(id.right(1)))
		sound.play("switch")
	match id:
		"call":
			vault.spin = not vault.spin
			sound.play("flap")
		"construct": tide_fight("Trial Construct","b_trial")
		"ram": tide_fight("Steeple Ram","b_ram")
		"wound": tide_fight("Wound Construct","b_wound")
		"proctor": tide_fight("The Proctor","b_proctor")
		"post","east_post":
			if vault.send_spark(vault.route() if id=="post" else Hall.east_route()):
				companion_pos = companion_pos.lerp((Hall.POST if id=="post" else Hall.EAST_POST)+Vector2(-34,20),.6)
				sound.play("spark")
		"pell": notify("Pell, through the bars: \"We're all right! Doorstop's got it!\"")
		"stair": notify("A chain, a brass lock and a card: \"For the end of the year.\"")
		"chest":
			if model.bell_mark("b_chest"):
				sound.play("coins")
				save_game()
				notify("Found 2 Lightning cores, 1 Fire core and 50 coins.")

## Now and then the companion says whatever is on its mind.
func advance_barks(delta: float) -> void:
	# Earth is heavy. Until it can be held, there is no voice at all.
	if model.silent(): bark = ""
	if not model.water or model.in_tide() or model.silent() or not mode in ["hub","vault"] or toast_time>0.0: return
	bark_time -= delta
	if bark_time>0.0: return
	if not bark.is_empty():
		bark = ""
		bark_time = randf_range(32.0,60.0)
		return
	var where = below if in_vault else "town" if hero.x<1260 else "wilds"
	var list = Quests.barks(where,model.marks)
	# Every line of a place is heard once before any repeats.
	var index = int(bark_seen.get(where,randi()%list.size()))%list.size()
	bark_seen[where] = (index+1)%list.size()
	bark = list[index]
	bark_time = 2.2+bark.length()*.065

func interact_vault(place: Dictionary) -> void:
	var id: String = place.id
	if id=="exit":
		leave_vault()
		return
	if below=="tide":
		interact_tide(id)
		return
	if below=="cave":
		interact_cave(id)
		return
	if below=="hall":
		interact_hall(id)
		return
	if id=="exit": leave_vault()
	elif id in ["mural1","mural2"]: start_talk(id)
	elif id=="camp":
		if model.vault_mark("v_camp"): start_talk("camp")
		else: notify("Nothing here you haven't already seen.")
	elif id.begins_with("thorn"):
		if model.vault_mark("v_"+id):
			breathe_at(place.at)
			vault.burns["v_"+id] = 0.0
			save_game()
	elif id.begins_with("brazier"):
		if vault.light_brazier(int(id.trim_prefix("brazier"))):
			breathe_at(place.at-Vector2(0,60))
			if vault.all_lit() and model.vault_mark("v_lit"):
				save_game()
				start_talk("waking")
	elif id=="chest":
		if model.vault_mark("v_chest"):
			sound.play("coins")
			save_game()
			notify("Found 2 Fire cores and 40 coins.")
	elif id=="watcher":
		if model.hp<20: notify("Too injured for this fight. Rest at the infirmary first.")
		else: start_duel("Stone Watcher","v_watch")
	elif id=="sentry":
		if model.hp<20: notify("Too injured for this fight. Rest at the infirmary first.")
		else: start_duel("Vault Sentry","v_sentry")
	elif id=="basin":
		if model.vault_mark("v_map"):
			breathe_at(place.at-Vector2(0,60))
			model.complete_ruin("vault")
			save_game()
			start_talk("map")

func settle_view() -> void:
	view_focus=hero

func camera_origin() -> Vector2:
	return area().camera(view_focus,bounds.size)

func update_layout() -> void:
	var size = get_viewport_rect().size
	if size!=layout_size:
		layout_size=size
		var offset=(size-Vector2(1280,720))*.5
		position=offset
		bounds=Rect2(-offset,size)
		safe=Touch.safe_rect(bounds,Vector2.ZERO,Rect2())
		if OS.has_feature("mobile"):
			safe=Touch.safe_rect(bounds,Vector2(DisplayServer.window_get_size()),Rect2(DisplayServer.get_display_safe_area()))
	if mode in ["name_player","name_beast"]:
		update_name_layout()

func joy_center() -> Vector2:
	return Touch.stick_rest(safe,settings.stick_size,settings.left_handed)

func stick_radius() -> float:
	return Touch.STICK_RADIUS*settings.stick_size

func thumb_spots() -> Dictionary:
	return Touch.cluster(safe,settings.button_size,settings.left_handed)

func _axis(positive: String, negative: String) -> float:
	return float(int(_held(positive))-int(_held(negative)))

func _held(action: String) -> bool:
	return action in holds.values() or mouse_hold==action or (rebinding.is_empty() and mode in ["hub","vault","fight"] and settings.bindings.held(action))

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		touch_mode = true
		if event.pressed:
			_press_at(to_local(event.position), event.index)
		else:
			if event.index==element_index: element_pos = to_local(event.position)
			_release(event.index)
	elif event is InputEventScreenDrag:
		if event.index == joy_index: drag_joy(to_local(event.position))
		elif event.index==element_index: element_pos = to_local(event.position)
	elif event is InputEventMouseMotion:
		if joy_index == -1: drag_joy(to_local(event.position))
		elif element_index==-1: element_pos = to_local(event.position)
	elif event is InputEventMouseButton and event.device != -1:
		if not OS.has_feature("mobile"): touch_mode = false
		if event.button_index != MOUSE_BUTTON_LEFT:
			if event.pressed: press_control(-event.button_index)
		elif event.pressed:
			_press_at(to_local(event.position), -1)
		else:
			mouse_hold = ""
			_release(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		if not OS.has_feature("mobile"): touch_mode = false
		press_control(event.physical_keycode)

func press_control(code: int) -> void:
	if mode=="controls" and not rebinding.is_empty():
		if code!=KEY_ESCAPE:
			if not settings.bindings.rebind(rebinding,code):
				notify("That one is reserved. Try another key.")
				return
			change_setting(func(): pass)
		rebinding = ""
		sound.play("tap")
		return
	match code:
		KEY_ESCAPE:
			if mode!="title": go_back()
			return
		KEY_F3:
			dispatch("show_fps")
			return
		KEY_F11:
			if not OS.has_feature("mobile"):
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			return
	var action: String = settings.bindings.action_for(code)
	match mode:
		"hub","vault":
			if action in ["interact","terminal"]: dispatch(action)
			elif action=="command" and mode=="vault": dispatch("small")
		"fight":
			if action in ["strike","command","tide","stone","jolt","evade"]:
				# A key uses its own element at once, and leaves it ready.
				for id in ELEMENTS:
					if ELEMENTS[id].action==action and id in loadout(): ready_element = id
				combat_press(action)
			elif action in ["heal_core","cycle_core"]: dispatch(action)
		"title":
			if action=="interact": dispatch("continue" if model.stage>0 else "new")
		"intro":
			if action=="interact": dispatch("next")
		"talk":
			if action in ["interact","strike"]: dispatch("talk_next")
		"awakening":
			if action=="interact": dispatch("return")
		"result":
			if action in ["interact","strike"] and is_finale() and result_elapsed<FINALE_CARD: hurry_finale()
			elif action=="interact" and result_elapsed>=(FINALE_CARD+1.0 if is_finale() else .65): dispatch("return")
		"terminal":
			if action=="terminal": dispatch("return")

func update_joy(pos: Vector2) -> void:
	joy_knob = joy_base+(pos-joy_base).limit_length(stick_radius())
	joy_value = Touch.stick_response(pos-joy_base,settings.stick_size)

func drag_joy(pos: Vector2) -> void:
	# The base trails a thumb that slides away, so reversing is always quick.
	var reach = pos-joy_base
	if reach.length()>stick_radius()*1.2:
		joy_base = pos-reach.normalized()*stick_radius()*1.2
	update_joy(pos)

func reset_joy() -> void:
	joy_index = -99
	joy_value = Vector2.ZERO

func start_joy(pos: Vector2, index: int) -> void:
	joy_index = index
	joy_age = 0.0
	joy_start = pos
	# On the ring it behaves like a fixed stick; elsewhere it forms under
	# the thumb.
	joy_base = joy_center() if pos.distance_to(joy_center())<=stick_radius() else pos
	update_joy(pos)

## Which elements come to the fight: four at most, one for each direction.
func loadout() -> Array:
	return model.elements().slice(0,Touch.PETALS.size())

func start_element(pos: Vector2, index: int) -> void:
	element_index = index
	element_from = pos
	element_pos = pos
	element_age = 0.0

func element_flick() -> int:
	var way = Touch.flick(element_pos-element_from,settings.button_size)
	return way if way<loadout().size() else -1

## Letting go picks the element the thumb went to. A tap uses the ready one.
func finish_element() -> void:
	var way = element_flick()
	var moved = Touch.flick(element_pos-element_from,settings.button_size)>=0
	var brief = element_age<=Touch.TAP_TIME
	element_index = -99
	if mode!="fight": return
	if way>=0:
		ready_element = loadout()[way]
		model.marks["flicked"] = true
		sound.play("tap",1.3,.02)
	elif not moved and brief: combat_press(ELEMENTS[ready_element].action if not loadout().is_empty() else "command")

func _release(index: int) -> void:
	holds.erase(index)
	if element_index==index and index!=-99: finish_element()
	if joy_index!=index: return
	var tapped = mode in ["hub","vault"] and joy_age<.22 and joy_knob.distance_to(joy_start)<14.0
	reset_joy()
	if tapped: tap_world(joy_start)

func release_all() -> void:
	holds.clear()
	mouse_hold = ""
	queued_action = ""
	queued_time = 0.0
	retreat_held = 0.0
	element_index = -99
	reset_joy()

func hit_at(pos: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var nearest = INF
	for i in range(hits.size()-1,-1,-1):
		var h = hits[i]
		if h.has("radius"):
			# Generous round targets; the closest centre wins between two.
			var distance = pos.distance_to(h.center)
			if distance<=h.radius+Touch.HIT_SLOP and distance-h.radius<nearest:
				best = h
				nearest = distance-h.radius
		elif best.is_empty() and h.rect.has_point(pos):
			return h
	return best

func _press_at(pos: Vector2, index: int) -> void:
	var h = hit_at(pos)
	if not h.is_empty():
		if h.action in ["guard","retreat"]:
			if index == -1: mouse_hold = h.action
			else: holds[index] = h.action
		elif h.action=="element": start_element(pos,index)
		elif h.action in ["strike","evade"]: combat_press(h.action)
		elif h.enabled: dispatch(h.action)
		return
	if mode=="talk":
		dispatch("talk_next")
		return
	if is_finale():
		hurry_finale()
		return
	if index==-1 and not touch_mode:
		# A plain click acts on the world; only fingers create a joystick.
		if mode=="fight": combat_press("strike")
		elif mode in ["hub","vault"]: tap_world(pos)
		return
	if mode in ["hub","vault","fight"] and joy_index == -99 and Touch.stick_zone(bounds,settings.left_handed).has_point(pos):
		start_joy(pos,index)
	elif mode in ["hub","vault"]: tap_world(pos)

func combat_ready(action: String) -> bool:
	if duel==null or duel.result!=0 or duel.evade>0: return false
	# The companion can raise Stone while the player is already guarding.
	if action=="stone": return duel.earth and duel.stone_cd<=0 and duel.stamina>=duel.STONE_COST
	if duel.guard: return false
	match action:
		"strike": return duel.attack_cd<=0 and duel.stamina>=16
		"evade": return duel.stamina>=25
		"command": return duel.fire and duel.spell_cd<=0 and duel.stamina>=22
		"jolt": return duel.lightning and duel.jolt_cd<=0 and duel.stamina>=duel.JOLT_COST
		"tide": return duel.water and duel.tide_cd<=0 and duel.stamina>=duel.TIDE_COST
	return false

func combat_press(action: String) -> void:
	if mode!="fight" or duel==null: return
	if action=="command" and not duel.fire: dispatch(action)
	elif action=="tide" and not duel.water or action=="stone" and not duel.earth or action=="jolt" and not duel.lightning: return
	elif combat_ready(action) and hit_pause<=0.0: dispatch(action)
	else:
		queued_action = action
		queued_time = Touch.BUFFER

func advance_queue(delta: float) -> void:
	if queued_time<=0.0: return
	if combat_ready(queued_action):
		var action = queued_action
		queued_time = 0.0
		dispatch(action)
		return
	queued_time -= delta

func advance_retreat(delta: float) -> void:
	# Retreat costs progress, so a brushed thumb must not trigger it.
	retreat_held = retreat_held+delta if _held("retreat") else 0.0
	if retreat_held>=Touch.RETREAT_HOLD:
		retreat_held = 0.0
		dispatch("retreat")

## Tapping the highlighted creature, door or item is the same as its button.
func tap_world(pos: Vector2) -> void:
	if in_vault and below=="cave" and vault.crack_near(pos-bounds.position+camera_origin()):
		if not steering(): toggle_small()
		return
	var item = near_site()
	if item.is_empty(): return
	var at: Vector2 = target_position(item)
	if (pos-bounds.position+camera_origin()).distance_to(at-Vector2(0,34))<84.0: interact_world()

func target_position(item: Dictionary) -> Vector2:
	for obj in World.ENCOUNTERS:
		if obj.id==item.id: return world.encounter_position(obj)
	return item.at

func collect_nearby() -> void:
	for obj in World.PICKUPS:
		if not model.looted.has(obj.id) and hero.distance_to(obj.at)<36.0:
			var msg = model.collect(obj.id,obj.kind)
			save_game()
			sound.play("coins" if obj.kind=="coins" else "pickup")
			notify(msg)
			return

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
		return
	# Android may never send the release for a touch it interrupted.
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT,NOTIFICATION_APPLICATION_PAUSED]: release_all()
	if is_instance_valid(sound):
		if what==NOTIFICATION_APPLICATION_PAUSED: sound.pause(true)
		elif what==NOTIFICATION_APPLICATION_RESUMED: sound.pause(false)
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and model.stage>0:
		if mode=="fight" and duel!=null and round_kind!="Training":
			model.hp=clampi(int(duel.hp),1,model.max_hp())
		save_game()

func save_game() -> bool:
	var spot = surface_spot if in_vault else hero
	model.location = {"x":spot.x,"y":spot.y}
	if not model.save():
		notify("Save failed. Check available storage.")
		return false
	return true

func notify(msg: String) -> void:
	toast = msg
	toast_time = 3.5

func near_site() -> Dictionary:
	return area().near(vault.snake if steering() else hero,model.looted,model.stage)

func interact_world() -> void:
	var site = near_site()
	if site.is_empty():
		notify("Approach a building, creature or collectible.")
		return
	reset_joy()
	match site.type:
		"facility":
			var step = Quests.find(model.story_step())
			if step.get("site","")==site.id and step.has("talk"): start_talk(step.talk)
			else: mode = site.id
		"quest": interact_quest(site)
		"vault": interact_vault(site)
		"pickup":
			var msg = model.collect(site.id,site.kind)
			save_game()
			sound.play("coins" if site.kind=="coins" else "pickup")
			notify(msg)
		"encounter":
			if site.kind=="Ember Sentinel" and (not model.fire or model.mastery<10):
				notify("The Sentinel is too strong. Awaken Fire and reach mastery 10.")
				return
			if model.hp<20:
				notify("Too injured for this encounter. Visit the infirmary.")
				return
			start_duel(site.kind,site.id)

func finish_duel(won: bool) -> void:
	result_text = model.reward(round_kind,won,int(duel.hp),duel.casts,duel.tides,duel.stones,duel.jolts)
	world.mark_encounter(active_encounter,won)
	after_result = ""
	if round_kind=="Training" and won and model.complete("spar"): after_result = "sent"
	elif active_encounter=="q_guard" and won:
		model.marks["guarded"] = true
		after_result = "found"
	elif active_encounter=="q_elder" and won: model.marks["elder"] = true
	elif active_encounter in ["t_husk","t_stalker","t_warden"] and won: model.tide_mark(active_encounter)
	elif active_encounter in ["e_root","e_stoneback","e_coil","e_warden"] and won: model.roots_mark(active_encounter)
	elif active_encounter in ["b_trial","b_ram","b_wound","b_proctor"] and won: model.bell_mark(active_encounter)
	elif active_encounter in ["v_sentry","v_watch","v_hollow"] and won: model.vault_mark(active_encounter)
	if not won and round_kind!="Training":
		in_vault = false
		hero = World.SITES[3].at+Vector2(0,45)
		companion_pos = hero+Vector2(-35,15)
	active_encounter = ""
	release_all()
	save_game()
	mode = "result"
	if not is_finale(): sound.play("victory" if won else "defeat",1.0,0.0)
	result_elapsed = 0.0 if duel.hp<=0 or won else .75

func objective() -> String:
	if model.in_prologue(): return Quests.goal(model.prologue,model.marks)
	if in_vault and below=="tide": return Quests.tide_goal(model.marks) if model.tide=="drown" else "The water is calm now."
	if in_vault and below=="cave": return Quests.cave_goal(model.marks).format({"beast":model.display_beast()}) if model.roots in ["hill","cave"] else "The cave is still. The day comes in."
	if in_vault and below=="hall": return Quests.hall_goal(model.marks) if model.bell=="trial" else "The hall is quiet, until the end of the year."
	if in_vault: return "The vault is quiet now." if model.ruin==Quests.COMPLETE else Quests.vault_goal(model.marks)
	if model.in_ruin(): return Quests.goal(model.ruin,model.marks)
	if model.in_tide(): return Quests.goal(model.tide,model.marks)
	if model.in_roots(): return Quests.goal(model.roots,model.marks)
	if model.in_bell(): return Quests.goal(model.bell,model.marks)
	if model.training == 0: return "Win a training bout at the arena."
	if not model.counter: return "Learn Ivara's counter technique."
	if not model.fire and model.count_item("core_ember")<2:
		if model.count_item("core_legacy")>0: return "Calibrate your legacy cores at the research lab."
		return "Collect 2 Fire cores. Hunt Cinderback in the east."
	if not model.studied and not model.fire: return "Analyze a Fire core in the lab."
	if not model.fire:
		if model.stage<3: return "Win a field hunt before awakening."
		return "Awaken Fire at the research station."
	if model.mastery < 10: return "Practice Fire in training or hunts (mastery 10)."
	if model.stage < 4: return "Challenge the Ember Sentinel."
	if model.ember_complete(): return "Chapter Four complete. The wind comes next."
	if model.mastery>=model.fire_cap:
		var need:int=model.breakthrough_cost()
		var have:int=model.count_item("core_ember")
		if have<need: return "Fire capped at %d. Hunt Cinderback for Fire cores (%d/%d)." % [model.fire_cap,have,need]
		return "Raise your Fire cap at the research lab (%d Fire core%s)." % [need,"" if need==1 else "s"]
	return "Train Fire to mastery %d, then research a breakthrough." % model.fire_cap if model.fire_cap<100 else "Train Fire to mastery 100."

func begin_prologue() -> void:
	# The old journey stays on disk until this moment, then moves aside.
	if not Progress.archive(): notify("Could not back up the previous journey.")
	model.stage = 1
	model.start_prologue()
	mode = "hub"
	save_game()
	previous_available = Progress.has_previous()

func begin_new_journey() -> void:
	in_vault = false
	vault = Vault.new()
	breath = {}
	replaying = Progress.has_previous() or Progress.has_previous(Progress.SAVE_PATH)
	after_result = ""
	elder_alert = 0.0
	dusk = 0.0
	model = Progress.new()
	world = World.new()
	hero = World.SPAWN
	world_direction=Vector2.DOWN
	world_moving=false
	walk_time=0.0
	player_face=1
	companion_pos = hero+Vector2(-36,20)
	name_for_resume=false
	model.played = 0.0
	open_name("player")

func change_setting(change: Callable) -> void:
	change.call()
	sound.apply(settings)
	reset_joy()
	if not settings.save(): notify("Could not save settings.")

## Point the world at whichever journey was just loaded into `model`.
func enter_journey() -> void:
	in_vault = false
	vault = Vault.new()
	world = World.new()
	hero = World.SPAWN
	if not model.location.is_empty():
		hero = Vector2(float(model.location.get("x",World.SPAWN.x)),float(model.location.get("y",World.SPAWN.y))).clamp(Vector2(42,42),World.SIZE-Vector2(42,42))
	hero = world.free_spot(hero)
	companion_pos = hero+Vector2(-36,20)
	son_walk = -1.0
	settle_view()
	previous_available = Progress.has_previous()

func load_code(code: String) -> bool:
	var journey = Progress.from_code(code)
	if journey==null:
		notify("No save code found. Copy the whole code first, then try again.")
		return false
	if not Progress.archive() or not journey.save():
		notify("Could not store that journey. Nothing was changed.")
		return false
	model = journey
	enter_journey()
	notify("Loaded %s's journey." % model.display_player())
	return true

func go_back() -> void:
	match mode:
		"title":
			get_tree().quit()
		"settings","confirm_new": dispatch("back_title")
		"controls": dispatch("controls_done")
		"hub","vault": dispatch("title")
		"fight": notify("Hold the retreat button to leave a fight." if touch_mode else "Hold %s to retreat." % settings.bindings.label("retreat"))
		"name_player","name_beast": dispatch("cancel_name")
		"talk": talk_next()
		"result","awakening","arena","mentor","lab","heal","terminal","inventory","guide","forge": dispatch("return")

func dispatch(action: String) -> void:
	if action.begins_with("bind_"):
		if mode=="controls": rebinding=action.trim_prefix("bind_")
		sound.play("tap")
		return
	if action in ["return","back_title","cancel_name","controls_done"]: sound.play("back",1.0,0.0)
	elif action in ["new_confirmed","continue","train"]: sound.play("confirm",1.0,0.0)
	elif not action in ["strike","evade","command","tide","stone","jolt","small","retreat","interact","heal_core","talk_next"]: sound.play("tap",1.0,.02)
	match action:
		"new":
			if mode=="title" and model.stage>0:
				mode="confirm_new"
				queue_redraw()
				return
			begin_new_journey()
		"new_confirmed":
			if mode=="confirm_new": begin_new_journey()
		"settings":
			if mode=="title": mode="settings"
		"back_title":
			mode="title"
		"controls":
			if mode=="settings":
				rebinding=""
				mode="controls"
		"controls_done":
			rebinding=""
			mode="settings"
		"controls_reset":
			if mode=="controls":
				rebinding=""
				change_setting(func(): settings.bindings.reset())
		"music_smaller": change_setting(func(): settings.change_volume("music_volume",-1))
		"music_bigger": change_setting(func(): settings.change_volume("music_volume",1))
		"effects_smaller": change_setting(func(): settings.change_volume("effects_volume",-1))
		"effects_bigger": change_setting(func(): settings.change_volume("effects_volume",1))
		"stick_smaller": change_setting(func(): settings.change_size("stick_size",-1))
		"stick_bigger": change_setting(func(): settings.change_size("stick_size",1))
		"buttons_smaller": change_setting(func(): settings.change_size("button_size",-1))
		"buttons_bigger": change_setting(func(): settings.change_size("button_size",1))
		"left_handed","shake","show_fps": change_setting(func(): settings.toggle(action))
		"copy_code":
			if mode=="settings" and model.stage>0:
				DisplayServer.clipboard_set(model.to_code())
				notify("Save code copied. Paste it somewhere safe, like a note to yourself.")
		"load_code":
			if mode=="settings": load_code(DisplayServer.clipboard_get())
		"swap_previous":
			if mode=="settings":
				if model.swap_previous():
					enter_journey()
					notify("Returned to %s's journey. The other one is kept." % model.display_player())
				else: notify("Could not switch journeys. Nothing was changed.")
		"continue":
			if model.prologue=="hatch": resume_hatching()
			elif model.player_name.is_empty() or (model.beast_name.is_empty() and model.has_companion()):
				name_for_resume=true
				open_name("player" if model.player_name.is_empty() else "beast")
			else:
				mode = "hub"
		"confirm_name": confirm_name()
		"cancel_name":
			close_name_editor()
			mode="title"
			if model.load_save():
				hero=Vector2(float(model.location.get("x",World.SPAWN.x)),float(model.location.get("y",World.SPAWN.y))).clamp(Vector2(42,42),World.SIZE-Vector2(42,42))
				companion_pos=hero+Vector2(-36,20)
			name_for_resume=false
		"talk_next": talk_next()
		"talk_skip": talk_skip()
		"choice_0": talk_choose(0)
		"choice_1": talk_choose(1)
		"skip_prologue":
			if mode=="intro" and dialogue_index==0 and replaying: dialogue_index = 1
		"next":
			if mode!="intro": return
			if dialogue_index==0:
				begin_prologue()
				queue_redraw()
				return
			dialogue_index += 1
			if dialogue_index == 3 and model.beast_name.is_empty():
				open_name("beast")
			elif dialogue_index >= INTRO.size() and model.in_prologue():
				model.complete("hatch")
				dialogue_index = 0
				companion_pos = hero+Vector2(-36,20)
				mode = "hub"
				save_game()
				notify("%s follows you." % model.display_beast())
			elif dialogue_index >= INTRO.size():
				# The old journey stays on disk until this moment, then moves aside.
				if not Progress.archive(): notify("Could not back up the previous journey.")
				model.stage = 1
				dialogue_index = 0
				mode = "hub"
				save_game()
				previous_available = Progress.has_previous()
		"return":
			if mode=="awakening":
				if awaken_age<AWAKEN_FLASH: return
				after_result = {"water":"words","earth":"quiet","lightning":"humming"}.get(awaken_kind,"ember")
			treatment_kind=""
			mode = "terminal" if mode in ["inventory","guide"] else ("lab" if mode=="forge" else ("vault" if in_vault else "hub"))
			holds.clear()
			mouse_hold = ""
			reset_joy()
			if mode in ["hub","vault"] and not after_result.is_empty():
				var id = after_result
				after_result = ""
				start_talk(id)
		"interact":
			if mode in ["hub","vault"]: interact_world()
		"terminal":
			if mode in ["hub","vault"]:
				reset_joy()
				mode = "terminal"
		"inventory":
			if mode=="terminal": mode="inventory"
		"replay_finale":
			if mode=="terminal": replay_finale()
		"guide":
			if mode=="terminal": mode="guide"
		"forge":
			if mode=="lab": mode="forge"
		"train":
			if mode=="arena": start_duel("Training")
		"learn":
			if mode=="mentor" and model.training >= 1 and not model.counter:
				model.counter = true
				save_game()
				notify("Counter learned. Time your guard just before impact.")
		"study":
			if mode=="lab" and model.study():
				save_game()
				start_talk("theory")
		"awaken":
			if mode=="lab" and model.can_awaken(): start_talk("trial")
		"calibrate":
			if mode=="lab" and model.calibrate_legacy():
				save_game()
				notify("Legacy cores calibrated into Fire cores.")
		"breakthrough":
			if mode=="lab" and model.breakthrough():
				save_game()
				sound.play("awaken",1.12,0.0)
				notify("Fire mastery cap raised to %d. Keep practicing!" % model.fire_cap)
		"blade","armour":
			if mode=="forge" and model.upgrade_gear(action):
				save_game()
				sound.play("forge")
				notify("Equipment upgraded.")
		"standard","herb","charity":
			if mode=="heal" and treatment_kind.is_empty() and model.can_treat(action):
				treatment_kind=action
				treatment_remaining=Progress.TREATMENT_SECONDS[action]
		"cycle_core":
			if mode=="fight": cycle_core()
		"heal_core":
			if mode=="fight": use_selected_core()
		"strike":
			if mode=="fight" and duel != null: duel.attack()
		"command":
			if mode=="fight" and duel != null: duel.command()
		"tide":
			if mode=="fight" and duel != null: duel.tide()
		"stone":
			if mode=="fight" and duel != null: duel.call_stone()
		"jolt":
			if mode=="fight" and duel != null: duel.jolt()
		"small": toggle_small()
		"evade":
			if mode=="fight" and duel != null:
				var axis = _axis("right","left")
				if absf(joy_value.x)>.12: axis = joy_value.x
				duel.dodge(axis)
		"retreat":
			if mode == "fight" and duel.result==0:
				duel.result = -1
				finish_duel(false)
		"title":
			save_game()
			if in_vault: leave_vault()
			reset_joy()
			mode = "title"
	queue_redraw()

## Watch the ending again. Nothing is fought, won or spent.
func replay_finale() -> void:
	if model.stage<4: return
	start_duel("Ember Sentinel")
	duel.player_x = 470
	duel.enemy_x = 700
	duel.enemy_hp = 0
	duel.result = 1
	duel.notice_time = 0.0
	result_text = ""
	result_elapsed = 0.0
	mode = "result"

func start_duel(kind: String, encounter_id: String = "") -> void:
	active_encounter = encounter_id
	reset_joy()
	round_kind = kind
	duel = Duel.new(model,kind)
	if in_vault and below=="hall" and kind in ["Trial Construct","Wound Construct","The Proctor"] and vault.partnered(): duel.partner = "tova"
	if model.count_item(selected_core)==0: cycle_core()
	if not ready_element in loadout(): ready_element = "ember"
	result_elapsed=0.0
	fight_zoom=1.0
	hit_pause=0.0
	mode = "fight"
	sound.begin_duel()
	release_all()

func cycle_core() -> void:
	var available: Array = []
	for id in Items.CORE_IDS:
		if model.count_item(id)>0: available.append(id)
	if available.is_empty():
		selected_core="core_ember"
		return
	selected_core=available[(available.find(selected_core)+1)%available.size()]

func use_selected_core() -> void:
	if duel==null or not duel.can_use_core(selected_core): return
	var old_hp: float=duel.hp
	var old_saved_hp: int=model.hp
	if not duel.use_core(selected_core): return
	sound.play("heal")
	if not save_game():
		model.add_item(selected_core)
		model.hp=old_saved_hp
		duel.hp=old_hp
		duel.core_uses-=1
		duel.core_cd=0.0
		duel.notice="Recovery cancelled: save failed."
		return
	if model.count_item(selected_core)==0: cycle_core()

func tx(p: Vector2, message: String, size: int = 22, color: Color = TEXT) -> void:
	Art.text(self,p,message,size,color)

func ct(p: Vector2, message: String, size: int = 22, color: Color = TEXT) -> void:
	Art.centered(self,p,message,size,color)

func text_wrap(p: Vector2, message: String, max_width: float, size: int = 22, color: Color = TEXT, step: int = 30) -> void:
	var line = ""
	var y = p.y
	for word in message.split(" "):
		var candidate = word if line.is_empty() else line+" "+word
		if ThemeDB.fallback_font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x > max_width and not line.is_empty():
			tx(Vector2(p.x,y),line,size,color)
			y += step
			line = word
		else:
			line = candidate
	if not line.is_empty():
		tx(Vector2(p.x,y),line,size,color)

func panel(r: Rect2, fill: Color = SURFACE, border: Color = Color("#4b6664"), rad: int = 12) -> void:
	Art.panel(self,r,fill,border,rad)

func button(r: Rect2, label: String, action: String, primary: bool = false, enabled: bool = true) -> void:
	var active = _held(action)
	var bg = Color("#c5a46f") if primary else Color("#253b42")
	var fg = Color("#12212b") if primary else TEXT
	if active: bg = bg.lightened(.2)
	if not enabled:
		bg = Color("#1f2d32")
		fg = Color("#748582")
	panel(r,bg,Color("#dbb97f") if primary and enabled else Color("#506d6b"),9)
	ct(r.get_center()+Vector2(0,8),label,fit_caption(label,r.size.x-14,22),fg)
	hits.append({"rect":r,"action":action,"enabled":enabled})

func heading(kicker: String, title: String, sub: String) -> void:
	draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,88-bounds.position.y)),DARK)
	tx(Vector2(30,28),kicker,15,GOLD)
	tx(Vector2(30,65),title,33)
	tx(Vector2(420,51),sub,19,DIM)
	button(Rect2(1083,18,166,52),"Return","return")

func _draw() -> void:
	if ground_layer!=null: ground_layer.visible=mode in ["hub","talk"] and not in_vault
	if flora_layer!=null: flora_layer.visible=mode in ["hub","talk"] and not in_vault
	hits.clear()
	match mode:
		"title": draw_title()
		"confirm_new": draw_confirm_new()
		"settings": draw_settings()
		"controls": draw_controls()
		"intro": draw_intro()
		"name_player","name_beast": draw_naming()
		"hub","vault": draw_hub()
		"talk": draw_talk()
		"fight","result": draw_fight()
		"awakening": draw_awakening()
		_: draw_facility()
	if toast_time > 0:
		panel(Rect2(250,645,780,55),Color("#14242b"),GOLD)
		ct(Vector2(640,679),toast,20)

func backdrop(dim:float) -> void:
	Woodland.arena(self,bounds,elapsed)
	if dim>0.0: draw_rect(bounds,Color(.02,.045,.065,dim))

func moon_shadow(at:Vector2,wide:float) -> void:
	Woodland.shadow(self,world.ground_shadow,at+Vector2(0,2),Vector2(wide,wide*.20),1.1)

func draw_title() -> void:
	backdrop(0.0)
	# Feathered scrim keeps the lettering readable without a hard-edged slab.
	var top=bounds.position.y
	var ink=Color(.02,.045,.065,.90)
	for span in [[bounds.position.x,340.0,ink,ink],[340.0,820.0,ink,Color(ink,0.0)]]:
		draw_polygon(PackedVector2Array([Vector2(span[0],top),Vector2(span[1],top),Vector2(span[1],bounds.end.y),Vector2(span[0],bounds.end.y)]),PackedColorArray([span[2],span[3],span[3],span[2]]))
	moon_shadow(Vector2(900,556),190)
	moon_shadow(Vector2(1172,574),190)
	Rig.snake(self,Vector2(1172,580),.80,-1,model.fire,elapsed,1.0,0.0,BattleArt.MOON)
	Rig.hero(self,Vector2(900,556),1.20,1,Rig.idle_pose(elapsed),elapsed,BattleArt.MOON)
	Woodland.arena_mist(self,world.glow,bounds,elapsed)
	draw_texture_rect(vignette,bounds,false)
	tx(Vector2(62,92),"A STORY OF SOULS AND ASCENSION",17,GOLD)
	tx(Vector2(55,197),"PACTBORNE",70)
	tx(Vector2(62,246),"N I N E F O L D   A S C E N S I O N",21,GOLD)
	Art.line(self,Vector2(62,278),Vector2(551,278),GOLD,1)
	text_wrap(Vector2(62,327),"Every beast carries a secret. Every bond changes a fate.",488,27,TEXT,37)
	if mode!="title": return
	if model.stage > 0:
		button(Rect2(62,418,385,68),"Continue journey","continue",true)
		button(Rect2(62,498,385,56),"Begin new journey","new")
	else:
		button(Rect2(62,418,385,68),"Begin journey","new",true)
	button(Rect2(62,566,385,56),"Settings","settings")
	Touch.draw_icon(self,"gear",Vector2(96,594),34)
	tx(Vector2(62,671),"Chapters One to Four   ·   v%s" % ProjectSettings.get_setting("application/config/version",""),16,DIM)

func draw_confirm_new() -> void:
	draw_title()
	draw_rect(bounds,Color(.01,.03,.05,.72))
	panel(Rect2(290,176,700,368),SURFACE,GOLD,14)
	ct(Vector2(640,234),"Start a new journey?",34,GOLD)
	var who="%s and %s   ·   Fire mastery %d   ·   %d victories" % [model.display_player(),model.display_beast(),model.mastery,model.victories]
	if not model.has_companion(): who="%s   ·   in the prologue" % model.display_player()
	ct(Vector2(640,276),who,fit_caption(who,640,20),TEXT)
	text_wrap(Vector2(338,322),"Your current journey moves to a backup once the new one begins. You can return to it from Settings. Only one backup is kept"+(", and this replaces the older one." if previous_available else "."),604,21,DIM,30)
	button(Rect2(330,452,300,64),"Keep playing","back_title",true)
	button(Rect2(650,452,300,64),"Start new journey","new_confirmed")

func draw_controls() -> void:
	backdrop(.60)
	panel(Rect2(210,bounds.position.y+14,860,692),Color(.05,.10,.125,.97),Color("#60766d"),14)
	var top=bounds.position.y+14
	tx(Vector2(238,top+46),"Keyboard and mouse",30,GOLD)
	button(Rect2(926,top+16,116,44),"Done","controls_done",true)
	tx(Vector2(238,top+80),"Press a key or mouse button for \"%s\". Esc cancels." % _action_name(rebinding) if not rebinding.is_empty() else "Click a control to change it.",19,GOLD if not rebinding.is_empty() else DIM)
	var list=settings.bindings.ACTIONS
	for i in range(list.size()):
		var column=0 if i<8 else 1
		var at=Vector2(238+column*410,top+100+(i-column*8)*61)
		tx(at+Vector2(0,33),list[i][1],20)
		var waiting:bool=rebinding==list[i][0]
		button(Rect2(at.x+214,at.y,180,50),"Press a key..." if waiting else settings.bindings.label(list[i][0]),"bind_"+list[i][0],waiting)
	button(Rect2(690,top+16,220,44),"Reset to defaults","controls_reset")
	text_wrap(Vector2(238,top+606),"Arrow keys always move, and Enter always confirms, unless you give those keys another job. Left click on the scene also strikes. If a key is already used, the two controls swap.",804,18,DIM,26)

func _action_name(id: String) -> String:
	for entry in settings.bindings.ACTIONS:
		if entry[0]==id: return entry[1]
	return ""

func draw_settings() -> void:
	backdrop(.55)
	# The real controls sit where they will be in play, as a live preview.
	draw_joystick()
	for spot in [["strike","sword","STRIKE"],["guard","shield","GUARD"],["evade","evade","EVADE"],["element",ELEMENTS[ready_element].icon,ELEMENTS[ready_element].label],["heal_core","heal","HEAL"]]:
		var place=thumb_spots()[spot[0]]
		Touch.round_button(self,place[0],place[1],spot[1],spot[2],spot[0]=="strike",true,false)
	var box=Rect2(388,bounds.position.y+14,470,692)
	if settings.left_handed: box.position.x=1280-box.end.x
	panel(box,Color(.05,.10,.125,.97),Color("#60766d"),14)
	var x=box.position.x+22
	var w=box.size.x-44
	tx(Vector2(x,box.position.y+44),"Settings",30,GOLD)
	button(Rect2(x+w-116,box.position.y+14,116,44),"Done","back_title",true)
	var y=box.position.y+70
	for row in [["Music","music",settings.music_volume,0.0,1.0],["Sound effects","effects",settings.effects_volume,0.0,1.0],["Joystick size","stick",settings.stick_size,Settings.SIZES[0],Settings.SIZES[-1]],["Button size","buttons",settings.button_size,Settings.SIZES[0],Settings.SIZES[-1]]]:
		tx(Vector2(x,y+30),"Controls" if row[1]=="stick" and not touch_mode else row[0],21)
		if row[1]=="stick" and not touch_mode:
			# No joystick on PC, so its row opens the key list instead.
			button(Rect2(x+w-204,y,204,45),"Keyboard + mouse","controls",true)
			y+=52
			continue
		button(Rect2(x+w-204,y,56,45),"–",row[1]+"_smaller",false,row[2]>row[3]+.01)
		ct(Vector2(x+w-102,y+30),"%d%%" % roundi(row[2]*100),21,GOLD)
		button(Rect2(x+w-56,y,56,45),"+",row[1]+"_bigger",false,row[2]<row[4]-.01)
		y+=52
	for row in [["Left-handed layout","left_handed"],["Screen shake","shake"],["Show FPS","show_fps"]]:
		tx(Vector2(x,y+30),row[0],21)
		var on:bool=settings.get(row[1])
		button(Rect2(x+w-116,y,116,45),"On" if on else "Off",row[1],on)
		y+=52
	Art.line(self,Vector2(x,y+4),Vector2(x+w,y+4),Color("#415b58"),1)
	tx(Vector2(x,y+32),"Your journey",21,GOLD)
	text_wrap(Vector2(x,y+58),"A save code moves your journey to another phone, or through a reinstall.",w,17,DIM,23)
	button(Rect2(x,y+98,w*.5-6,52),"Copy save code","copy_code",false,model.stage>0)
	button(Rect2(x+w*.5+6,y+98,w*.5-6,52),"Paste save code","load_code")
	button(Rect2(x,y+160,w,50),"Return to previous journey" if previous_available else "No previous journey","swap_previous",false,previous_available)

func draw_naming() -> void:
	backdrop(.40)
	var is_player=mode=="name_player"
	var layout=name_layout
	if layout.is_empty(): layout=naming_layout_for(bounds)
	panel(layout.panel,Color("#14272d"),GOLD,12)
	tx(layout.heading,"What is your name?" if is_player else "Name your beast",23 if layout.compact else 28,TEXT)
	button(layout.back,"Back","cancel_name")
	button(layout.confirm,"Confirm","confirm_name",true)
	tx(layout.hint,name_error if not name_error.is_empty() else "1–20 characters · tap Confirm or keyboard Done",16 if layout.compact else 18,RED if not name_error.is_empty() else DIM)
	# Decorative artwork is below the input band, never in the way of an IME.
	if layout.art_visible:
		var artwork_y=bounds.position.y+minf(bounds.size.y*.80,590.0)
		var center=bounds.get_center().x
		var origin=Vector2(center,artwork_y)
		draw_arc(origin+Vector2(0,-102),128,0,TAU,64,Color(.84,.70,.44,.28),2,true)
		if is_player:
			Rig.hero_front(self,origin,.95,false,false,0.0,elapsed)
		else:
			Rig.snake(self,origin+Vector2(0,-46),1.0,1,false,elapsed)

func draw_intro() -> void:
	backdrop(.12)
	match dialogue_index:
		0:
			for i in range(4): Woodland.prop(self,[7,5,4,6][i],Vector2([760,905,1060,1215][i],[520,536,528,540][i]),[190.0,215.0,205.0,220.0][i],Color(.70,.78,.92))
			for i in range(4): Woodland.glow(self,world.glow,Vector2([774,908,1070,1220][i],[486,498,492,500][i]),Vector2(130,110),Color(1,.70,.30,.26+.05*sin(elapsed*6.0+i)))
			moon_shadow(Vector2(930,604),120)
			Rig.hero_front(self,Vector2(930,604),.62,true,false,0.0,elapsed,BattleArt.MOON)
		1:
			moon_shadow(Vector2(1170,556),310)
			Rig.snake(self,Vector2(1170,558),1.35,-1,false,elapsed*.8,1.0,0.0,Color(.80,.90,1.0))
			moon_shadow(Vector2(945,594),110)
			Rig.snake(self,Vector2(945,598),.44,-1,false,elapsed,1.0,0.0,Color(1.1,1.12,1.1))
			Woodland.prop(self,10,Vector2(842,602),46.0,Color(1.1,1.2,.95))
			Woodland.glow(self,world.glow,Vector2(842,582),Vector2(120,90),Color(.70,1.0,.55,.30+.08*sin(elapsed*2.0)))
			moon_shadow(Vector2(722,580),110)
			Rig.hero(self,Vector2(722,578),.72,1,Rig.idle_pose(elapsed),elapsed,BattleArt.MOON)
		2:
			var egg=Vector2(960,560)
			Woodland.glow(self,world.glow,egg-Vector2(0,40),Vector2(420,330),Color(1,.80,.45,.30+.05*sin(elapsed*2.0)))
			moon_shadow(egg,190)
			for i in range(5):
				var shard=Vector2.from_angle(PI+.35+i*.62)*Vector2(62,20)+egg
				Art.poly(self,[shard+Vector2(-15,4),shard+Vector2(-6,-19-i%2*9),shard+Vector2(6,-7),shard+Vector2(15,-15),shard+Vector2(12,6)],[Color("#d9cfb0"),Color("#b9ad8b")][i%2])
			Rig.snake(self,egg+Vector2(0,6),.70,1,false,elapsed)
			moon_shadow(Vector2(1165,568),150)
			Rig.hero(self,Vector2(1165,566),.95,-1,Rig.idle_pose(elapsed),elapsed,BattleArt.MOON)
		_:
			for i in range(3): draw_arc(Vector2(975,440),150+i*9+sin(elapsed*1.6+i)*4,0,TAU,90,Color(1,.80,.48,.40-i*.11),2.5-i*.6,true)
			Woodland.glow(self,world.glow,Vector2(975,440),Vector2(420,420),Color(1,.76,.42,.20))
			moon_shadow(Vector2(900,566),150)
			moon_shadow(Vector2(1060,568),150)
			Rig.hero(self,Vector2(900,564),.95,1,Rig.idle_pose(elapsed),elapsed)
			Rig.snake(self,Vector2(1065,572),.66,-1,false,elapsed)
	Woodland.arena_mist(self,world.glow,bounds,elapsed)
	draw_texture_rect(vignette,bounds,false)
	panel(Rect2(30,90,620,517),Color(0.06,0.12,0.15,.95),Color("#637c72"))
	tx(Vector2(62,136),"THE SERPENT'S DEBT" if model.in_prologue() or dialogue_index==0 else "PROLOGUE     %02d / %02d" % [dialogue_index+1,INTRO.size()],17,GOLD)
	tx(Vector2(62,207),INTRO[dialogue_index][0],39)
	var told:bool=dialogue_index==3 and model.in_prologue()
	text_wrap(Vector2(62,266),"%s is small, black and perfectly ordinary. You press your palms to the warm scales and speak the old words. Nothing makes either of you say yes. You both do." % model.display_beast() if told else INTRO[dialogue_index][1].replace("Your companion is",model.display_beast()+" is") if dialogue_index==3 else INTRO[dialogue_index][1],550,27,TEXT,39)
	text_wrap(Vector2(62,426),INTRO[dialogue_index][2],550,23,MINT,32)
	if dialogue_index==0 and replaying:
		button(Rect2(62,520,330,56),"Begin the story","next",true)
		button(Rect2(404,520,208,56),"Skip the rescue","skip_prologue")
		return
	button(Rect2(62,520,550,56),"Continue" if dialogue_index < 3 else "Return to Brackenreach" if told else "Enter Brackenreach","next",true)

func draw_joystick() -> void:
	if not touch_mode: return
	var active = joy_index!=-99
	Touch.stick(self,joy_base if active else joy_center(),joy_knob if active else joy_center(),active,settings.stick_size)

func key_hint(action: String) -> String:
	return "" if touch_mode else "  [%s]" % settings.bindings.label(action)

func action_button(action: String, icon: String, label: String, primary: bool, enabled: bool, cooldown: float = 0.0) -> void:
	var spot = thumb_spots()[action]
	var held = _held(action) or (queued_time>0.0 and queued_action==action)
	Touch.round_button(self,spot[0],spot[1],icon,label,primary,enabled,held,cooldown)
	if not touch_mode: Touch.key_badge(self,spot[0]-Vector2(0,spot[1]-2),settings.bindings.label(action))
	hits.append({"rect":Rect2(),"center":spot[0],"radius":spot[1],"action":action,"enabled":enabled})

func draw_minimap() -> void:
	var r=Rect2(bounds.end.x-245,bounds.position.y+98,221,135)
	panel(r,Color(.035,.09,.10,.9),Color("#81917b"),9)
	var map=Rect2(r.position+Vector2(10,10),r.size-Vector2(20,20))
	var scale_vec=map.size/World.SIZE
	draw_rect(map,Color("#324d3c"))
	draw_rect(Rect2(map.position+Vector2(1260,0)*scale_vec,Vector2(145,World.SIZE.y)*scale_vec),Color("#4b707c"))
	draw_rect(Rect2(map.position+Vector2(1240,790)*scale_vec,Vector2(186,120)*scale_vec),Color("#d2c094"))
	for site in World.SITES:
		draw_rect(Rect2(map.position+site.at*scale_vec-Vector2(3,3),Vector2(6,6)),GOLD)
	draw_rect(Rect2(map.position+(World.ACADEMY-Vector2(0,40))*scale_vec-Vector2(4,3),Vector2(8,6)),Color("#9fb4d8"))
	for obj in World.ENCOUNTERS:
		if world.encounter_available(obj.id) and not (obj.id=="sentinel" and model.stage>=4):
			var spot=map.position+world.encounter_position(obj)*scale_vec
			var fiery:bool=obj.kind!="Thornback"
			draw_circle(spot,4.0 if fiery else 3.0,FIRE_DOT if fiery else EARTH_DOT)
			if obj.id=="sentinel": draw_arc(spot,7.0,0,TAU,24,FIRE_DOT,1.6,true)
	var marks=[quest_target()]
	if model.prologue=="stones":
		marks.clear()
		for place in Quests.places("stones",model.marks): marks.append(place.at)
	for at in marks:
		if at==Vector2.INF: continue
		var spot=map.position+at*scale_vec
		var beat=8.0+1.5*sin(elapsed*4.0)
		Art.poly(self,[spot+Vector2(0,-beat),spot+Vector2(beat,0),spot+Vector2(0,beat),spot+Vector2(-beat,0)],Color("#101a20"))
		Art.poly(self,[spot+Vector2(0,-beat+2),spot+Vector2(beat-2,0),spot+Vector2(0,beat-2),spot+Vector2(-beat+2,0)],Color("#8ee6df"))
	draw_circle(map.position+hero*scale_vec,5,Color("#fff2c5"))
	draw_arc(map.position+hero*scale_vec,7,0,TAU,24,Color("#fff2c5"),1)
	# Key: what each creature dot drops.
	var key=Rect2(r.position.x,r.end.y+5,r.size.x,26)
	panel(key,Color(.035,.09,.10,.86),Color(.45,.52,.46,.6),7)
	for i in range(2):
		var at=Vector2(key.position.x+15+i*106,key.get_center().y)
		draw_circle(at,4.0,[FIRE_DOT,EARTH_DOT][i])
		tx(at+Vector2(10,5),["Fire cores","Earth cores"][i],14,TEXT)

## Points at the goal: over it when visible, from the screen edge when not.
func draw_guide() -> void:
	var target=quest_target()
	if target==Vector2.INF: return
	var at=target-camera_origin()+bounds.position-Vector2(0,96)
	var bob=4.0*sin(elapsed*4.0)
	var room=Rect2(bounds.position+Vector2(70,130),bounds.size-Vector2(140,210))
	var dir=Vector2.DOWN
	if room.has_point(at): at.y+=bob
	else:
		var from=hero-camera_origin()+bounds.position-Vector2(0,40)
		dir=(at-from).normalized()
		at=from+dir*(118.0+bob)
	var side=dir.orthogonal()
	Art.poly(self,[at+dir*17,at-dir*11+side*15,at-dir*5,at-dir*11-side*15],Color(.05,.07,.08,.85))
	Art.poly(self,[at+dir*13,at-dir*8+side*11,at-dir*3,at-dir*8-side*11],GOLD)

## Evening light: the world darkens, while flames and flowers do not.
func draw_dusk() -> void:
	if dusk<=.01: return
	draw_rect(bounds,Color(.004,.012,.06,.40*dusk))
	var shift=bounds.position-camera_origin()
	for site in World.SITES: Woodland.glow(self,world.glow,site.at+Vector2(0,-60)+shift,Vector2(260,210),Color(1,.68,.32,.34*dusk))
	if model.prologue in ["bloom","brew"]:
		for stone in Quests.STONES: Woodland.glow(self,world.glow,stone.at+Vector2(0,-46)+shift,Vector2(210,200),Color(1,.72,.34,.50*dusk))
	QuestArt.sight(self,world.quest,shift)
	if model.prologue=="bloom" and model.marks.get("elder",false)!=true:
		# Moonlight on its back, so the night hides the forest but not the danger.
		Woodland.glow(self,world.glow,world.quest.elder.at+Vector2(0,-46)+shift,Vector2(250,180),Color(.62,.76,1.0,.34*dusk))
	if model.prologue=="bloom": Woodland.glow(self,world.glow,Quests.GLADE+Vector2(0,-40)+shift,Vector2(420,340),Color(1,.90,.62,.52*dusk))
	Woodland.glow(self,world.glow,hero+Vector2(0,-30)+shift,Vector2(330,260),Color(.95,.85,.62,.24*dusk))

## Rain over the town: a grey wash, slanting lines and rings where they land.
func draw_storm() -> void:
	if storm<=.01: return
	draw_rect(bounds,Color(.05,.08,.15,.34*storm))
	var cam=camera_origin()
	var shift=bounds.position-cam
	if storm>.3:
		for site in World.SITES: Woodland.glow(self,world.glow,site.at+Vector2(0,-60)+shift,Vector2(250,200),Color(1,.70,.34,.24*storm))
		Woodland.glow(self,world.glow,World.ACADEMY+Vector2(0,-70)+shift,Vector2(420,260),Color(1,.72,.36,.20*storm))
	var rain=smoothstep(.45,.9,storm)
	if rain>0.0:
		for i in range(150):
			var u=fposmod(elapsed*(1.5+i%5*.16)+i*.618,1.0)
			var x=bounds.position.x+fposmod(i*131.7-cam.x*(.9+i%3*.1),bounds.size.x+160.0)-40.0
			var p=Vector2(x-u*70.0,bounds.position.y-30.0+u*(bounds.size.y+60.0))
			draw_line(p,p+Vector2(-5,24)*(.7+i%3*.25),Color(.80,.88,1.0,.30*rain),1.5,true)
		for i in range(46):
			var u=fposmod(elapsed*1.3+i*.377,1.0)
			var spot=Vector2(fposmod(floorf(elapsed*1.3+i*.377)*173.0+i*211.0,2000.0),fposmod(floorf(elapsed*1.3+i*.377)*97.0+i*149.0,2000.0))
			var q=bounds.position+Vector2(fposmod(spot.x-cam.x,bounds.size.x),fposmod(spot.y-cam.y,bounds.size.y))
			draw_set_transform(q,0.0,Vector2(1,.42))
			draw_arc(Vector2.ZERO,2.0+11.0*u,0,TAU,16,Color(.84,.92,1.0,.42*(1.0-u)*rain),1.5,true)
		draw_set_transform(Vector2.ZERO)
	if storm_flash>0.0: draw_rect(bounds,Color(.86,.90,1.0,.26*storm_flash*storm_flash))

func draw_talk() -> void:
	var line=talk_lines[talk_line]
	if line[0]=="day":
		draw_rect(bounds,Color("#0a1118"))
		var a=clampf(talk_age*1.4,0,1)
		Woodland.glow(self,world.glow,Vector2(640,330),Vector2(900,420),Color(1,.80,.5,.13*a))
		ct(Vector2(640,322),line[1],60,Color(GOLD,a))
		Art.line(self,Vector2(640-120*a,350),Vector2(640+120*a,350),Color(GOLD,.6*a),1)
		if ThemeDB.fallback_font.get_string_size(line[2],HORIZONTAL_ALIGNMENT_LEFT,-1,24).x<1000: ct(Vector2(640,402),line[2],24,Color(TEXT,a))
		else: text_wrap(Vector2(290,402),line[2],700,24,Color(TEXT,a),34)
		if talk_age>1.0: ct(Vector2(640,bounds.end.y-46),"Tap to continue" if touch_mode else "Click or press %s" % settings.bindings.label("interact"),17,DIM)
		return
	draw_world_view()
	var box=Rect2(maxf(safe.position.x,-60),bounds.end.y-228,minf(safe.size.x,1400),204)
	draw_polygon(PackedVector2Array([Vector2(bounds.position.x,bounds.end.y-430),Vector2(bounds.end.x,bounds.end.y-430),bounds.end,Vector2(bounds.position.x,bounds.end.y)]),PackedColorArray([Color(.02,.04,.06,0),Color(.02,.04,.06,0),Color(.02,.04,.06,.92),Color(.02,.04,.06,.92)]))
	var who:String=line[0]
	var mine:bool=who=="you"
	var shown:String=who
	# During a choice the last speaker stays on screen, listening.
	if who=="choice":
		for i in range(talk_line-1,-1,-1):
			if not talk_lines[i][0] in ["","you","day"]:
				shown=talk_lines[i][0]
				break
	if shown!="choice" and not shown.is_empty():
		var x=box.position.x+165 if mine else box.end.x-175
		QuestArt.portrait(self,shown,Vector2(x,box.position.y),1.0 if mine else -1.0,elapsed,{})
		draw_set_transform(Vector2.ZERO)
	panel(box,Color(.045,.095,.118),Color("#8c9674") if not who.is_empty() else Color("#4b6664"),14)
	if who=="choice":
		tx(box.position+Vector2(34,42),"What do you do?",20,GOLD)
		for i in range(line[1].size()):
			button(Rect2(box.position+Vector2(30,60+i*68),Vector2(box.size.x-60,60)),line[1][i][0],"choice_%d" % i,i==0)
		return
	var title:String=model.display_player() if mine else model.display_beast() if who=="beast" else Quests.NAMES.get(who,"")
	var y=box.position.y+46
	if not title.is_empty():
		var wide=ThemeDB.fallback_font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+36
		var tab=Rect2(box.position.x+28,box.position.y-21,wide,42)
		panel(tab,Color("#1d3138"),GOLD,9)
		tx(tab.position+Vector2(18,28),title,21,GOLD)
		y+=12
	reveal_text(Vector2(box.position.x+34,y),line[1],box.size.x-68,25,Color("#bfeaff") if who=="beast" else TEXT if not who.is_empty() else MINT,35,int(talk_age*TALK_SPEED))
	button(Rect2(box.end.x-128,bounds.position.y+20,128,50),"Skip","talk_skip")
	if talk_age*TALK_SPEED>=line[1].length():
		var tip=Vector2(box.end.x-34,box.end.y-26+3*sin(elapsed*5))
		Art.poly(self,[tip+Vector2(-9,-6),tip+Vector2(9,-6),tip+Vector2(0,6)],GOLD)

## Wraps the whole sentence first, so words never jump lines as they appear.
func reveal_text(p: Vector2, message: String, width: float, size: int, color: Color, step: int, letters: int) -> void:
	var line=""
	for word in message.split(" "):
		var candidate=word if line.is_empty() else line+" "+word
		if ThemeDB.fallback_font.get_string_size(candidate,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>width and not line.is_empty():
			tx(p,line.left(maxi(0,letters)),size,color)
			letters-=line.length()+1
			p.y+=step
			line=word
		else: line=candidate
	if letters>0: tx(p,line.left(letters),size,color)

## A tongue of flame from the companion to whatever is being lit.
func draw_breath() -> void:
	if breath.is_empty(): return
	var shift=bounds.position-camera_origin()
	var from=companion_pos+Vector2(player_face*16,-26)+shift
	var to:Vector2=breath.to+shift
	var a:float=sin(clampf(breath.age/.7,0,1)*PI)
	var reach=clampf(breath.age/.16,0,1)
	for layer in range(3):
		for i in range(22):
			var u=fposmod(i/22.0+breath.age*2.6,1.0)*reach
			var pt=from.lerp(to,u)+Vector2(sin(i*4.2+breath.age*30),cos(i*3.1+breath.age*26))*(3+9*u)
			Woodland.glow(self,world.glow,pt,Vector2.ONE*(14+34*u)*[1.7,1.1,.55][layer],Color([Color(.95,.20,.05),Color(1,.50,.12),Color(1,.93,.62)][layer],[.35,.6,.85][layer]*a))

func draw_world_view() -> void:
	var cam=camera_origin()
	if in_vault:
		vault.marks=model.marks
		vault.draw(self,cam,hero,elapsed,bounds,{"companion":companion_pos,"direction":world_direction,"moving":world_moving and mode=="vault","snake_moving":small_moving and mode=="vault","walk_time":walk_time,"facing":player_face,"focus":near_site() if mode=="vault" else {}},world.glow,world.ground_shadow)
		draw_breath()
		draw_texture_rect(vignette,bounds,false)
		return
	flora_layer.place(cam,bounds,world.detail_batches)
	ground_layer.place(cam,bounds,World.SIZE)
	world.draw(self,cam,hero,elapsed,model.looted,model.stage,bounds,{"companion":companion_pos if model.has_companion() else Vector2(-9999,-9999),"direction":world_direction,"moving":world_moving and mode=="hub","walk_time":walk_time,"fire":model.fire,"facing":player_face,"dust":dust,"focus":near_site() if mode=="hub" else {}})
	draw_dusk()
	draw_storm()
	draw_breath()
	draw_texture_rect(vignette,bounds,false)

func draw_bark() -> void:
	if bark.is_empty(): return
	var at=companion_pos-camera_origin()+bounds.position-Vector2(0,134)
	var wide=ThemeDB.fallback_font.get_string_size(bark,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x+30.0
	at.x=clampf(at.x,bounds.position.x+wide*.5+12,bounds.end.x-wide*.5-12)
	at.y=maxf(at.y,bounds.position.y+128)
	var box=Rect2(at.x-wide*.5,at.y-19,wide,37)
	panel(box,Color(.05,.13,.17,.93),Color("#7cc7e8"),12)
	Art.poly(self,[Vector2(at.x-7,box.end.y-1),Vector2(at.x+7,box.end.y-1),Vector2(at.x,box.end.y+9)],Color("#7cc7e8"))
	ct(Vector2(at.x,at.y+6),bark,18,Color("#d8f4ff"))

func draw_hub() -> void:
	draw_world_view()
	draw_guide()
	draw_bark()
	# Compact HUD leaves the scenery unobstructed.
	panel(Rect2(bounds.position+Vector2(19,18),Vector2(382,82)),Color(.035,.09,.10,.91),Color("#58756b"),9)
	tx(bounds.position+Vector2(36,44),vault.title() if in_vault else "BRACKENREACH" if hero.x<1260 else "THE WILDS",20,GOLD)
	tx(bounds.position+Vector2(36,69),"HP %d / %d" % [model.hp,model.max_hp()],18)
	Art.bar(self,Rect2(bounds.position+Vector2(36,78),Vector2(170,12)),float(model.hp)/model.max_hp(),MINT if model.hp*4>model.max_hp() else RED.lerp(Color("#ffb09a"),.5+.5*sin(elapsed*5.0)))
	tx(bounds.position+Vector2(221,69),"%d core%s  ·  %d coins" % [model.cores,"" if model.cores==1 else "s",model.coins],18,GOLD)
	# Size the banner to its text so it covers as little scenery as possible.
	var goal=objective()
	var goal_w=minf(ThemeDB.fallback_font.get_string_size(goal,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x,550.0)+36.0
	panel(Rect2(640-goal_w*.5,bounds.position.y+18,goal_w,62),Color(.035,.09,.10,.80),Color(.35,.46,.42,.7),9)
	ct(Vector2(640,bounds.position.y+39),"THE SERPENT'S DEBT  ·  DAY %d" % Quests.DAYS.get(model.prologue,1) if model.in_prologue() else "WHAT THE SENTINEL KEPT" if model.in_ruin() else "WHAT THE RIVER REMEMBERS" if model.in_tide() else "WHAT THE ROOTS ANSWER" if model.in_roots() else "WHAT THE BELL COUNTS" if model.in_bell() else "OBJECTIVE",13,GOLD)
	ct(Vector2(640,bounds.position.y+66),goal,fit_caption(goal,550,19),TEXT)
	button(Rect2(bounds.end.x-251,bounds.position.y+18,108,61),"Terminal","terminal")
	button(Rect2(bounds.end.x-135,bounds.position.y+18,112,61),"Menu","title")
	if not in_vault: draw_minimap()
	if settings.show_fps:
		var fps=Engine.get_frames_per_second()
		tx(Vector2(bounds.end.x-83,bounds.position.y+284),"%d FPS" % fps,15,MINT if fps>=50 else GOLD)
	draw_joystick()
	var item=near_site()
	if not item.is_empty():
		# One prompt above the action thumb; the middle of the view stays clear.
		var spot=thumb_spots().interact
		var kind=[item.icon,item.verb] if item.type in ["quest","vault"] else {"pickup":["pouch","Collect"],"encounter":["sword","Fight"]}.get(item.type,["door","Enter"])
		var info:String=item.get("desc","Approach carefully." if item.type=="encounter" else "Inspect this find.")
		var wide=clampf(maxf(ThemeDB.fallback_font.get_string_size(info,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,150.0)+36.0,190.0,390.0)
		var card=Rect2(safe.position.x if settings.left_handed else safe.end.x-wide,spot[0].y-spot[1]-88,wide,68)
		panel(card,Color(.025,.07,.09,.88),Color("#8c9674"),10)
		ct(Vector2(card.get_center().x,card.position.y+28),item.name,21,GOLD)
		ct(Vector2(card.get_center().x,card.position.y+53),info,fit_caption(info,wide-24,17),DIM)
		action_button("interact",kind[0],kind[1],true,true)
	if in_vault and below=="cave" and model.marks.get("e_quiet",false)==true:
		var spot=thumb_spots().small
		Touch.round_button(self,spot[0],spot[1],"small","SWITCH" if vault.steer or vault.away else "SMALL",vault.steer,true,false)
		if not touch_mode: Touch.key_badge(self,spot[0]-Vector2(0,spot[1]-2),settings.bindings.label("command"))
		hits.append({"rect":Rect2(),"center":spot[0],"radius":spot[1],"action":"small","enabled":true})
	if touch_mode:
		if model.training==0: ct(joy_center()+Vector2(0,stick_radius()+34),"Drag anywhere on this side",17,TEXT)
	elif model.victories==0:
		var b=settings.bindings
		draw_hints([[" ".join([b.label("up"),b.label("left"),b.label("down"),b.label("right")]),"Move"],[b.label("interact"),"Interact"],[b.label("terminal"),"Terminal"],["Esc","Menu"]])
	if hero.x<1200 and not in_vault and not model.in_prologue() and not model.fire and model.count_item("core_ember")<2 and model.training>0:
		panel(Rect2(bounds.position+Vector2(22,120),Vector2(237,37)),Color(.04,.08,.09,.8),Color("#657b68"),6)
		tx(bounds.position+Vector2(35,145),"Wilds → cross the bridge",17,MINT)

func draw_facility() -> void:
	backdrop(.10)
	draw_rect(Rect2(bounds.position.x,88,bounds.size.x,bounds.end.y-88),Color(0.025,0.06,0.09,.67))
	panel(Rect2(40,117,785,561),Color(.064,.126,.15,.96),Color("#60766d"))
	panel(Rect2(851,117,389,561),Color(.07,.133,.16,.96),Color("#60766d"))
	match mode:
		"arena":
			heading("BRACKENREACH / FACILITY", "Training arena", "Practice before risking your life.")
			tx(Vector2(74,177),"Sparring challenge",35)
			text_wrap(Vector2(74,225),"A training construct teaches distance, attack timing, and defense. Victory earns bond resonance and coins. Your real health is protected.",700,24,DIM,34)
			Rig.hero(self,Vector2(290,560),.86,1,BattleArt.stance(elapsed),elapsed)
			Rig.beast(self,"construct",Vector2(575,560),.78,-1,Rig.beast_idle(elapsed),elapsed)
			button(Rect2(74,594,714,60),"Begin sparring","train",true)
		"mentor":
			heading("BRACKENREACH / FACILITY","Master Ivara","The blade is an extension of intent.")
			tx(Vector2(74,174),"Counter technique",35)
			text_wrap(Vector2(74,224),"A trained summoner can punish an attack by guarding just before impact. Holding guard drains stamina. Heavy attacks break guards; evade those.",700,24,DIM,34)
			var lesson=BattleArt.stance(elapsed)
			lesson.merge({"near":-.50,"near_knee":.62,"far":.55,"far_knee":.55,"arm":.62,"fore":-.35,"blade":-1.62,"off_arm":.75,"off_fore":-.45},true)
			Rig.hero(self,Vector2(410,570),1.0,1,lesson,elapsed)
			button(Rect2(74,594,714,60),"Technique mastered" if model.counter else "Learn counter  ·  1 arena win","learn",true,model.training>=1 and not model.counter)
		"lab":
			heading("BRACKENREACH / FACILITY","Research laboratory","Affinity development")
			tx(Vector2(74,170),"Fire affinity",32)
			tx(Vector2(74,207),"Fire cores: %d  ·  Bond: %d" % [model.count_item("core_ember"),model.bond],23,GOLD)
			text_wrap(Vector2(74,249),"Study one Fire core without consuming it. Awakening needs two Fire cores, ten bond and a field victory. Practice, then raise your mastery cap.",700,21,DIM,28)
			button(Rect2(74,338,714,55),"Core analyzed" if model.studied else "Bring a companion first" if not model.has_companion() else "Analyze Fire core  ·  requires 1","study",false,model.can_study())
			button(Rect2(74,402,714,55),"Fire awakened" if model.fire else "Awaken Fire  ·  2 Fire cores / 10 bond","awaken",true,model.can_awaken())
			var breakthrough_label = "Mastery cap %d → %d  ·  %d Fire cores" % [model.fire_cap,model.fire_cap+20,model.breakthrough_cost()]
			if not model.fire: breakthrough_label="Breakthrough locked until awakening"
			elif model.fire_cap>=100: breakthrough_label="Maximum mastery cap unlocked"
			button(Rect2(74,466,714,55),breakthrough_label,"breakthrough",false,model.can_breakthrough())
			button(Rect2(74,530,714,55),"Calibrate %d legacy cores → Fire" % model.count_item("core_legacy"),"calibrate",false,model.count_item("core_legacy")>0)
			button(Rect2(74,594,714,55),"Equipment workshop","forge",true)
		"forge":
			heading("BRACKENREACH / LAB","Equipment workshop","Upgrade your equipment")
			tx(Vector2(74,170),"Materials: %d twigs  ·  %d coins" % [model.count_item("twig"),model.coins],27,GOLD)
			for i in range(2):
				var slot="blade" if i==0 else "armour"
				var tier: int=model.get(slot)
				var y=225+i*205
				tx(Vector2(74,y),"%s  ·  Tier %d" % [slot.capitalize(),tier],31)
				tx(Vector2(74,y+40),"Sword strike damage: %d" % (13+tier*3) if i==0 else "Incoming damage reduction: %d%%" % ((tier-1)*12),23,DIM)
				var cost:Dictionary=model.gear_cost(slot)
				var label="Maximum tier" if cost.is_empty() else "Upgrade to tier %d  ·  %d twigs + %d coins" % [tier+1,cost.twig,cost.coins]
				button(Rect2(74,y+75,714,60),label,slot,true,model.can_upgrade_gear(slot))
		"heal":
			heading("BRACKENREACH / FACILITY","Infirmary","Recovery is part of the journey.")
			tx(Vector2(74,181),"Vitality and injuries",34)
			text_wrap(Vector2(74,229),"Treatment restores health and removes injuries. Herbs accelerate recovery. Leave before completion to cancel without spending anything.",700,23,DIM,32)
			tx(Vector2(74,335),"Health: %d / %d    ·    Injuries: %d" % [model.hp,model.max_hp(),model.injury],25)
			Art.bar(self,Rect2(74,352,714,18),model.hp/float(model.max_hp()),MINT)
			if not treatment_kind.is_empty():
				tx(Vector2(74,434),"Treating... %.1f seconds" % treatment_remaining,27,MINT)
				Art.bar(self,Rect2(74,460,714,25),1.0-treatment_remaining/Progress.TREATMENT_SECONDS[treatment_kind],MINT)
				button(Rect2(74,594,714,60),"Cancel treatment","return")
			else:
				button(Rect2(74,406,714,66),"Standard treatment  ·  8 coins / 6s","standard",false,model.can_treat("standard"))
				button(Rect2(74,485,714,66),"Herbal treatment  ·  8 coins + 1 herb / 1.5s","herb",true,model.can_treat("herb"))
				button(Rect2(74,564,714,66),"Charity treatment  ·  free / 10s","charity",false,model.can_treat("charity"))
		"guide":
			heading("BRACKENREACH / PERSONAL","Field guide","What the Wilds hold, and how to grow")
			tx(Vector2(74,162),"CREATURES AND CORES",17,GOLD)
			var entries=[["thornback",EARTH_DOT,"Thornback","Earth cores. Any core heals; save Fire for the lab."],
				["cinderback",FIRE_DOT,"Cinderback","Fire cores. Returns about 50 seconds after a win."],
				["sentinel",FIRE_DOT,"Ember Sentinel","Boss, once only. 3 Fire cores. Needs Fire mastery 10."]]
			for i in range(entries.size()):
				var y=202+i*66
				Rig.beast(self,entries[i][0],Vector2(116,y+34),.24 if i<2 else .28,1,Rig.beast_idle(elapsed,i),elapsed)
				draw_circle(Vector2(184,y+4),6,entries[i][1])
				if i==2: draw_arc(Vector2(184,y+4),10,0,TAU,28,FIRE_DOT,2,true)
				tx(Vector2(204,y+11),entries[i][2],22)
				tx(Vector2(204,y+36),entries[i][3],17,DIM)
			Art.line(self,Vector2(74,404),Vector2(788,404),Color("#415b58"),1)
			tx(Vector2(74,434),"RAISING FIRE MASTERY",17,GOLD)
			text_wrap(Vector2(74,464),"Hit with Ember in a fight you win: +3 per hit in the Wilds, +2 in training. Mastery stops at each cap (20, 40, 60, 80). Raise it at the Research lab for 1, 2, 3, then 4 Fire cores.",704,19,TEXT,27)
			tx(Vector2(74,566),"IN A FIGHT",17,GOLD)
			text_wrap(Vector2(74,596),"Tap Guard just before each hit; perfect timing restores stamina. "+("" if model.lightning else "Tap again for each combo hit. ")+"Evade heavy attacks. "+("If the ground shakes, raise Stone and guard. "+("If something gathers light, Jolt it. " if model.lightning else "")+"Heal with Earth cores; tap the core name to switch." if model.earth else "Heal with Earth cores and save Fire: tap the core name to switch."),704,19,TEXT,27)
		"inventory":
			heading("BRACKENREACH / PERSONAL","Satchel","Resources and materials")
			tx(Vector2(74,171),"Cores",32)
			var ids=["core_ember","core_water","core_earth","core_lightning","core_legacy","twig","herb"]
			var uses=["Fire awakening, mastery or emergency healing","Emergency healing now, a higher Water cap later","Emergency healing now, a higher Earth cap later","Emergency healing now, a higher Lightning cap later","Calibrate at lab or use for emergency healing","Upgrade sword and armour","Accelerate treatment at the infirmary"]
			for i in range(ids.size()):
				var y=212+i*65
				tx(Vector2(74,y),Items.item_name(ids[i]),26)
				tx(Vector2(678,y),"× %d" % model.count_item(ids[i]),25,GOLD)
				tx(Vector2(74,y+25),uses[i],18,DIM)
				Art.line(self,Vector2(74,y+36),Vector2(788,y+36),Color("#415b58"),1)
		"terminal":
			heading("BRACKENREACH / PERSONAL","Summoner terminal","Offline mission and progress tracker")
			tx(Vector2(74,170),"Active mission",33)
			text_wrap(Vector2(74,218),objective(),708,26,GOLD,36)
			tx(Vector2(74,319),"AFFINITY PROGRESS",18,GOLD)
			var status="Unawakened" if not model.fire else ("Mastered" if model.ember_complete() else "Awakened · training")
			tx(Vector2(74,356),"Fire   •   "+status,26,TEXT)
			tx(Vector2(660,356),"%d / 100" % model.mastery,22,MINT)
			Art.bar(self,Rect2(74,370,714,17),model.mastery/100.0,Color("#ff9960"))
			tx(Vector2(74,422),"Ember Sentinel: "+("Defeated" if model.stage>=4 else "Not defeated"),23,MINT if model.stage>=4 else DIM)
			if model.stage>=4: button(Rect2(618,398,170,38),"Watch again","replay_finale")
			if model.played>=0: tx(Vector2(430,535),"Time played: "+model.play_time(),23)
			tx(Vector2(74,463),"Water   •   Awakened   %d / %d" % [model.water_mastery,Progress.WATER_CAP] if model.water else "Water: something waits beneath the river" if model.in_tide() else "Water / further affinities: not yet awakened",21,Color("#8fdcf2") if model.water else DIM)
			if model.earth: tx(Vector2(430,463),"Earth   •   Awakened   %d / %d" % [model.earth_mastery,Progress.EARTH_CAP],21,Color("#d9b27c"))
			elif model.in_roots(): tx(Vector2(430,463),"Earth: the roots haven't answered yet",19,DIM)
			if model.lightning: tx(Vector2(430,496),"Lightning   •   Awakened   %d / %d" % [model.lightning_mastery,Progress.LIGHTNING_CAP],21,Color("#c9bcff"))
			elif model.in_bell(): tx(Vector2(430,496),"Lightning: that bell has started again",19,DIM)
			tx(Vector2(74,496),"Fire mastery cap: %d" % model.fire_cap,20,GOLD)
			tx(Vector2(74,535),"Expedition victories: %d" % model.victories,23)
			tx(Vector2(74,576),"Training victories: %d" % model.training,23)
			button(Rect2(74,594,350,60),"Satchel  ·  %d core%s" % [model.cores,"" if model.cores==1 else "s"],"inventory",true)
			button(Rect2(438,594,350,60),"Field guide","guide")
	draw_stats()

func draw_stats() -> void:
	tx(Vector2(879,163),model.display_player(),fit_caption(model.display_player(),330,23),GOLD)
	var paired:bool=model.has_companion()
	if paired: Rig.snake(self,Vector2(1045,266),.62 if model.fire else .78,1,model.fire,elapsed)
	else: Rig.hero_front(self,Vector2(1045,284),.44,false,false,0.0,elapsed)
	ct(Vector2(1045,308),model.display_beast() if paired else "No companion yet",fit_caption(model.display_beast(),335,29) if paired else 23)
	var standing:String="Night watch, first patrol" if not paired else "Rank %s   •   %s" % ["E" if model.fire else "F","Fire + Water + Earth + Lightning" if model.lightning else "Fire + Water + Earth" if model.earth else "Fire + Water" if model.water else "Fire" if model.fire else "Dormant"]
	ct(Vector2(1045,340),standing,fit_caption(standing,340,19),DIM)
	Art.line(self,Vector2(879,364),Vector2(1212,364),Color("#4c6866"),1)
	for i in range(7):
		var row = [["Vitality","%d / %d" % [model.hp,model.max_hp()]],["Cores",str(model.cores)],["Coins",str(model.coins)],["Bond",str(model.bond)],["Fire mastery","%d/100" % model.mastery],["Blade","Tier %d" % model.blade],["Armour","Tier %d" % model.armour]][i]
		tx(Vector2(879,403+39*i),row[0],20,DIM)
		var w = ThemeDB.fallback_font.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		tx(Vector2(1212-w,403+39*i),row[1],20,TEXT)

## Two cores circle a small dark snake, fall inward, and are taken in.
func _awakening_place(dim: float) -> void:
	if awaken_kind=="earth":
		Cave.cave_arena(self,bounds,elapsed,world.glow,true)
		draw_rect(bounds,Color(.04,.03,.02,dim))
		return
	if awaken_kind=="lightning":
		Hall.hall_arena(self,bounds,elapsed,world.glow)
		draw_rect(bounds,Color(.03,.03,.07,dim))
		return
	if awaken_kind!="water":
		backdrop(dim)
		return
	Vault.arena(self,bounds,elapsed,world.glow,true)
	draw_rect(bounds,Color(.01,.03,.06,dim))

## Water borrows the same light with red and blue exchanged.
## Earth keeps its warmth, but turns it to ochre and moss.
func _hue(c: Color) -> Color:
	# Lightning is violet at its edges and white in the middle.
	if awaken_kind=="lightning": return Color(c.r*.66+c.b*.30,c.g*.66+c.b*.22+c.r*.08,maxf(c.r,c.b),c.a)
	if awaken_kind=="earth": return Color(c.r*.84,lerpf(c.g,c.r,.34)*.86,lerpf(c.b,c.g,.30)*.74,c.a)
	return Color(c.b,lerpf(c.g,1.0,.18),c.r,c.a) if awaken_kind=="water" else c

func _draw_offering(p: Vector2, u: float) -> void:
	_awakening_place(.45+.30*u)
	var heat=smoothstep(.35,1.0,u)
	Woodland.glow(self,world.glow,p+Vector2(0,40),Vector2(420,340)*(1.0+heat),_hue(Color(1,.48,.16,.10+.55*heat)))
	draw_set_transform(p+Vector2(0,104),0.0,Vector2(1,.30))
	for i in range(3): draw_arc(Vector2.ZERO,150-i*16,0,TAU,72,_hue(Color(1,.72,.40,.55-.15*i)),3.0,true)
	draw_set_transform(Vector2.ZERO)
	# It trembles as the fire finds it, and its scales begin to glow.
	var shiver=Vector2(sin(elapsed*47.0),0)*3.0*heat
	Rig.snake(self,p+Vector2(0,98)+shiver,1.35,1,awaken_kind!="ember",elapsed,1.0+heat,0.0,Color.WHITE.lerp(_hue(Color(3.2,1.7,.9)),heat))
	var far=lerpf(230.0,0.0,ease(clampf((u-.15)/.80,0,1),2.4))
	# Earth and Lightning come from one great core that was won together.
	for i in range(1 if awaken_kind in ["earth","lightning"] else 2):
		var a=i*PI+u*u*13.0
		for k in range(9):
			var tail=a-k*.09*(.4+u)
			var spot=p+Vector2(cos(tail)*far,sin(tail)*far*.42+10)
			Woodland.glow(self,world.glow,spot,Vector2.ONE*(92-k*8),_hue(Color(1,.55,.20,.42*(1.0-k/9.0))))
		var core=p+Vector2(cos(a)*far,sin(a)*far*.42+10)
		Art.poly(self,[core+Vector2(0,-22),core+Vector2(16,-4),core+Vector2(0,20),core+Vector2(-16,-4)],_hue(Color("#c8682c")))
		Art.poly(self,[core+Vector2(0,-22),core+Vector2(16,-4),core,core+Vector2(-16,-4)],_hue(Color("#ffc873")))
	for i in range(40):
		var w=fposmod(i*.618+elapsed*(.35+heat),1.0)
		var from=Vector2.from_angle(i*2.4)*(300.0*(1.0-w))
		draw_circle(p+Vector2(from.x,from.y*.6+20),2.4*w+.5,_hue(Color(1,.70,.32,w*heat)))
	draw_texture_rect(vignette,bounds,false)
	ct(Vector2(640,560),"The river comes up to meet %s." % model.display_beast() if awaken_kind=="water" else "The core opens." if awaken_kind=="earth" else "The core won't wait to be opened." if awaken_kind=="lightning" else "The cores open.",27,Color(TEXT,clampf(u*4,0,1)*(1.0-smoothstep(.40,.52,u))))
	ct(Vector2(640,560),({"water":"%s drinks.","earth":"%s holds on.","lightning":"%s says: come in."}.get(awaken_kind,"%s does not look away.")) % model.display_beast(),27,Color(GOLD,smoothstep(.52,.64,u)))
	draw_rect(bounds,_hue(Color(1,.90,.70,smoothstep(.90,1.0,u))))

func draw_awakening() -> void:
	var p = Vector2(640,318)
	if awaken_age<AWAKEN_FLASH:
		_draw_offering(p,awaken_age/AWAKEN_FLASH)
		return
	_awakening_place(.45)
	for i in range(7):
		draw_arc(p,70+i*23,elapsed*.6+i,elapsed*.6+i+TAU*.85,80,_hue(Color(1,.56,.23,.4-i*.035)),3,true)
	for i in range(77):
		var a = i*2.39996+elapsed*.7
		var r = 50+fposmod(i*39.0+elapsed*38,150)
		draw_circle(p+Vector2(cos(a),sin(a))*r,2.5,_hue(Color(1,.5+(i%3)*.15,.22,.55)))
	Woodland.glow(self,world.glow,p,Vector2(560,460),_hue(Color(1,.48,.16,.42)))
	Rig.snake(self,p+Vector2(0,98),1.35,1,true,elapsed,1.0,.12+.12*sin(elapsed*1.3))
	ct(Vector2(640,459),"AFFINITY AWAKENED",19,GOLD)
	ct(Vector2(640,519),{"water":"Water","earth":"Earth","lightning":"Lightning"}.get(awaken_kind,"Fire"),57)
	ct(Vector2(640,561),{"water":"Every wound is healed  •  %s learned Tide","earth":"Every wound is healed  •  %s learned Stone and Small","lightning":"Every wound is healed  •  %s learned Jolt and Spark"}.get(awaken_kind,"%s can now fight beside you  •  Ember unlocked") % model.display_beast(),23,TEXT)
	button(Rect2(453,620,374,60),"Continue","return",true)
	var flash=1.0-smoothstep(0.0,.9,awaken_age-AWAKEN_FLASH)
	if flash>0.0: draw_rect(bounds,_hue(Color(1,.90,.70,flash)))

func in_cave() -> bool:
	return in_vault and below=="cave" or round_kind in ["Rootbound Thornback","Stoneback","Stone Coil","Hollow Warden"]

func draw_battlefield() -> void:
	# Stand the fighters above the thumbs.
	var kick=(BattleArt.shake(duel) if settings.shake else Vector2.ZERO)-Vector2(0,FIGHT_LIFT)
	# Zoom about the fighters: closer when they trade blows, wide at range.
	# Scaling about a point inside the view always keeps the painting covered.
	var pivot=Vector2((duel.visual_player_x()+duel.enemy_x)*.5,566)
	BattleArt.frame=Transform2D(0.0,pivot+kick)*Transform2D(Vector2(fight_zoom,0),Vector2(0,fight_zoom),Vector2.ZERO)*Transform2D(0.0,-pivot)
	draw_set_transform_matrix(BattleArt.frame)
	# Overscan hides the picture edge while the camera kicks.
	if in_hall(): Hall.hall_arena(self,bounds.grow_individual(14,14,14,14+FIGHT_LIFT),elapsed,world.glow,round_kind=="The Proctor")
	elif in_cave(): Cave.cave_arena(self,bounds.grow_individual(14,14,14,14+FIGHT_LIFT),elapsed,world.glow,round_kind=="Hollow Warden")
	elif in_vault or round_kind in ["Vault Sentry","Stone Watcher","Hollow Thornback"]: Vault.arena(self,bounds.grow_individual(14,14,14,14+FIGHT_LIFT),elapsed,world.glow,in_vault and below=="tide")
	else: Woodland.arena(self,bounds.grow_individual(14,14,14,14+FIGHT_LIFT),elapsed)
	var p = Vector2(duel.visual_player_x(),548)
	var e = Vector2(duel.enemy_x,548)
	var f = duel.direction()
	BattleArt.partner(self,duel,elapsed,bounds)
	BattleArt.warning_ground(self,duel)
	moon_shadow(p,105)
	if duel.sunk: pass
	elif not is_finale() or result_elapsed<BattleArt.BURST: moon_shadow(e,330 if round_kind=="Hollow Warden" else 235 if round_kind in ["Ember Sentinel","Elder Thornback","Vault Sentry","Stone Watcher","Hollow Thornback","Drowned Husk","Silt Stalker","Tide Warden","Rootbound Thornback","Stoneback","Stone Coil","Trial Construct","Steeple Ram","Wound Construct","The Proctor"] else 170)
	BattleArt.beast(self,e,duel,elapsed,result_elapsed if mode=="result" else 0.0)
	var mouth=BattleArt.companion(self,p,f,duel,elapsed)
	BattleArt.hero(self,p,duel,elapsed,result_elapsed if mode=="result" else 0.0)
	BattleArt.shell(self,e,duel,elapsed)
	BattleArt.stone_skin(self,p,duel,elapsed)
	BattleArt.fire_stream(self,mouth,duel)
	BattleArt.tide_wave(self,duel,elapsed)
	BattleArt.jolt_arc(self,mouth,duel,elapsed)
	BattleArt.kestrel(self,duel,elapsed)
	BattleArt.effects(self,duel)
	Woodland.arena_mist(self,world.glow,bounds.grow(14),elapsed)
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(vignette,bounds,false)

func draw_fight_controls() -> void:
	draw_joystick()
	if not touch_mode: draw_hints([["%s / %s" % [settings.bindings.label("left"),settings.bindings.label("right")],"Move"],["Click","Also strikes"]])
	var free:bool=not duel.guard and duel.evade<=0
	action_button("strike","sword","STRIKE",true,free and duel.stamina>=16,duel.attack_cd/.67)
	action_button("guard","shield","GUARD",false,true)
	action_button("evade","evade","EVADE",false,duel.stamina>=25 and duel.evade<=0,duel.evade/.38)
	if duel.companion: draw_element_button()
	if round_kind!="Training":
		var spot=thumb_spots().heal_core
		action_button("heal_core","heal","%d left" % (duel.CORE_LIMIT-duel.core_uses),false,duel.can_use_core(selected_core),duel.core_cd/duel.CORE_COOLDOWN)
		var caption="%s ×%d%s" % [Items.item_name(selected_core),model.count_item(selected_core),key_hint("cycle_core")]
		button(Rect2(spot[0].x+spot[1]+18 if settings.left_handed else spot[0].x-spot[1]-206,spot[0].y-23,188,46),caption,"cycle_core",false,model.cores>0)
	var out=Rect2(safe.position.x+6,112,150 if touch_mode else 190,46)
	button(out,"Hold: retreat" if touch_mode else "Hold %s: retreat" % settings.bindings.label("retreat"),"retreat")
	if retreat_held>0.0: Art.bar(self,Rect2(out.position+Vector2(0,50),Vector2(out.size.x,9)),retreat_held/Touch.RETREAT_HOLD,RED)

## How far an element still is from being usable, 0 when it is ready.
func element_cooldown(id: String) -> float:
	return {"ember":duel.spell_cd/3.2,"water":duel.tide_cd/duel.TIDE_COOLDOWN,"earth":duel.stone_cd/duel.STONE_COOLDOWN,"lightning":duel.jolt_cd/duel.JOLT_COOLDOWN}.get(id,0.0)

## One button for every element: tap uses the ready one, a flick picks another.
func draw_element_button() -> void:
	var spot=thumb_spots().element
	var at:Vector2=spot[0]
	var scale:float=settings.button_size
	hits.append({"rect":Rect2(),"center":at,"radius":spot[1],"action":"element","enabled":true})
	if loadout().is_empty():
		Touch.round_button(self,at,spot[1],"lock","LOCKED",false,false,false)
		if not touch_mode: Touch.key_badge(self,at-Vector2(0,spot[1]-2),settings.bindings.label("command"))
		return
	var kit:Dictionary=ELEMENTS[ready_element]
	var held:bool=element_index!=-99
	var waiting:bool=queued_time>0.0 and queued_action==kit.action
	Touch.round_button(self,at,spot[1],kit.icon,kit.label,false,combat_ready(kit.action),held or waiting,element_cooldown(ready_element))
	var list=loadout()
	# With company on the rim, the button's own key moves out of the way.
	if not touch_mode: Touch.key_badge(self,at+(Vector2(-.74,.74)*(spot[1]+8) if list.size()>3 else Vector2(0,(spot[1]+6)*(1.0 if list.size()>1 else -1.0))),settings.bindings.label(kit.action))
	if list.size()<2: return
	if touch_mode and not held and model.marks.get("flicked",false)!=true:
		# Shown until it has been done once.
		var card=Rect2(at+Vector2(-spot[1]-306 if not settings.left_handed else spot[1]+36,-26),Vector2(270,52))
		panel(card,Color(.06,.12,.14,.90),GOLD,9)
		ct(card.get_center()+Vector2(0,7),"Hold, then flick to change",19,TEXT)
	var way=element_flick() if held else -1
	var open:bool=held and (element_age>=Touch.PETAL_DELAY or way>=0)
	if open: draw_circle(at,(Touch.PETAL_REACH+Touch.PETAL_SIZE+8)*scale,Color(.02,.05,.06,.62))
	if open: Touch.round_button(self,at,spot[1],kit.icon,kit.label,false,combat_ready(kit.action),true,element_cooldown(ready_element))
	for i in range(list.size()):
		var id:String=list[i]
		var usable:bool=combat_ready(ELEMENTS[id].action)
		if open:
			var p=Touch.petal(at,i,scale)
			# The lowest one stays on the screen, even if it sits a little closer.
			p.y=minf(p.y,bounds.end.y-Touch.PETAL_SIZE*scale-5.0)
			draw_line(at+Touch.PETALS[i]*spot[1],p,Color(1,.90,.68,.35),3,true)
			Touch.round_button(self,p,Touch.PETAL_SIZE*scale*(1.16 if i==way else 1.0),ELEMENTS[id].icon,ELEMENTS[id].label,i==way,true,false,element_cooldown(id))
			continue
		if id==ready_element: continue
		# Resting, the others sit on the rim in the direction that picks them.
		var small=at+Touch.PETALS[i]*(spot[1]+5*scale)
		var size=15.0*scale
		# Stone is what a quake asks for, so its place on the rim calls out.
		var urgent:bool=duel.quaking and id=="earth" and duel.stone_cd<=0 or duel.gathering and id=="lightning" and duel.jolt_cd<=0
		if urgent:
			size*=1.35+.18*sin(elapsed*14.0)
			draw_circle(small,size+7,Color(1,.72,.34,.40))
		draw_circle(small,size+2,Color(0,0,0,.55))
		draw_circle(small,size,Color(.10,.19,.22,.96))
		draw_arc(small,size,0,TAU,28,Color(1,.90,.68,.85 if usable else .30),1.8,true)
		Touch.draw_icon(self,ELEMENTS[id].icon,small,size*1.55,Color.WHITE if usable else Color(.6,.64,.66,.55))
		if not touch_mode: Touch.key_badge(self,small+Touch.PETALS[i]*24,settings.bindings.label(ELEMENTS[id].action))

func draw_hints(hints: Array) -> void:
	# A single quiet line of keys along the bottom for keyboard players.
	var font=ThemeDB.fallback_font
	var total=-26.0
	for hint in hints: total+=font.get_string_size(hint[0],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+font.get_string_size(hint[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+48.0
	var x=bounds.position.x+34.0
	var y=bounds.end.y-34.0
	panel(Rect2(x-16,y-22,total+32,44),Color(.03,.08,.10,.82),Color(.35,.46,.42,.6),9)
	for hint in hints:
		var wide=maxf(26.0,font.get_string_size(hint[0],HORIZONTAL_ALIGNMENT_LEFT,-1,14).x+14.0)
		Touch.key_badge(self,Vector2(x+wide*.5,y),hint[0])
		tx(Vector2(x+wide+8,y+6),hint[1],16,TEXT)
		x+=wide+font.get_string_size(hint[1],HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+34.0

func draw_finale() -> void:
	hits.clear()
	var e=result_elapsed
	var burst=e-BattleArt.BURST
	# Film bars instead of health bars: the fight is over.
	var bar=62.0*smoothstep(0.0,.5,e)
	draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,bar)),Color.BLACK)
	draw_rect(Rect2(bounds.position.x,bounds.end.y-bar,bounds.size.x,bar),Color.BLACK)
	if burst>=0.0: draw_rect(bounds,Color(1,.90,.72,.72*(1.0-smoothstep(0.0,.75,burst))))
	if e<FINALE_CARD:
		if e>.6: tx(Vector2(bounds.end.x-(150 if touch_mode else 190),bounds.end.y-24),"Tap to skip" if touch_mode else "Click to skip",16,Color(TEXT,.45))
		draw_rect(bounds,Color(.02,.03,.05,smoothstep(FINALE_CARD-.7,FINALE_CARD,e)))
		return
	draw_chapter_card(e-FINALE_CARD)

func draw_chapter_card(age: float) -> void:
	backdrop(.30)
	var centre=Vector2(640,430)
	Woodland.glow(self,world.glow,centre,Vector2(1250,760),Color(1,.46,.16,.34+.04*sin(elapsed*1.3)))
	for i in range(3): draw_arc(Vector2(640,392),172+i*12,-elapsed*.05*(i+1),-elapsed*.05*(i+1)+TAU*(.92-.1*i),96,Color(1,.78,.46,[.34,.20,.12][i]),[2.5,1.6,1.2][i],true)
	for i in range(70):
		var v=fposmod(elapsed*(.05+i%4*.012)+i*.618,1.0)
		draw_circle(Vector2(bounds.position.x+fposmod(i*173.0+sin(elapsed*.4+i)*30,bounds.size.x),bounds.end.y-v*bounds.size.y),1.0+i%3*.8,Color(1,.62+.2*sin(i),.28,.75*sin(v*PI)))
	moon_shadow(Vector2(560,536),170)
	moon_shadow(Vector2(735,538),190)
	Rig.hero(self,Vector2(560,534),.98,1,Rig.idle_pose(elapsed),elapsed)
	draw_set_transform(Vector2.ZERO)
	Rig.snake(self,Vector2(752,544),.92,1,model.fire,elapsed)
	draw_set_transform(Vector2.ZERO)
	Woodland.arena_mist(self,world.glow,bounds,elapsed)
	draw_texture_rect(vignette,bounds,false)
	# Shade the sky so the moon never sits behind the title.
	var top=bounds.position
	var ink=Color(.015,.03,.05,.88)
	for band in [[top.y,150.0,ink,ink],[150.0,250.0,ink,Color(ink,0.0)]]:
		draw_polygon(PackedVector2Array([Vector2(top.x,band[0]),Vector2(bounds.end.x,band[0]),Vector2(bounds.end.x,band[1]),Vector2(top.x,band[1])]),PackedColorArray([band[2],band[2],band[3],band[3]]))
	# Lettering arrives in three beats: chapter, title, then the record.
	var one=smoothstep(.2,.8,age)
	var two=smoothstep(.7,1.5,age)
	var three=smoothstep(1.5,2.2,age)
	ct(Vector2(640,72),"C H A P T E R   O N E   C O M P L E T E",20,Color(GOLD,one))
	ct(Vector2(640,146+12*(1-two)),"A Spark Earned",66,Color(TEXT,two))
	for s in [-1.0,1.0]: Art.line(self,Vector2(640+s*60,174),Vector2(640+s*(60+250*two),174),Color(GOLD,.7*two),1.5)
	var facts=[[model.display_player(),"and "+model.display_beast()],["%d" % model.victories,"field victories"],["%d / 100" % model.mastery,"Fire mastery"],["%d" % model.bond,"bond"]]
	if model.played>=0: facts.append([model.play_time(),"played"])
	var w=196.0
	var left=640-(facts.size()*w+(facts.size()-1)*12)*.5
	for i in range(facts.size()):
		var box=Rect2(left+i*(w+12),556+14*(1-three),w,66)
		panel(box,Color(.04,.09,.11,.88*three),Color(GOLD,.55*three),9)
		ct(Vector2(box.get_center().x,box.position.y+30),facts[i][0],fit_caption(facts[i][0],w-20,24),Color(GOLD,three))
		ct(Vector2(box.get_center().x,box.position.y+53),facts[i][1],fit_caption(facts[i][1],w-20,16),Color(TEXT,.85*three))
	if age>1.0: button(Rect2(500,bounds.end.y-70,280,54),"Return to Brackenreach","return",true)
	var lines=result_text.split("\n")
	if not lines[0].is_empty():
		tx(Vector2(safe.position.x+8,bounds.end.y-36),lines[0].replace(" · ","  ·  "),fit_caption(lines[0],470,17),Color(MINT,three))
	if lines.size()>1 and lines[1].contains("cap"):
		var note="Raise your Fire cap at Orrin's lab"
		tx(Vector2(safe.end.x-8-ThemeDB.fallback_font.get_string_size(note,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x,bounds.end.y-36),note,17,Color(GOLD,three))
	draw_rect(bounds,Color(.02,.03,.05,1.0-smoothstep(0.0,.7,age)))

func draw_fight() -> void:
	if duel == null: return
	draw_battlefield()
	if is_finale():
		draw_finale()
		return
	draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,100-bounds.position.y)),Color(0.04,0.1,0.13,.93))
	tx(Vector2(28,29),model.display_player(),fit_caption(model.display_player(),400,20),GOLD)
	tx(Vector2(28,55),"%d / %d HP" % [maxi(0,int(duel.hp)),int(duel.max_hp)],21)
	Art.bar(self,Rect2(28,66,415,19),duel.hp/duel.max_hp,MINT)
	Art.bar(self,Rect2(28,91,415,8),duel.stamina/100.0,Color("#d2b86d"))
	if duel.warning>0:
		Art.bar(self,Rect2(520,178,240,8),duel.warning/duel.warning_total,RED if duel.heavy or duel.quaking or duel.gathering or duel.bolting else GOLD)
	ct(Vector2(640,37),round_kind.to_upper(),25)
	ct(Vector2(640,67),"THE MOCK TRIAL" if in_hall() else "FIELD COMBAT" if round_kind!="Training" else "PRACTICE",15,DIM)
	tx(Vector2(841,55),"Opponent  %d / %d" % [maxi(0,int(duel.enemy_hp)),int(duel.enemy_max)],22)
	Art.bar(self,Rect2(841,66,411,19),duel.enemy_hp/duel.enemy_max,RED)
	# The notch marks where the Sentinel's second phase begins.
	if duel.shell_max>0:
		for i in range(duel.shell_max):
			var drop=Vector2(858+i*28,104)
			draw_circle(drop,9,Color(.05,.10,.14,.9))
			if i<duel.shell: draw_circle(drop,6.5,Color("#8fdcf2"))
			draw_arc(drop,9,0,TAU,24,Color("#8fdcf2"),1.8,true)
		if duel.shell==0: Art.bar(self,Rect2(858+duel.shell_max*28,99,120,9),clampf(duel.shell_timer/duel.SHELL_BREAK,0,1),GOLD)
	if round_kind in ["Ember Sentinel","Tide Warden","Hollow Warden","The Proctor"]: draw_line(Vector2(1046,62),Vector2(1046,89),GOLD,3)
	if duel.tune.get("counts",false):
		# Four lamps under the bar, one for each number it has said.
		for i in range(4):
			var lamp=Vector2(862+i*34,107)
			var on:bool=i<duel.count_of()
			draw_circle(lamp,11,Color(.05,.08,.12,.92))
			if on: draw_circle(lamp,8,Color("#efe9ff") if i==3 else Color("#ffd98f"))
			draw_arc(lamp,11,0,TAU,26,Color("#c9bcff") if i==3 else GOLD,2,true)
			ct(lamp+Vector2(0,5),str(i+1),13,Color("#1b2030") if on else DIM)
	if duel.notice_time > 0:
		panel(Rect2(382,119,516,48),Color(.07,.13,.15,.9),RED if duel.heavy or duel.quaking or duel.gathering or duel.bolting else Color("#6c8173"))
		ct(Vector2(640,149),duel.notice,fit_caption(duel.notice,490,20),RED if duel.warning>0 else TEXT)
	if mode=="fight": draw_fight_controls()
	if mode == "result":
		hits.clear()
		if result_elapsed<.65: return
		draw_rect(bounds,Color(.02,.05,.07,.75))
		panel(Rect2(305,170,670,380),SURFACE,GOLD)
		ct(Vector2(640,232),"VICTORY" if duel.result==1 else "RETREATED",45,GOLD if duel.result==1 else RED)
		ct(Vector2(640,272),round_kind,24,DIM)
		# Loot first, then the training note in its own colour.
		var lines=result_text.split("\n")
		text_wrap(Vector2(352,322),lines[0],575,22,TEXT,30)
		if lines.size()>1: text_wrap(Vector2(352,384),lines[1],575,18 if lines[1].length()>110 else 20,MINT if lines[1].contains("+") else GOLD,26)
		button(Rect2(352,464,576,60),"Continue" if in_vault else "Return to Brackenreach","return",true)
