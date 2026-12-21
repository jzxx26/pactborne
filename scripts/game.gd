extends Node2D
const Art = preload("res://scripts/art.gd")
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
const GOLD = Color("#deb879")
const TEXT = Color("#f0e8d5")
const MINT = Color("#99c9b0")
const DIM = Color("#a0b6b2")
const RED = Color("#dc786e")
const SURFACE = Color("#14252d")
const DARK = Color("#0d1b24")
const SITES = [
	{"name":"Training arena","at":Vector2(235,270),"house":Vector2(178,181),"roof":Color("#8a674f"),"id":"arena","desc":"Practice drills without risking injuries."},
	{"name":"Research lab","at":Vector2(596,270),"house":Vector2(538,181),"roof":Color("#506f85"),"id":"lab","desc":"Study cores and unlock affinities."},
	{"name":"Sensei Ivara","at":Vector2(235,515),"house":Vector2(178,428),"roof":Color("#786858"),"id":"mentor","desc":"Learn a timed counter technique."},
	{"name":"Infirmary","at":Vector2(596,515),"house":Vector2(538,428),"roof":Color("#5c8271"),"id":"heal","desc":"Heal wounds and restore vitality."},
	{"name":"Wilds gate","at":Vector2(800,345),"house":Vector2(0,0),"roof":Color("#7e7f65"),"id":"wilds","desc":"Track dangerous beasts for cores."}
]
const INTRO = [
	["The Lantern Compact","Beast cores power the cities of Brackenreach. A bond with a spirit creature can change a person's fate.","Yet the most powerful bonds are freely chosen."],
	["A wounded nightjar","On a journey to restore an old marsh lantern, you find a wounded bird beneath a fallen branch. You stop to help.","The marsh guardian notices your kindness."],
	["The buried relic","The guardian leads you to a sealed relic in the roots of a great tree. Inside, a tiny obsidian wyrmling stirs.","You name your new companion Nox."],
	["Two souls, one fate","The academy's assessment returns F-rank. Instead of abandoning Nox, you swear an irreversible soul pledge.","Your strength will grow together. Prove what you can become."]
]
var model = Progress.new()
var mode: String = "title"
var dialogue_index: int = 0
var elapsed: float = 0
var hero: Vector2 = Vector2(430, 396)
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

func _ready() -> void:
	model.load_save()
	set_process(true)
	queue_redraw()

func _process(delta: float) -> void:
	elapsed += delta
	toast_time = maxf(0, toast_time - delta)
	if mode == "hub":
		var axis = Vector2(_axis(KEY_D, KEY_A, KEY_RIGHT, KEY_LEFT, "right", "left"), _axis(KEY_S, KEY_W, KEY_DOWN, KEY_UP, "down", "up"))
		if axis.length() > 0:
			hero += axis.normalized() * 232 * delta
			hero = hero.clamp(Vector2(100,154),Vector2(858,573))
			player_face = signf(axis.x) if axis.x != 0 else player_face
			walk_time += delta
	elif mode == "fight" and duel != null:
		duel.guard = Input.is_physical_key_pressed(KEY_SPACE) or _held("guard")
		duel.move_axis(_axis(KEY_D,KEY_A,KEY_RIGHT,KEY_LEFT,"right","left"), delta)
		duel.step(delta)
		if duel.result != 0:
			result_text = model.reward(round_kind, duel.result == 1, int(duel.hp), duel.casts)
			save_game()
			mode = "result"
	queue_redraw()

func _axis(positive: int, negative: int, positive2: int, negative2: int, p: String, n: String) -> float:
	return float(int(Input.is_physical_key_pressed(positive) or Input.is_physical_key_pressed(positive2) or _held(p)) - int(Input.is_physical_key_pressed(negative) or Input.is_physical_key_pressed(negative2) or _held(n)))

func _held(action: String) -> bool:
	return action in holds.values() or mouse_hold == action

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_press_at(event.position, event.index)
		else:
			holds.erase(event.index)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != -1:
		if event.pressed:
			_press_at(event.position, -1)
		else:
			mouse_hold = ""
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
			KEY_ESCAPE:
				if mode == "hub": mode = "title"
				elif mode in ["arena","lab","mentor","heal","wilds","terminal","result"]: dispatch("return")

func _press_at(pos: Vector2, index: int) -> void:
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

func save_game() -> void:
	model.save()

func notify(msg: String) -> void:
	toast = msg
	toast_time = 3.5

