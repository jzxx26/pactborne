extends Node2D
const Art = preload("res://scripts/art.gd")
const BattleArt = preload("res://scripts/battle_art.gd")
const Items = preload("res://scripts/items.gd")
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
const Ground = preload("res://scripts/woodland_ground.gd")
const World = preload("res://scripts/world.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
const JOY_RADIUS = 76.0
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
var model = Progress.new()
var mode: String = "title"
var dialogue_index: int = 0
var elapsed: float = 0
var world = World.new()
var ground_layer: Ground
var hero: Vector2 = World.SPAWN
var companion_pos: Vector2 = World.SPAWN + Vector2(-36,20)
var active_encounter: String = ""
var joy_index: int = -99
var joy_value: Vector2 = Vector2.ZERO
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
var show_fps: bool = OS.is_debug_build()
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	# The dev APK targets sustainable 60 Hz on mobile instead of burning
	# resources trying to redraw the whole HUD at a 120 Hz display rate.
	if OS.has_feature("mobile"): Engine.max_fps=60
	ground_layer=Ground.new()
	add_child(ground_layer)
	ground_layer.hide()
	create_name_editor()
	update_layout()
	model.load_save()
	if not model.location.is_empty():
		hero = Vector2(float(model.location.get("x",World.SPAWN.x)),float(model.location.get("y",World.SPAWN.y))).clamp(Vector2(42,42),World.SIZE-Vector2(42,42))
	companion_pos = hero + Vector2(-36,20)
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	update_layout()
	elapsed += delta
	toast_time = maxf(0, toast_time - delta)
	if mode == "hub":
		world.step(delta)
		var axis = Vector2(_axis(KEY_D, KEY_A, KEY_RIGHT, KEY_LEFT, "right", "left"), _axis(KEY_S, KEY_W, KEY_DOWN, KEY_UP, "down", "up"))
		if axis.length() > 1: axis = axis.normalized()
		if joy_value.length() > .08: axis = joy_value
		advance_explorer(axis,delta)
	elif mode == "fight" and duel != null:
		duel.guard = Input.is_physical_key_pressed(KEY_SPACE) or _held("guard")
		var axis = _axis(KEY_D,KEY_A,KEY_RIGHT,KEY_LEFT,"right","left")
		if absf(joy_value.x)>.08: axis = joy_value.x
		duel.move_axis(axis, minf(delta,.065))
		duel.step(minf(delta,.065))
		if duel.result != 0:
			finish_duel(duel.result == 1)
	elif mode=="heal" and not treatment_kind.is_empty():
		treatment_remaining=maxf(0,treatment_remaining-delta)
		if treatment_remaining<=0:
			if model.treat(treatment_kind):
				save_game()
				notify("Health restored. All injuries treated.")
			treatment_kind=""
	elif mode=="result" and duel!=null:
		result_elapsed+=delta
		duel.advance_result_visuals(minf(delta,.065))
	queue_redraw()

func advance_explorer(axis:Vector2,delta:float) -> void:
	var previous=hero
	if axis.length_squared()>.0001:
		hero=world.advance_walk(hero,axis.limit_length(1.0),delta)
		var traveled=hero-previous
		world_direction=Woodland.walk_direction(world_direction,traveled if traveled.length_squared()>.0001 else axis)
		if absf(world_direction.x)>.1: player_face=world_direction.x
	var distance=previous.distance_to(hero)
	world_moving=distance>.01
	if world_moving: walk_time=Woodland.advance_gait(walk_time,distance)
	var follow=hero+Vector2(-player_face*38,19)
	# Exponential smoothing is independent of render frame rate.
	companion_pos=companion_pos.lerp(follow,1.0-exp(-5.0*minf(delta,.15)))

func update_layout() -> void:
	var size = get_viewport_rect().size
	if size!=layout_size:
		layout_size=size
		var offset=(size-Vector2(1280,720))*.5
		position=offset
		bounds=Rect2(-offset,size)
	if mode in ["name_player","name_beast"]:
		update_name_layout()

func joy_center() -> Vector2:
	return Vector2(bounds.position.x+125,bounds.end.y-130)

func _axis(positive: int, negative: int, positive2: int, negative2: int, p: String, n: String) -> float:
	return float(int(Input.is_physical_key_pressed(positive) or Input.is_physical_key_pressed(positive2) or _held(p)) - int(Input.is_physical_key_pressed(negative) or Input.is_physical_key_pressed(negative2) or _held(n)))

func _held(action: String) -> bool:
	return action in holds.values() or mouse_hold == action

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press_at(to_local(event.position), event.index)
		else:
			holds.erase(event.index)
			if joy_index == event.index: reset_joy()
	elif event is InputEventScreenDrag:
		if event.index == joy_index: update_joy(to_local(event.position))
	elif event is InputEventMouseMotion:
		if joy_index == -1: update_joy(to_local(event.position))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		if event.pressed:
			_press_at(to_local(event.position), -1)
		else:
			mouse_hold = ""
			if joy_index == -1: reset_joy()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_E, KEY_ENTER:
				if mode == "hub": dispatch("interact")
				elif mode == "title": dispatch("continue" if model.stage > 0 else "new")
				elif mode == "intro": dispatch("next")
				elif mode == "result": dispatch("return")
			KEY_J:
				if mode == "fight": dispatch("strike")
			KEY_K:
				if mode == "fight": dispatch("command")
			KEY_L:
				if mode == "fight": dispatch("evade")
			KEY_I:
				if mode=="hub": dispatch("terminal")
			KEY_C:
				if mode=="fight": dispatch("cycle_core")
			KEY_H:
				if mode=="fight": dispatch("heal_core")
			KEY_F3:
				show_fps=not show_fps
			KEY_F11:
				if not OS.has_feature("mobile"):
					DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
			KEY_ESCAPE:
				if mode == "hub": dispatch("title")
				elif mode in ["arena","lab","mentor","heal","terminal","inventory","forge","result"]: dispatch("return")

func update_joy(pos: Vector2) -> void:
	var v = (pos-joy_center())/JOY_RADIUS
	joy_value = v.limit_length(1.0)
	if joy_value.length()<.12: joy_value = Vector2.ZERO

func reset_joy() -> void:
	joy_index = -99
	joy_value = Vector2.ZERO

func _press_at(pos: Vector2, index: int) -> void:
	if mode in ["hub","fight"] and pos.distance_to(joy_center()) <= JOY_RADIUS+24 and joy_index == -99:
		joy_index = index
		update_joy(pos)
		return
	for i in range(hits.size()-1,-1,-1):
		var h = hits[i]
		if h.rect.has_point(pos):
			if not h.enabled: return
			if h.action in ["left","right","up","down","guard"]:
				if index == -1: mouse_hold = h.action
				else: holds[index] = h.action
			else:
				dispatch(h.action)
			return

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and model.stage>0:
		if mode=="fight" and duel!=null and round_kind!="Training":
			model.hp=clampi(int(duel.hp),1,model.max_hp())
		save_game()

func save_game() -> bool:
	model.location = {"x":hero.x,"y":hero.y}
	if not model.save():
		notify("Save failed. Check available storage.")
		return false
	return true

func notify(msg: String) -> void:
	toast = msg
	toast_time = 3.5

func near_site() -> Dictionary:
	return world.near(hero,model.looted,model.stage)

func interact_world() -> void:
	var site = near_site()
	if site.is_empty():
		notify("Approach a building, creature or collectible.")
		return
	reset_joy()
	match site.type:
		"facility":
			mode = site.id
		"pickup":
			var msg = model.collect(site.id,site.kind)
			save_game()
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
	result_text = model.reward(round_kind,won,int(duel.hp),duel.casts)
	world.mark_encounter(active_encounter,won)
	if not won and round_kind!="Training":
		hero = World.SITES[3].at+Vector2(0,45)
		companion_pos = hero+Vector2(-35,15)
	active_encounter = ""
	reset_joy()
	save_game()
	mode = "result"
	result_elapsed = 0.0 if duel.hp<=0 or won else .75

func objective() -> String:
	if model.training == 0: return "Win a training bout at the arena."
	if not model.counter: return "Learn Ivara's counter technique."
	if not model.fire and model.count_item("core_ember")<2:
		if model.count_item("core_legacy")>0: return "Calibrate your legacy cores at the research lab."
		return "Collect 2 Fire cores. Hunt Cinderback in the east."
	if not model.studied and not model.fire: return "Analyze an ember core in the lab."
	if not model.fire:
		if model.stage<3: return "Win a field hunt before awakening."
		return "Awaken Fire at the research station."
	if model.mastery < 10: return "Practice Fire in training or hunts (mastery 10)."
	if model.stage < 4: return "Challenge the Ember Sentinel."
	if model.ember_complete(): return "Ember Sentinel defeated. Fire fully mastered!"
	if model.mastery>=model.fire_cap: return "Research Fire breakthrough (%d Fire cores)." % model.breakthrough_cost()
	return "Train Fire to mastery %d, then research a breakthrough." % model.fire_cap if model.fire_cap<100 else "Train Fire to mastery 100."

func dispatch(action: String) -> void:
	match action:
		"new":
			model = Progress.new()
			world = World.new()
			hero = World.SPAWN
			world_direction=Vector2.DOWN
			world_moving=false
			walk_time=0.0
			player_face=1
			companion_pos = hero+Vector2(-36,20)
			name_for_resume=false
			open_name("player")
		"continue":
			if model.player_name.is_empty() or model.beast_name.is_empty():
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
		"next":
			dialogue_index += 1
			if dialogue_index == 3 and model.beast_name.is_empty():
				open_name("beast")
			elif dialogue_index >= INTRO.size():
				model.stage = 1
				mode = "hub"
				save_game()
		"return":
			treatment_kind=""
			mode = "terminal" if mode=="inventory" else ("lab" if mode=="forge" else "hub")
			holds.clear()
			mouse_hold = ""
			reset_joy()
		"interact":
			if mode=="hub": interact_world()
		"terminal":
			if mode=="hub":
				reset_joy()
				mode = "terminal"
		"inventory":
			if mode=="terminal": mode="inventory"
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
				notify("Fire core analyzed. No core consumed.")
		"awaken":
			if mode=="lab" and model.awaken():
				save_game()
				mode = "awakening"
		"calibrate":
			if mode=="lab" and model.calibrate_legacy():
				save_game()
				notify("Legacy cores calibrated into Fire cores.")
		"breakthrough":
			if mode=="lab" and model.breakthrough():
				save_game()
				notify("Fire mastery cap raised to %d. Keep practicing!" % model.fire_cap)
		"blade","armour":
			if mode=="forge" and model.upgrade_gear(action):
				save_game()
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
		"evade":
			if mode=="fight" and duel != null:
				var axis = _axis(KEY_D,KEY_A,KEY_RIGHT,KEY_LEFT,"right","left")
				if absf(joy_value.x)>.12: axis = joy_value.x
				duel.dodge(axis)
		"retreat":
			if mode == "fight" and duel.result==0:
				duel.result = -1
				finish_duel(false)
		"title":
			save_game()
			reset_joy()
			mode = "title"
	queue_redraw()

func start_duel(kind: String, encounter_id: String = "") -> void:
	active_encounter = encounter_id
	reset_joy()
	round_kind = kind
	duel = Duel.new(model,kind)
	if model.count_item(selected_core)==0: cycle_core()
	result_elapsed=0.0
	mode = "fight"
	holds.clear()
	mouse_hold = ""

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
	ct(r.get_center()+Vector2(0,8),label,22,fg)
	hits.append({"rect":r,"action":action,"enabled":enabled})

func heading(kicker: String, title: String, sub: String) -> void:
	draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,88-bounds.position.y)),DARK)
	tx(Vector2(30,28),kicker,15,GOLD)
	tx(Vector2(30,65),title,33)
	tx(Vector2(420,51),sub,19,DIM)
	button(Rect2(1083,18,166,52),"Return","return")

func _draw() -> void:
	if ground_layer!=null: ground_layer.visible=mode=="hub"
	hits.clear()
	match mode:
		"title": draw_title()
		"intro": draw_intro()
		"name_player","name_beast": draw_naming()
		"hub": draw_hub()
		"fight","result": draw_fight()
		"awakening": draw_awakening()
		_: draw_facility()
	if toast_time > 0:
		panel(Rect2(250,645,780,55),Color("#14242b"),GOLD)
		ct(Vector2(640,679),toast,20)

func draw_title() -> void:
	Art.sky(self,elapsed,false,bounds)
	draw_rect(Rect2(bounds.position,Vector2(650-bounds.position.x,bounds.size.y)),Color(0.026,0.058,0.075,.83))
	for i in range(3):
		draw_arc(Vector2(950,356),205+i*13,0,TAU,120,Color(0.84,0.70,0.44,.19-i*.04),1.4,true)
	Art.serpent(self,Vector2(945,416),4.15,elapsed*.24,false)
	Art.fighter(self,Vector2(690,571),1,elapsed,0,false,0,1.30)
	tx(Vector2(62,92),"A STORY OF SOULS AND ASCENSION",17,GOLD)
	tx(Vector2(55,197),"PACTBORNE",70)
	tx(Vector2(62,246),"N I N E F O L D   A S C E N S I O N",21,GOLD)
	Art.line(self,Vector2(62,278),Vector2(551,278),GOLD,1)
	text_wrap(Vector2(62,327),"Every beast carries a secret. Every bond changes a fate.",488,27,TEXT,37)
	if model.stage > 0:
		button(Rect2(62,430,385,68),"Continue journey","continue",true)
		button(Rect2(62,510,385,58),"Begin new journey","new")
	else:
		button(Rect2(62,430,385,68),"Begin journey","new",true)
	tx(Vector2(62,671),"DEVELOPMENT PROTOTYPE  /  0.3.2",16,DIM)