func near_site() -> Dictionary:
	var closest: Dictionary = {}
	var dist = 96.0
	for site in SITES:
		var d = hero.distance_to(site.at)
		if d < dist:
			closest = site
			dist = d
	return closest

func objective() -> String:
	if model.training == 0: return "Win a training bout at the arena."
	if not model.counter: return "Learn Ivara's counter technique."
	if model.cores < 2 and not model.fire: return "Hunt two Thornbacks in the Wilds."
	if not model.studied: return "Analyze an ember core in the lab."
	if not model.fire: return "Awaken Fire at the research station."
	if model.mastery < 10: return "Practice Fire in training or hunts (mastery 10)."
	if model.stage < 4: return "Challenge the Ember Sentinel."
	return "Chapter complete. Continue exploring and training."

func dispatch(action: String) -> void:
	match action:
		"new":
			model = Progress.new()
			mode = "intro"
			dialogue_index = 0
		"continue":
			mode = "hub"
		"next":
			dialogue_index += 1
			if dialogue_index >= INTRO.size():
				model.stage = 1
				mode = "hub"
				save_game()
		"return":
			mode = "hub"
			holds.clear()
			mouse_hold = ""
		"interact":
			var site = near_site()
			if site.is_empty(): notify("Approach a marked building to interact.")
			else: mode = site.id
		"terminal": mode = "terminal"
		"train": start_duel("Training")
		"hunt": start_duel("Thornback")
		"boss":
			if model.fire and model.mastery >= 10: start_duel("Ember Sentinel")
		"learn":
			if model.training >= 1 and not model.counter:
				model.counter = true
				save_game()
				notify("Counter learned. Hold guard to punish an incoming strike.")
		"study":
			if model.cores >= 1 and not model.studied:
				model.studied = true
				save_game()
				notify("Analysis complete: a dormant Fire affinity.")
		"awaken":
			if model.awaken():
				save_game()
				mode = "awakening"
		"upgrade":
			if model.upgrade():
				save_game()
				notify("Blade upgraded.")
		"restore":
			model.heal()
			save_game()
			notify("Health restored. All injuries treated.")
		"strike":
			if duel != null: duel.attack()
		"command":
			if duel != null: duel.command()
		"evade":
			if duel != null: duel.dodge()
		"retreat":
			if mode == "fight":
				duel.result = -1
				result_text = model.reward(round_kind,false,int(duel.hp),duel.casts)
				save_game()
				mode = "result"
		"title": mode = "title"
	queue_redraw()

func start_duel(kind: String) -> void:
	round_kind = kind
	duel = Duel.new(model,kind)
	mode = "fight"
	holds.clear()
	mouse_hold = ""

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
	draw_rect(Rect2(0,0,1280,88),DARK)
	tx(Vector2(30,28),kicker,15,GOLD)
	tx(Vector2(30,65),title,33)
	tx(Vector2(420,51),sub,19,DIM)
	button(Rect2(1083,18,166,52),"Return","return")

func _draw() -> void:
	hits.clear()
	match mode:
		"title": draw_title()
		"intro": draw_intro()
		"hub": draw_hub()
		"fight","result": draw_fight()
		"awakening": draw_awakening()
		_: draw_facility()
	if toast_time > 0:
		panel(Rect2(250,645,780,55),Color("#14242b"),GOLD)
		ct(Vector2(640,679),toast,20)

func draw_title() -> void:
	Art.sky(self,elapsed)
	draw_rect(Rect2(0,0,650,720),Color(0.026,0.058,0.075,.83))
	for i in range(3):
		draw_arc(Vector2(950,356),205+i*13,0,TAU,120,Color(0.84,0.70,0.44,.19-i*.04),1.4,true)
	Art.serpent(self,Vector2(945,416),4.15,elapsed*.24,true)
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
	tx(Vector2(62,671),"DEVELOPMENT PROTOTYPE  /  0.1.0",16,DIM)

func draw_intro() -> void:
	Art.sky(self,elapsed)
	Art.fighter(self,Vector2(958,515),-1,elapsed,0,false,0,1.8)
	if dialogue_index == 0:
		for x in [710,850,1010,1130]:
			Art.building(self,Vector2(x,345),90,100,Color("#41706e"))
	elif dialogue_index == 1:
		Art.tree(self,Vector2(1130,550),2.1)
		draw_circle(Vector2(816,500),14,Color("#d3c1a6"))
		Art.poly(self,[Vector2(809,490),Vector2(790,474),Vector2(811,501)],Color("#ad977f"))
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
	text_wrap(Vector2(62,266),INTRO[dialogue_index][1],550,27,TEXT,39)
	text_wrap(Vector2(62,426),INTRO[dialogue_index][2],550,23,MINT,32)
	button(Rect2(62,520,550,56),"Continue" if dialogue_index < 3 else "Enter Brackenreach","next",true)