func draw_naming() -> void:
	Art.sky(self,elapsed,false,bounds)
	draw_rect(bounds,Color(.025,.05,.07,.54))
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
			Art.fighter(self,origin,1,elapsed,0,false,0,1.48)
		else:
			Art.serpent(self,origin+Vector2(-18,-42),2.75,elapsed,false)

func draw_intro() -> void:
	Art.sky(self,elapsed,false,bounds)
	Art.fighter(self,Vector2(958,515),-1,elapsed,0,false,0,1.8)
	if dialogue_index == 0:
		for x in [710,850,1010,1130]:
			Art.building(self,Vector2(x,345),90,100,Color("#41706e"))
	elif dialogue_index == 1:
		Art.tree(self,Vector2(1130,550),2.1)
		Art.serpent(self,Vector2(1090,508),1.35,elapsed*.3,false,-1)
		Art.serpent(self,Vector2(813,526),.53,elapsed*.2,false,1)
		draw_circle(Vector2(846,520),5,Color("#b6d489"))
	elif dialogue_index == 2:
		draw_circle(Vector2(780,450),55,Color("#25434a"))
		draw_arc(Vector2(780,450),48,0,TAU,40,GOLD,2,true)
		Art.serpent(self,Vector2(780,468),1.0,elapsed,false)
	else:
		Art.serpent(self,Vector2(800,510),1.7,elapsed,false)
		draw_arc(Vector2(820,449),130,0,TAU,75,Color("#ca995d"),2,true)
	panel(Rect2(30,90,620,517),Color(0.06,0.12,0.15,.95),Color("#637c72"))
	tx(Vector2(62,136),"PROLOGUE     %02d / %02d" % [dialogue_index+1,INTRO.size()],17,GOLD)
	tx(Vector2(62,207),INTRO[dialogue_index][0],39)
	text_wrap(Vector2(62,266),INTRO[dialogue_index][1].replace("Your companion is",model.display_beast()+" is") if dialogue_index==3 else INTRO[dialogue_index][1],550,27,TEXT,39)
	text_wrap(Vector2(62,426),INTRO[dialogue_index][2],550,23,MINT,32)
	button(Rect2(62,520,550,56),"Continue" if dialogue_index < 3 else "Enter Brackenreach","next",true)

func draw_joystick() -> void:
	var JOY = joy_center()
	draw_circle(JOY,JOY_RADIUS+6,Color(.025,.07,.09,.52))
	draw_arc(JOY,JOY_RADIUS,0,TAU,64,Color(.73,.82,.77,.52),2,true)
	for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
		Art.line(self,JOY+v*59,JOY+v*68,Color(.8,.87,.85,.65),3)
	var knob = JOY+joy_value*49
	draw_circle(knob,31,Color(.65,.8,.75,.28))
	draw_arc(knob,31,0,TAU,44,Color(.79,.88,.81,.8),2,true)

func draw_minimap() -> void:
	var r=Rect2(bounds.end.x-245,bounds.position.y+98,221,135)
	panel(r,Color(.035,.09,.10,.9),Color("#81917b"),9)
	var map=Rect2(r.position+Vector2(10,10),r.size-Vector2(20,20))
	var scale_vec=map.size/World.SIZE
	draw_rect(map,Color("#324d3c"))
	draw_rect(Rect2(map.position+Vector2(1260,0)*scale_vec,Vector2(145,World.SIZE.y)*scale_vec),Color("#4b707c"))
	draw_rect(Rect2(map.position+Vector2(1240,780)*scale_vec,Vector2(180,140)*scale_vec),Color("#d2c094"))
	for site in World.SITES:
		draw_rect(Rect2(map.position+site.at*scale_vec-Vector2(3,3),Vector2(6,6)),GOLD)
	for obj in World.ENCOUNTERS:
		if world.encounter_available(obj.id) and not (obj.id=="sentinel" and model.stage>=4):
			draw_circle(map.position+world.encounter_position(obj)*scale_vec,3.5 if obj.kind=="Cinderback" else 2.5,Color("#ffb35e") if obj.kind=="Cinderback" else RED)
	draw_circle(map.position+hero*scale_vec,5,Color("#fff2c5"))
	draw_arc(map.position+hero*scale_vec,7,0,TAU,24,Color("#fff2c5"),1)