func draw_hub() -> void:
	Art.map_ground(self)
	panel(Rect2(10,95,890,502),Color(0,0,0,0),Color("#6f8071"),6)
	for site in SITES:
		if site.id != "wilds":
			Art.building(self,site.house,114,74,site.roof)
		else:
			draw_rect(Rect2(766,300,15,67),Color("#87927c"))
			draw_rect(Rect2(829,300,15,67),Color("#87927c"))
			Art.line(self,Vector2(773,300),Vector2(836,300),Color("#bab7a1"),8)
			draw_arc(Vector2(805,306),33,PI,TAU,34,Color("#c7b994"),6,true)
		var p: Vector2 = site.at
		draw_circle(p,14,Color(0.13,0.22,0.24,.9))
		draw_arc(p,13,0,TAU,25,GOLD,2,true)
		draw_circle(p,4,GOLD)
		panel(Rect2(p.x-83,p.y+21,166,26),Color(.05,.11,.13,.91),Color("#667b6c"),4)
		ct(p+Vector2(0,40),site.name,15)
	# Player and moving companion, top-down miniature.
	draw_circle(hero+Vector2(0,7),12,Color(.05,.12,.12,.6))
	draw_rect(Rect2(hero-Vector2(7,14),Vector2(14,23)),Color("#bca778"))
	draw_rect(Rect2(hero-Vector2(6,21),Vector2(12,10)),Color("#dbb38c"))
	draw_rect(Rect2(hero-Vector2(7,24),Vector2(14,7)),Color("#263e40"))
	Art.line(self,hero+Vector2(1,-2),hero+Vector2(15*player_face,11),Color("#d6d9c6"),3)
	var trail = hero+Vector2(-22*player_face,14+sin(elapsed*4)*3)
	Art.serpent(self,trail,.33,elapsed,model.fire,player_face)
	draw_rect(Rect2(0,0,1280,88),DARK)
	tx(Vector2(27,28),"LANTERN COMPACT  /  DISTRICT 01",15,GOLD)
	tx(Vector2(27,64),"Brackenreach",34)
	button(Rect2(1095,18,157,52),"Menu","title")
	tx(Vector2(680,41),"HP  %d / %d" % [model.hp,model.max_hp()],19)
	Art.bar(self,Rect2(680,50,180,10),float(model.hp)/model.max_hp(),MINT)
	tx(Vector2(885,50),"%d cores   %d coins" % [model.cores,model.coins],19,GOLD)
	panel(Rect2(913,102,339,494),SURFACE,Color("#607d70"))
	tx(Vector2(935,139),"CURRENT OBJECTIVE",15,GOLD)
	text_wrap(Vector2(935,179),objective(),291,24,TEXT,31)
	Art.line(self,Vector2(935,245),Vector2(1230,245),Color("#46615d"),1)
	tx(Vector2(935,282),"NOX",26)
	tx(Vector2(935,308),"Obsidian wyrmling  ·  %s rank" % ("E" if model.fire else "F"),18,DIM)
	Art.serpent(self,Vector2(1083,377),1.2,elapsed,model.fire)
	tx(Vector2(935,430),"Bond resonance   %d" % model.bond,19)
	Art.bar(self,Rect2(935,441,295,12),model.bond/100.0,MINT)
	tx(Vector2(935,480),"Fire mastery  %s" % ("%d / 100" % model.mastery if model.fire else "Locked"),19)
	Art.bar(self,Rect2(935,490,295,12),model.mastery/100.0,Color("#e48c54"))
	button(Rect2(935,524,295,52),"Personal terminal","terminal")
	var site = near_site()
	button(Rect2(30,610,70,72),"LEFT","left")
	button(Rect2(108,610,70,72),"RIGHT","right")
	button(Rect2(186,610,70,72),"UP","up")
	button(Rect2(264,610,70,72),"DOWN","down")
	if not site.is_empty():
		tx(Vector2(365,633),site.name,22,GOLD)
		text_wrap(Vector2(365,661),site.desc,550,18,DIM,24)
	else:
		tx(Vector2(365,648),"Walk to a marked building to interact.",20,DIM)
	button(Rect2(1010,612,242,69),"Interact  [E]","interact",true,not site.is_empty())