func draw_hub() -> void:
	var cam=world.camera(hero,bounds.size)
	ground_layer.place(cam,bounds,World.SIZE)
	world.draw(self,cam,hero,elapsed,model.looted,model.stage,bounds,{"companion":companion_pos,"direction":world_direction,"moving":world_moving,"walk_time":walk_time,"fire":model.fire,"facing":player_face})
	# Compact HUD leaves the scenery unobstructed.
	panel(Rect2(bounds.position+Vector2(19,18),Vector2(382,82)),Color(.035,.09,.10,.91),Color("#58756b"),9)
	tx(bounds.position+Vector2(36,44),"BRACKENREACH" if hero.x<1260 else "THE WILDS",20,GOLD)
	tx(bounds.position+Vector2(36,69),"HP %d / %d" % [model.hp,model.max_hp()],18)
	Art.bar(self,Rect2(bounds.position+Vector2(36,78),Vector2(170,12)),float(model.hp)/model.max_hp(),MINT)
	tx(bounds.position+Vector2(221,69),"%d cores  ·  %d coins" % [model.cores,model.coins],18,GOLD)
	panel(Rect2(420,18,590,78),Color(.035,.09,.10,.91),Color("#58756b"),9)
	tx(Vector2(439,42),"CURRENT OBJECTIVE",15,GOLD)
	text_wrap(Vector2(439,68),objective(),550,20,TEXT,25)
	button(Rect2(bounds.end.x-251,bounds.position.y+18,108,61),"Terminal","terminal")
	button(Rect2(bounds.end.x-135,bounds.position.y+18,112,61),"Menu","title")
	draw_minimap()
	if show_fps:
		var fps=Engine.get_frames_per_second()
		tx(Vector2(bounds.end.x-83,bounds.position.y+252),"%d FPS" % fps,15,MINT if fps>=50 else GOLD)
	draw_joystick()
	var item=near_site()
	if not item.is_empty():
		panel(Rect2(406,540,468,80),Color(.025,.07,.09,.9),Color("#8c9674"),9)
		ct(Vector2(640,570),item.name,23,GOLD)
		var label = "Collect" if item.type=="pickup" else ("Challenge" if item.type=="encounter" else "Enter")
		ct(Vector2(640,598),item.get("desc","Approach carefully." if item.type=="encounter" else "Inspect this find."),18,DIM)
		button(Rect2(bounds.end.x-280,bounds.end.y-162,250,88),label+"  [E]","interact",true)
	else:
		button(Rect2(bounds.end.x-280,bounds.end.y-162,250,88),"Interact  [E]","interact",false,false)
	tx(Vector2(bounds.position.x+38,bounds.end.y-27),"Drag to move",17,TEXT)
	if hero.x<1200 and not model.fire and model.count_item("core_ember")<2 and model.training>0:
		panel(Rect2(bounds.position+Vector2(22,120),Vector2(237,37)),Color(.04,.08,.09,.8),Color("#657b68"),6)
		tx(bounds.position+Vector2(35,145),"Wilds → cross the bridge",17,MINT)

func draw_facility() -> void:
	Art.sky(self,elapsed,true,bounds)
	draw_rect(Rect2(bounds.position.x,88,bounds.size.x,bounds.end.y-88),Color(0.025,0.06,0.09,.67))
	panel(Rect2(40,117,785,561),Color(.064,.126,.15,.96),Color("#60766d"))
	panel(Rect2(851,117,389,561),Color(.07,.133,.16,.96),Color("#60766d"))
	match mode:
		"arena":
			heading("BRACKENREACH / FACILITY", "Training arena", "Practice before risking your life.")
			tx(Vector2(74,177),"Sparring challenge",35)
			text_wrap(Vector2(74,225),"A training construct teaches distance, attack timing, and defense. Victory earns bond resonance and coins. Your real health is protected.",700,24,DIM,34)
			Art.fighter(self,Vector2(284,530),1,elapsed,.1,false,0,1.5)
			Art.enemy(self,Vector2(584,530),-1,elapsed,false,0,0,true)
			button(Rect2(74,594,714,60),"Begin sparring","train",true)
		"mentor":
			heading("BRACKENREACH / FACILITY","Master Ivara","The blade is an extension of intent.")
			tx(Vector2(74,174),"Counter technique",35)
			text_wrap(Vector2(74,224),"A trained summoner can punish an attack by guarding just before impact. Holding guard drains stamina. Heavy attacks break guards; evade those.",700,24,DIM,34)
			Art.fighter(self,Vector2(410,510),1,elapsed,0,true,0,1.85)
			button(Rect2(74,594,714,60),"Technique mastered" if model.counter else "Learn counter  ·  1 arena win","learn",true,model.training>=1 and not model.counter)
		"lab":
			heading("BRACKENREACH / FACILITY","Research laboratory","Affinity development")
			tx(Vector2(74,170),"Fire affinity",32)
			tx(Vector2(74,207),"Fire cores: %d  ·  Bond: %d" % [model.count_item("core_ember"),model.bond],23,GOLD)
			text_wrap(Vector2(74,249),"Study one Fire core without consuming it. Awakening needs two Fire cores, ten bond and a field victory. Practice, then raise your mastery cap.",700,21,DIM,28)
			button(Rect2(74,338,714,55),"Core analyzed" if model.studied else "Analyze Fire core  ·  requires 1","study",false,model.can_study())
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
		"inventory":
			heading("BRACKENREACH / PERSONAL","Satchel","Resources and materials")
			tx(Vector2(74,171),"Cores",32)
			var ids=["core_ember","core_earth","core_legacy","twig","herb"]
			var uses=["Fire awakening, mastery or emergency healing","Future Earth affinity or emergency healing","Calibrate at lab or use for emergency healing","Upgrade sword and armour","Accelerate treatment at the infirmary"]
			for i in range(ids.size()):
				var y=219+i*83
				tx(Vector2(74,y),Items.item_name(ids[i]),26)
				tx(Vector2(678,y),"× %d" % model.count_item(ids[i]),25,GOLD)
				tx(Vector2(74,y+29),uses[i],19,DIM)
				Art.line(self,Vector2(74,y+42),Vector2(788,y+42),Color("#415b58"),1)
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
			tx(Vector2(74,463),"Water / further affinities: not yet available",21,DIM)
			tx(Vector2(74,496),"Fire mastery cap: %d" % model.fire_cap,20,GOLD)
			tx(Vector2(74,535),"Expedition victories: %d" % model.victories,23)
			tx(Vector2(74,576),"Training victories: %d" % model.training,23)
			button(Rect2(74,594,714,60),"Open satchel  ·  %d cores" % model.cores,"inventory",true)
	draw_stats()