func draw_facility() -> void:
	Art.sky(self,elapsed,true)
	draw_rect(Rect2(0,88,1280,632),Color(0.025,0.06,0.09,.67))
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
			text_wrap(Vector2(74,224),"A trained summoner can punish an attack while guarding. Win a practice bout, then learn the counter. Successful blocks will also damage your opponent.",700,24,DIM,34)
			Art.fighter(self,Vector2(410,510),1,elapsed,0,true,0,1.85)
			button(Rect2(74,594,714,60),"Technique mastered" if model.counter else "Learn counter  ·  1 arena win","learn",true,model.training>=1 and not model.counter)
		"lab":
			heading("BRACKENREACH / FACILITY","Research laboratory","Core analysis and affinity development")
			tx(Vector2(74,169),"Dormant affinity: Fire",32)
			text_wrap(Vector2(74,210),"Analyze a recovered core to identify the signature. Awakening requires two cores, at least ten bond resonance, and a successful analysis. Further casting earns mastery.",700,22,DIM,30)
			Art.serpent(self,Vector2(425,378),2.1,elapsed,model.fire)
			button(Rect2(74,453,714,55),"Core analyzed" if model.studied else "Analyze core  ·  requires 1 core","study",false,model.cores>=1 and not model.studied)
			button(Rect2(74,522,714,55),"Fire awakened" if model.fire else "Awaken Fire  ·  2 cores / 10 bond","awaken",true,model.can_awaken())
			button(Rect2(74,590,714,55),"Blade upgrade  ·  25 coins","upgrade",false,model.coins>=25 and model.blade<3)
		"heal":
			heading("BRACKENREACH / FACILITY","Infirmary","Recovery is part of the journey.")
			tx(Vector2(74,181),"Vitality and injuries",34)
			text_wrap(Vector2(74,229),"Field combat carries lasting consequences. Severe defeat reduces your maximum vitality. This prototype's infirmary provides free, immediate treatment.",700,24,DIM,35)
			tx(Vector2(74,367),"Health:  %d / %d" % [model.hp,model.max_hp()],27)
			Art.bar(self,Rect2(74,383,681,20),model.hp/float(model.max_hp()),MINT)
			tx(Vector2(74,443),"Injuries:  %d" % model.injury,24,RED if model.injury else MINT)
			button(Rect2(74,594,714,60),"Receive treatment","restore",true,model.hp<100 or model.injury>0)
		"wilds":
			heading("BRACKENREACH / EXPLORATION","The Wilds","Hunt creatures and recover their cores.")
			tx(Vector2(74,170),"Thornback",31)
			text_wrap(Vector2(74,211),"A territorial beast. Close the distance, watch its wind-up and defend. Reward: one core, gold, and bond resonance.",695,22,DIM,30)
			Art.enemy(self,Vector2(680,317),-1,elapsed,false,0,0,false)
			button(Rect2(74,323,492,53),"Track Thornback","hunt",true)
			Art.line(self,Vector2(74,395),Vector2(790,395),Color("#566a64"),1)
			tx(Vector2(74,443),"Ember Sentinel",31)
			text_wrap(Vector2(74,481),"An ancient guardian. Requires Fire and mastery level 10. Defeat it to complete the first expedition.",627,22,DIM,30)
			button(Rect2(74,594,714,58),"Challenge Sentinel  ·  Fire mastery 10","boss",true,model.fire and model.mastery>=10 and model.hp>=30)
		"terminal":
			heading("BRACKENREACH / PERSONAL","Summoner terminal","Offline mission and progress tracker")
			tx(Vector2(74,170),"Active mission",33)
			text_wrap(Vector2(74,218),objective(),708,26,GOLD,36)
			tx(Vector2(74,329),"Latest transmission",24)
			text_wrap(Vector2(74,373),"Ivara: Your bond cannot be measured by the initial rank alone. Practice, analyze what you recover, and make every expedition count.",710,24,DIM,34)
			tx(Vector2(74,535),"Expedition victories: %d" % model.victories,23)
			tx(Vector2(74,576),"Training victories: %d" % model.training,23)
	draw_stats()