func draw_stats() -> void:
	tx(Vector2(879,163),model.display_player(),fit_caption(model.display_player(),330,23),GOLD)
	Art.serpent(self,Vector2(1035,255),1.6,elapsed,model.fire)
	ct(Vector2(1045,308),model.display_beast(),fit_caption(model.display_beast(),335,29))
	ct(Vector2(1045,340),"Rank %s   •   %s" % ["E" if model.fire else "F","Fire" if model.fire else "Dormant"],19,DIM)
	Art.line(self,Vector2(879,364),Vector2(1212,364),Color("#4c6866"),1)
	for i in range(7):
		var row = [["Vitality","%d / %d" % [model.hp,model.max_hp()]],["Cores",str(model.cores)],["Coins",str(model.coins)],["Bond",str(model.bond)],["Fire mastery","%d/100" % model.mastery],["Blade","Tier %d" % model.blade],["Armour","Tier %d" % model.armour]][i]
		tx(Vector2(879,403+39*i),row[0],20,DIM)
		var w = ThemeDB.fallback_font.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		tx(Vector2(1212-w,403+39*i),row[1],20,TEXT)

func draw_awakening() -> void:
	Art.sky(self,elapsed,false,bounds)
	var p = Vector2(640,318)
	for i in range(7):
		draw_arc(p,70+i*23,elapsed*.6+i,elapsed*.6+i+TAU*.85,80,Color(1,.56,.23,.4-i*.035),3,true)
	for i in range(77):
		var a = i*2.39996+elapsed*.7
		var r = 50+fposmod(i*39.0+elapsed*38,150)
		draw_circle(p+Vector2(cos(a),sin(a))*r,2.5,Color(1,.5+(i%3)*.15,.22,.55))
	Art.serpent(self,p+Vector2(-50,36),3.1,elapsed,true)
	ct(Vector2(640,75),"AFFINITY AWAKENED",20,GOLD)
	ct(Vector2(640,519),"Fire",57)
	ct(Vector2(640,561),"Mastery 1  •  Ember command unlocked",23,TEXT)
	button(Rect2(453,620,374,60),"Return to Brackenreach","return",true)