func draw_stats() -> void:
	tx(Vector2(879,163),"SUMMONER STATUS",17,GOLD)
	Art.serpent(self,Vector2(1035,255),1.6,elapsed,model.fire)
	ct(Vector2(1045,308),"Nox",29)
	ct(Vector2(1045,340),"Rank %s   •   %s" % ["E" if model.fire else "F","Fire" if model.fire else "Dormant"],19,DIM)
	Art.line(self,Vector2(879,364),Vector2(1212,364),Color("#4c6866"),1)
	for i in range(6):
		var row = [["Vitality","%d / %d" % [model.hp,model.max_hp()]],["Cores",str(model.cores)],["Coins",str(model.coins)],["Bond",str(model.bond)],["Fire mastery",str(model.mastery)],["Blade","Tier %d" % model.blade]][i]
		tx(Vector2(879,403+39*i),row[0],20,DIM)
		var w = ThemeDB.fallback_font.get_string_size(row[1],HORIZONTAL_ALIGNMENT_LEFT,-1,20).x
		tx(Vector2(1212-w,403+39*i),row[1],20,TEXT)

func draw_awakening() -> void:
	Art.sky(self,elapsed)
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
	Art.sky(self,elapsed,true)
	draw_rect(Rect2(0,0,1280,100),Color(0.04,0.1,0.13,.93))
	tx(Vector2(28,29),"SUMMONER",16,GOLD)
	tx(Vector2(28,55),"%d / %d HP" % [maxi(0,int(duel.hp)),int(duel.max_hp)],21)
	Art.bar(self,Rect2(28,66,415,19),duel.hp/duel.max_hp,MINT)
	Art.bar(self,Rect2(28,91,415,8),duel.stamina/100.0,Color("#d2b86d"))
	ct(Vector2(640,37),round_kind.to_upper(),25)
	ct(Vector2(640,67),"FIELD COMBAT" if round_kind!="Training" else "PRACTICE",15,DIM)
	tx(Vector2(841,55),"Opponent  %d / %d" % [maxi(0,int(duel.enemy_hp)),int(duel.enemy_max)],22)
	Art.bar(self,Rect2(841,66,411,19),duel.enemy_hp/duel.enemy_max,RED)
	var p = Vector2(duel.player_x,548)
	var e = Vector2(duel.enemy_x,548)
	var f = duel.direction()
	draw_circle(p+Vector2(0,4),33,Color(0,0,0,.24))
	draw_circle(e+Vector2(0,4),50,Color(0,0,0,.24))
	Art.fighter(self,p,f,elapsed,duel.swing,duel.guard,duel.hit_flash,1.0)
	Art.serpent(self,p+Vector2(-53*f,-6),.83,elapsed,duel.fire,f)
	Art.enemy(self,e,-f,elapsed,round_kind=="Ember Sentinel",maxf(0,duel.warning),duel.enemy_flash,round_kind=="Training")
	if duel.cast > 0:
		var v = p+Vector2(0,-36)
		var target = e+Vector2(0,-72)
		Art.line(self,v,target,Color(1,.47,.17,.4),20 if duel.fire else 5)
		Art.line(self,v,target,Color("#ffc577"),5 if duel.fire else 2)
	if duel.notice_time > 0:
		panel(Rect2(417,119,446,48),Color(.07,.13,.15,.9),Color("#6c8173"))
		ct(Vector2(640,149),duel.notice,20,RED if duel.warning>0 else TEXT)
	button(Rect2(25,612,116,78),"LEFT","left")
	button(Rect2(153,612,116,78),"RIGHT","right")
	button(Rect2(288,626,129,61),"GUARD","guard")
	button(Rect2(430,626,129,61),"EVADE","evade",false,duel.stamina>=25)
	button(Rect2(721,612,160,78),"COMMAND" if not duel.fire else "EMBER","command",false,duel.spell_cd<=0 and duel.stamina>=18)
	button(Rect2(895,612,160,78),"STRIKE","strike",true,duel.attack_cd<=0 and duel.stamina>=12)
	button(Rect2(1071,612,181,78),"RETREAT","retreat")
	if mode == "result":
		hits.clear()
		draw_rect(Rect2(0,0,1280,720),Color(.02,.05,.07,.75))
		panel(Rect2(305,170,670,380),SURFACE,GOLD)
		ct(Vector2(640,232),"VICTORY" if duel.result==1 else "RETREATED",45,GOLD if duel.result==1 else RED)
		ct(Vector2(640,272),round_kind,24,DIM)
		text_wrap(Vector2(352,329),result_text,575,24,TEXT,35)
		if duel.result==1 and round_kind=="Ember Sentinel":
			ct(Vector2(640,427),"CHAPTER ONE COMPLETE",20,GOLD)
		button(Rect2(352,464,576,60),"Return to Brackenreach","return",true)