func draw_fight() -> void:
	if duel == null: return
	Woodland.arena(self,bounds,elapsed)
	draw_rect(Rect2(bounds.position,Vector2(bounds.size.x,100-bounds.position.y)),Color(0.04,0.1,0.13,.93))
	tx(Vector2(28,29),model.display_player(),fit_caption(model.display_player(),400,20),GOLD)
	tx(Vector2(28,55),"%d / %d HP" % [maxi(0,int(duel.hp)),int(duel.max_hp)],21)
	Art.bar(self,Rect2(28,66,415,19),duel.hp/duel.max_hp,MINT)
	Art.bar(self,Rect2(28,91,415,8),duel.stamina/100.0,Color("#d2b86d"))
	if duel.warning>0:
		Art.bar(self,Rect2(520,178,240,8),duel.warning/(1.04 if duel.heavy else (.63 if round_kind=="Ember Sentinel" else .82)),RED if duel.heavy else GOLD)
	ct(Vector2(640,37),round_kind.to_upper(),25)
	ct(Vector2(640,67),"FIELD COMBAT" if round_kind!="Training" else "PRACTICE",15,DIM)
	tx(Vector2(841,55),"Opponent  %d / %d" % [maxi(0,int(duel.enemy_hp)),int(duel.enemy_max)],22)
	Art.bar(self,Rect2(841,66,411,19),duel.enemy_hp/duel.enemy_max,RED)
	var p = Vector2(duel.visual_player_x(),548)
	var e = Vector2(duel.enemy_x,548)
	var f = duel.direction()
	BattleArt.warning_ground(self,duel)
	draw_circle(p+Vector2(0,4),33,Color(0,0,0,.24))
	draw_circle(e+Vector2(0,4),50,Color(0,0,0,.24))
	BattleArt.hero(self,p,duel,elapsed,result_elapsed if mode=="result" else 0.0)
	var mouth=BattleArt.companion(self,p,f,duel,elapsed)
	BattleArt.beast(self,e,duel,elapsed,result_elapsed if mode=="result" else 0.0)
	BattleArt.fire_stream(self,mouth,duel)
	BattleArt.effects(self,duel)
	if duel.notice_time > 0:
		panel(Rect2(382,119,516,48),Color(.07,.13,.15,.9),RED if duel.heavy else Color("#6c8173"))
		ct(Vector2(640,149),duel.notice,fit_caption(duel.notice,490,20),RED if duel.warning>0 else TEXT)
	if mode=="fight" and round_kind!="Training":
		panel(Rect2(28,114,330,120),Color(.055,.11,.13,.93),Color("#6c8173"),8)
		button(Rect2(36,122,314,48),"%s ×%d  [C]" % [Items.item_name(selected_core),model.count_item(selected_core)],"cycle_core",false,model.cores>0)
		var heal_label="Heal +25  ·  %d/%d  [H]" % [duel.CORE_LIMIT-duel.core_uses,duel.CORE_LIMIT]
		if duel.core_cd>0: heal_label="Recovery cooldown %.1fs" % duel.core_cd
		button(Rect2(36,178,314,48),heal_label,"heal_core",true,duel.can_use_core(selected_core))
	draw_joystick()
	button(Rect2(bounds.position.x+240,bounds.end.y-110,130,80),"GUARD","guard")
	button(Rect2(bounds.position.x+384,bounds.end.y-110,130,80),"EVADE","evade",false,duel.stamina>=25 and duel.evade<=0)
	button(Rect2(bounds.end.x-660,bounds.end.y-110,174,80),"EMBER" if duel.fire else "NO AFFINITY","command",false,duel.fire and duel.spell_cd<=0 and duel.stamina>=22 and not duel.guard and duel.evade<=0)
	button(Rect2(bounds.end.x-468,bounds.end.y-110,195,80),"STRIKE","strike",true,duel.attack_cd<=0 and duel.stamina>=16 and not duel.guard and duel.evade<=0)
	button(Rect2(bounds.end.x-253,bounds.end.y-110,225,80),"RETREAT","retreat")
	if not duel.fire:
		ct(Vector2(bounds.end.x-572,bounds.end.y-123),"Companion cannot fight yet",16,DIM)
	if mode == "result":
		hits.clear()
		if result_elapsed<.65: return
		draw_rect(bounds,Color(.02,.05,.07,.75))
		panel(Rect2(305,170,670,380),SURFACE,GOLD)
		ct(Vector2(640,232),"VICTORY" if duel.result==1 else "RETREATED",45,GOLD if duel.result==1 else RED)
		ct(Vector2(640,272),round_kind,24,DIM)
		text_wrap(Vector2(352,329),result_text,575,24,TEXT,35)
		if duel.result==1 and round_kind=="Ember Sentinel":
			ct(Vector2(640,427),"CHAPTER ONE COMPLETE",20,GOLD)
		button(Rect2(352,464,576,60),"Return to Brackenreach","return",true)
