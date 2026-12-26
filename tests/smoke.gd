extends SceneTree
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
const World = preload("res://scripts/world.gd")
const Rig = preload("res://scripts/sprite_rig.gd")
const BattleArt = preload("res://scripts/battle_art.gd")
const Sound = preload("res://scripts/sound.gd")
const Bindings = preload("res://scripts/bindings.gd")
const Settings = preload("res://scripts/settings.gd")
const Touch = preload("res://scripts/touch_controls.gd")
const Woodland = preload("res://scripts/woodland_art.gd")
var failures: int = 0

func check(condition: bool, description: String) -> void:
	if not condition:
		printerr("FAIL: " + description)
		failures += 1
	else:
		print("PASS: " + description)

func _initialize() -> void:
	call_deferred("run_tests")

func skilled_fight(p, kind: String):
	# Deterministic controller: closes distance, waits for the tell, times
	# guards/evades, then punishes recoveries. No health or damage cheats.
	var d=Duel.new(p,kind)
	for i in range(2200):
		if d.result!=0: break
		d.guard=false
		if d.warning>0:
			if d.heavy:
				if d.warning<.25: d.dodge()
			elif d.warning<.25:
				d.guard=true
		else:
			if absf(d.player_x-d.enemy_x)>132:
				if d.fire and d.stamina>=45: d.command()
				d.move_axis(d.direction(),.045)
			else:
				if d.fire and d.stamina>50: d.command()
				if d.stamina>32: d.attack()
		d.step(.045)
	return d

func test_tempo() -> void:
	var p=Progress.new();p.mastery=20
	for kind in Duel.TUNING:
		var t=Duel.TUNING[kind]
		check(minf(t.light,minf(t.heavy,t.chain))>=.38 and (t.lunge==0 or t.lunge>=.5),kind+" leaves time to react to every attack")
	var order=[Duel.TUNING["Training"],Duel.TUNING["Thornback"],Duel.TUNING["Cinderback"],Duel.TUNING["Ember Sentinel"]]
	var rising=true
	for i in range(3): rising=rising and order[i+1].light<order[i].light and order[i+1].hp>order[i].hp and order[i+1].damage>order[i].damage
	check(rising,"Opponents get faster, tougher and stronger in order")
	var d=Duel.new(p,"Thornback");d.player_x=500;d.enemy_x=590
	d._wind_up("combo");d.warning=.01
	d.guard=true;d.stamina=5.0;d.step(.02)
	check(d.hp==d.max_hp and d.stamina>5 and d.warning>0 and not d.heavy,"A perfect guard needs no stamina and a combo follows up lightly")
	d.guard=false;d.warning=.01;d.step(.02)
	check(d.hp<d.max_hp and d.recovering>0 and d.chain==0,"A combo ends in an opening")
	d=Duel.new(p,"Cinderback");d.player_x=300;d.enemy_x=650;d.timer=-.44;d.step(.02)
	check(d.lunging and d.warning>0,"Staying at range invites a lunge")
	while d.warning>0: d.step(1.0/60)
	check(d.hp<d.max_hp,"An unanswered lunge connects")
	d=Duel.new(p,"Ember Sentinel");d.enemy_hp=d.enemy_max*.5;d.step(.01)
	check(d.enraged and d.roar>0 and d.warning==0,"The Sentinel ignites at half health")
	var before=d.tune.light
	var attacked=false
	d.player_x=d.enemy_x-200
	for i in range(240):
		d.step(1.0/60)
		attacked=attacked or d.warning>0
	check(before<Duel.TUNING["Ember Sentinel"].light and d.roar==0 and attacked,"The second phase is faster and happens once")
	check(not Duel.new(p,"Ember Sentinel").enraged and Duel.TUNING["Ember Sentinel"].hp==420,"Phase two never leaks into the next fight")
	var strong=Progress.new();strong.mastery=100
	check(Duel.new(strong,"Thornback").enemy_max>Duel.new(p,"Thornback").enemy_max and Duel.new(strong,"Training").enemy_max==105,"The Wilds scale with Fire; practice does not")

const Quests = preload("res://scripts/quests.gd")

func test_prologue_rules() -> void:
	var p=Progress.new()
	check(p.has_companion() and not p.in_prologue(),"Journeys without prologue data are past the prologue")
	var legacy=Progress.new()
	legacy.restore_snapshot({"version":2,"stage":3,"player_name":"Jason","beast_name":"Vesper","affinity_mastery":{"ember":40},"bond":30})
	check(legacy.has_companion() and legacy.mastery==40 and legacy.bond==30,"Older saves keep their companion and progress")
	p.start_prologue()
	check(p.in_prologue() and not p.has_companion(),"A new story begins without a companion")
	check(not p.complete("hatch") and not p.complete("spar") and p.prologue=="arrive","Steps cannot be skipped or finished early")
	p.add_item("core_ember",5);p.studied=true;p.stage=3;p.bond=50
	check(not p.can_study() and not p.can_awaken() and not p.awaken(),"No affinity work before the pact")
	var d=Duel.new(p,"Thornback");d.command()
	check(not d.companion and not d.fire and d.casts==0 and d.enemy_hp==d.enemy_max,"No companion acts in battle before the pact")
	p.bond=0
	p.reward("Thornback",true,60,0);p.reward("Training",true,100,0)
	check(p.bond==0,"No bond can grow before there is a companion")
	check(p.complete("arrive") and p.complete("spar") and not p.complete("patrol"),"The rescue needs a real victory")
	p.marks["guarded"]=true
	check(p.complete("patrol") and p.complete("ask") and not p.complete("moss"),"Healing needs moonmoss")
	check(p.gather_moss(1) and not p.gather_moss(1) and not p.gather_moss(7),"Each clump of moss is gathered once")
	p.gather_moss(0);p.gather_moss(2)
	check(p.complete("moss") and p.complete("poultice") and p.complete("night") and p.hp==p.max_hp(),"A night at the infirmary restores health")
	check(not p.light_stone("sun") and Quests.stones_lit(p.marks)==0,"The wrong waystone stays dark")
	check(p.light_stone("wave") and not p.light_stone("root") and Quests.stones_lit(p.marks)==0,"A wrong order puts out every stone")
	p.light_stone("wave");p.light_stone("sun")
	var half=Progress.from_code(p.to_code())
	check(half.prologue=="stones" and Quests.stones_lit(half.marks)==2 and half.marks.guarded==true,"Prologue state survives saving")
	p.light_stone("root")
	check(p.complete("stones") and not p.complete("bloom") and p.take_bloom() and not p.take_bloom() and p.complete("bloom"),"The Lanternbloom is taken once")
	p.complete("brew");p.complete("heal")
	check(not p.complete("hatch"),"Hatching waits for a name")
	p.set_name("beast","Vesper")
	check(p.complete("hatch") and p.has_companion() and p.bond==5 and not p.complete("hatch"),"The pact happens once")
	check(p.complete("assess") and not p.in_prologue(),"The assessment ends the prologue")
	half.restore_snapshot({"version":2,"stage":1,"prologue":"nonsense","marks":[1]})
	check(not half.in_prologue() and half.marks.is_empty(),"Unknown prologue data never locks a journey")
	var w=World.new()
	var open=true
	for at in [Quests.HOLLOW,Quests.GLADE]+Quests.MOSS+Quests.STONES.map(func(s): return s.at):
		for block in w.collision_cache: open=open and not block.has_point(at)
	check(open,"Every quest place can be reached on foot")
	# A patient player walks in behind the guardian and out again.
	var walker=Vector2(2420,1945)
	var spotted=false
	for i in range(420):
		var t=.4+i/60.0
		walker=w.advance_walk(walker,(Vector2(Quests.GLADE.x-10,1945)-walker).limit_length(1.0) if i<200 else Vector2(-1,0),1.0/60)
		spotted=spotted or Quests.sees(Quests.elder(t),walker)
		if i==199: check(walker.distance_to(Quests.GLADE)<96,"The sneaking route reaches the Lanternbloom")
	check(not spotted,"The Lanternbloom can be taken without a fight")
	var watcher={"at":Vector2(0,0),"face":1.0}
	check(Quests.sees(watcher,Vector2(200,20)) and not Quests.sees(watcher,Vector2(-200,0)) and not Quests.sees(watcher,Vector2(40,200)),"The guardian sees ahead, not behind")
	for id in Quests.TALKS:
		for line in Quests.talk(id,"A","B",{}):
			if line[0]=="choice": check(line[1].size()==2,"Both choices exist: "+id)
			elif "{" in str(line): check(false,"Unfilled words in "+id)

func read_through(g,pick:int=0) -> void:
	var guard=0
	while g.mode=="talk" and guard<200:
		guard+=1
		if g.talk_lines[g.talk_line][0]=="choice": g.dispatch("choice_%d" % pick)
		else:
			g.queue_redraw()
			await process_frame
			g.talk_age=999.0
			g.dispatch("talk_next")

func use(g,at:Vector2) -> void:
	g.mode="hub"
	g.hero=at
	g.refresh_quest()
	g.dispatch("interact")

func win(g) -> void:
	g.duel.enemy_hp=0
	g.duel.result=1
	g.finish_duel(true)
	g.result_elapsed=1.0
	g.dispatch("return")

## The whole rescue, through the same actions a player uses.
func test_prologue_play(g) -> void:
	g.model=Progress.new()
	g.model.set_name("player","Jason")
	g.world=World.new()
	g.set_process(false)
	g.mode="intro";g.dialogue_index=0
	g.dispatch("next")
	check(g.mode=="hub" and g.model.prologue=="arrive" and g.model.stage==1,"The opening leads into the playable rescue")
	var sites={}
	for site in World.SITES: sites[site.id]=site.at
	use(g,sites.mentor);check(g.mode=="talk","Ivara speaks first");await read_through(g)
	g.mode="arena";g.dispatch("train");win(g)
	check(g.mode=="talk" and g.model.prologue=="patrol","Winning the bout sends the player out");await read_through(g)
	use(g,Quests.HOLLOW);await read_through(g)
	check(g.mode=="fight" and g.round_kind=="Thornback" and not g.duel.companion,"The rescue is fought alone")
	g.duel.result=-1;g.finish_duel(false);g.dispatch("return")
	check(g.model.prologue=="patrol" and g.mode=="hub","Losing the rescue only means trying again")
	g.model.hp=100
	use(g,Quests.HOLLOW);await read_through(g);win(g);await read_through(g,1)
	check(g.model.prologue=="ask" and g.model.marks.get("wait",false)==true,"The player's choice is remembered")
	use(g,sites.heal);await read_through(g)
	for at in Quests.MOSS: use(g,at)
	use(g,Quests.HOLLOW);await read_through(g)
	use(g,sites.heal);await read_through(g)
	check(g.model.prologue=="stones","The search for the cure begins")
	for stone in Quests.STONES: use(g,stone.at)
	await read_through(g)
	check(g.model.prologue=="bloom","Lit stones open the glade")
	g.world.clock=1.0
	g.hero=Quests.elder(1.0).at+Vector2(120,0)
	g.mode="hub"
	for i in range(60):
		if g.mode=="hub": g.advance_elder(1.0/60)
	check(g.mode=="fight" and g.round_kind=="Elder Thornback","Being seen starts the guardian's fight")
	win(g)
	check(g.model.marks.get("elder",false)==true and g.mode=="hub","The guardian stays beaten")
	use(g,Quests.GLADE);await read_through(g)
	use(g,sites.heal);await read_through(g)
	use(g,Quests.HOLLOW);await read_through(g)
	check(g.mode=="intro" and g.dialogue_index==2 and not g.model.has_companion(),"The egg comes only after the cure")
	g.mode="title";g.dispatch("continue")
	check(g.mode=="intro" and g.dialogue_index==2,"Closing the game during the hatching resumes it")
	g.dispatch("next");g.name_edit.text="Vesper";g.confirm_name();g.dispatch("next")
	check(g.mode=="hub" and g.model.prologue=="assess" and g.model.has_companion(),"Naming and the pact bring the companion")
	use(g,sites.lab);await read_through(g)
	check(not g.model.in_prologue() and g.objective().contains("counter"),"Chapter One follows the rescue")
	use(g,sites.lab)
	check(g.mode=="lab","Buildings work normally afterwards")
	# The researcher's theory, the trial and its aftermath.
	g.model.add_item("core_ember",2);g.model.bond=10;g.model.stage=3
	g.dispatch("study")
	check(g.mode=="talk" and g.talk_id=="theory" and g.model.studied,"The first Fire core brings out the theory");await read_through(g)
	check(g.mode=="lab" and g.model.count_item("core_ember")==2,"The theory costs nothing and returns to the lab")
	g.model.bond=0;g.dispatch("awaken")
	check(g.mode=="lab" and not g.model.fire,"The trial waits for a real bond")
	g.model.bond=10;g.dispatch("awaken")
	check(g.mode=="talk" and not g.model.fire and g.model.count_item("core_ember")==2,"No core is spent before the trial ends");await read_through(g,1)
	check(g.mode=="awakening" and g.model.fire and g.model.mastery==1 and g.model.count_item("core_ember")==0,"Fire awakens once the cores open")
	g.dispatch("return")
	check(g.mode=="awakening","The awakening cannot be dismissed before it happens")
	for age in [.3,1.6,2.5,2.7,4.0]:
		g.awaken_age=age;g.queue_redraw();await process_frame
	g.dispatch("return")
	check(g.mode=="talk" and g.talk_id=="ember" and "choice" in str(g.talk_lines[3]),"The researcher remembers how it was done");await read_through(g)
	check(g.mode=="hub" and not g.model.in_prologue(),"Life goes on with a small flame")
	g.set_process(true)

func test_finale(g) -> void:
	g.model=Progress.new()
	g.model.set_name("player","Jason");g.model.set_name("beast","Vesper")
	g.model.mastery=60;g.model.stage=3;g.model.played=0.0
	g.set_process(false)
	g.start_duel("Ember Sentinel","sentinel")
	g.duel.enemy_hp=0;g.duel.result=1;g.finish_duel(true)
	check(g.is_finale() and g.model.stage==4 and g.model.count_item("core_ember")==3,"Beating the Sentinel starts the finale and pays its reward")
	for at in [.1,1.0,1.8,1.95,3.0,4.5]:
		g.result_elapsed=at;g.queue_redraw();await process_frame
	check(g.hits.is_empty(),"The finale cannot be left by accident")
	g.result_elapsed=1.0;g.hurry_finale();g._process(.02)
	check(g.result_elapsed>=g.FINALE_CARD,"A tap skips ahead to the chapter card")
	g.result_elapsed=g.FINALE_CARD+3.0;g.queue_redraw();await process_frame
	check(g.hits.size()==1 and g.hits[0].action=="return","The chapter card leads back to town")
	g.dispatch("return")
	var cores=g.model.count_item("core_ember");var wins=g.model.victories
	g.mode="terminal";g.dispatch("replay_finale")
	check(g.is_finale(),"The finale can be watched again")
	g.result_elapsed=9.0;g.dispatch("return")
	check(g.mode=="hub" and g.model.count_item("core_ember")==cores and g.model.victories==wins,"Watching again gives nothing")
	g.model.stage=3;g.mode="terminal";g.dispatch("replay_finale")
	check(g.mode=="terminal","The finale stays hidden until it is earned")
	g.model.played=3725.0
	check(Progress.from_code(g.model.to_code()).play_time()=="1 h 02 min" and Progress.new().play_time().is_empty(),"Play time is saved, and unknown for older journeys")
	g.set_process(true)

const Vault = preload("res://scripts/vault.gd")

func test_vault_rules() -> void:
	var p=Progress.new();p.stage=3;p.mastery=20
	check(not p.in_ruin() and not p.vault_mark("v_gate"),"The thorns wait for the Sentinel to fall")
	p.stage=4
	check(p.in_ruin() and p.ruin=="tell" and not p.vault_mark("v_gate"),"Ivara comes first")
	check(not p.complete_ruin("gate") and p.complete_ruin("tell") and not p.complete_ruin("gate"),"The gate must really burn")
	check(not p.vault_mark("v_map") and p.vault_mark("v_gate") and not p.vault_mark("v_gate") and p.complete_ruin("gate"),"Vault steps keep their order and happen once")
	p.vault_mark("v_thorn2")
	check(not p.vault_mark("v_chest") and p.vault_mark("v_watch"),"The chest is guarded")
	var cores=p.count_item("core_ember")
	check(p.vault_mark("v_chest") and not p.vault_mark("v_chest") and p.count_item("core_ember")==cores+2,"The chest pays once")
	var copy=Progress.from_code(p.to_code())
	check(copy.ruin=="vault" and copy.marks.v_chest==true and copy.has_companion(),"Vault progress survives saving")
	copy.restore_snapshot({"version":2,"stage":4,"ruin":"nonsense","affinity_mastery":{"ember":50}})
	check(copy.ruin=="tell" and copy.in_ruin(),"Finished journeys from older versions can begin the vault")
	# Walk every route by flood fill, before and after the ways are opened.
	var v=Vault.new()
	for state in [[{},"nothing",["thorn1"]],[{"v_thorn1":true,"v_thorn2":true},"thorns",["watcher","brazier0","brazier1","brazier2","mural1","mural2","camp"]],[{"v_thorn1":true,"v_thorn2":true,"v_lit":true},"flames",["sentry"]],[{"v_thorn1":true,"v_thorn2":true,"v_watch":true},"watcher",["chest"]],[{"v_thorn1":true,"v_lit":true,"v_sentry":true,"v_hollow":true},"door",["basin","exit"]]]:
		v.marks=state[0]
		var solid=v.blockers()
		var seen={}
		var queue=[Vector2(810,1770)]
		while not queue.is_empty():
			var at=queue.pop_back()
			if seen.has(at) or not v.open_at(at,solid): continue
			seen[at]=true
			for d in [Vector2(15,0),Vector2(-15,0),Vector2(0,15),Vector2(0,-15)]: queue.append(at+d)
		var fine=true
		for place in v.places():
			if not place.id in state[2]: continue
			var reached=false
			for at in seen: reached=reached or (at.distance_to(place.at)<70 and v.near(at).get("id","")==place.id)
			if not reached: printerr("unreachable ",place.id)
			fine=fine and reached
		check(fine,"Everything can be reached once open: "+state[1])
		if state[1]=="flames": check(not seen.keys().any(func(q): return q.y<840),"The sentry's door stays shut until it falls")
	v=Vault.new();v.marks={"v_thorn1":true}
	v.light_brazier(0);v.step(1.0);v.light_brazier(1)
	check(not v.all_lit() and v.step(3.7)=="out" and v.flames.size()==1,"A draught puts a lone flame out")
	# Reach shortens every run; even so, only a sensible order is fast enough.
	var run=func(order):
		var spot=Vault.BRAZIERS[order[0]];var seconds=0.0
		for i in [order[1],order[2]]:
			seconds+=maxf(0,spot.distance_to(Vault.BRAZIERS[i])-70)/282.0;spot=Vault.BRAZIERS[i]
		return seconds
	check(run.call([1,0,2])<Vault.FLAME_TIME*.80 and run.call([1,2,0])<Vault.FLAME_TIME*.80,"Starting far away leaves time for all three")
	check(run.call([0,1,2])>Vault.FLAME_TIME,"Leaving the far brazier for the middle fails")
	var after=Vault.new();after.marks={"v_sentry":true,"v_map":true}
	check(not after.hollow_waits(),"Finished vaults stay finished")
	p.fire=true;var kept=p.count_item("core_earth")
	check("No core" in p.reward("Hollow Thornback",true,50,0) and p.count_item("core_earth")==kept,"A hollow beast gives no core")

func test_vault_play(g) -> void:
	g.model=Progress.new();g.model.set_name("player","Jason");g.model.set_name("beast","Vesper")
	g.model.mastery=60;g.model.stage=4;g.world=World.new();g.in_vault=false
	g.set_process(false)
	use(g,World.SITES[2].at);check(g.talk_id=="tell","Ivara asks what the Sentinel was guarding");await read_through(g)
	use(g,Quests.GATE);check(g.talk_id=="burned" and g.model.marks.v_gate==true,"Vesper burns the thorn wall");await read_through(g)
	use(g,Quests.GATE);await read_through(g)
	check(g.mode=="vault" and g.in_vault and g.model.ruin=="vault","The steps lead into the vault")
	g.save_game()
	check(Vector2(g.model.location.x,g.model.location.y)==Quests.GATE,"Saving below ground remembers the way in")
	var act=func(id):
		g.mode="vault"
		for place in g.vault.places():
			if place.id==id: g.interact_vault(place)
	act.call("thorn1");act.call("thorn2");act.call("watcher")
	check(g.round_kind=="Stone Watcher","The chest has a guard");win(g);act.call("chest")
	check(g.model.marks.get("v_chest",false)==true,"Beating it opens the chest")
	act.call("mural1");await read_through(g);act.call("mural2");await read_through(g);act.call("camp");await read_through(g)
	check(g.mode=="vault" and g.model.marks.took==true,"Clues can be read along the way")
	for i in range(3): act.call("brazier%d" % i)
	check(g.talk_id=="waking","Three flames wake the sentry");await read_through(g)
	check(g.mode=="fight" and g.round_kind=="Vault Sentry","The sentry fights")
	g.queue_redraw();await process_frame
	g.duel.result=-1;g.finish_duel(false);g.result_elapsed=1;g.dispatch("return")
	check(g.mode=="hub" and not g.in_vault and g.model.marks.v_lit==true,"Losing leads to the infirmary, and the flames stay lit")
	g.model.hp=100
	use(g,Quests.GATE);act.call("sentry");win(g)
	check(g.mode=="vault" and g.model.marks.v_sentry==true,"Victory opens the inner door")
	g.vault.step(5.0);act.call("basin")
	check(g.mode=="vault" and g.model.ruin=="vault","The basin waits behind the hollow beast")
	g.hero=Vector2(810,630);g._process(.01)
	check(g.talk_id=="hollow","It rises as the player enters");await read_through(g)
	check(g.round_kind=="Hollow Thornback","The hollow beast attacks");win(g)
	act.call("basin")
	check(g.talk_id=="map" and g.model.ruin=="debrief","The basin shows the map");await read_through(g)
	for i in range(4):
		g.vault.step(1.0);g.hero=Vector2(810,520);g.settle_view();g.queue_redraw();await process_frame
	act.call("exit")
	check(g.mode=="hub" and g.hero==Quests.GATE,"The steps lead back up")
	use(g,World.SITES[1].at)
	check(g.talk_id=="debrief" and "emptied" in str(g.talk_lines[2]),"Orrin studies the black core");await read_through(g)
	check(g.mode=="hub" and not g.model.in_ruin(),"The vault's story ends")
	use(g,Quests.GATE);check(g.in_vault and not g.objective().contains("Orrin"),"The vault stays open, with nothing left to chase")
	g.dispatch("title")
	check(not g.in_vault and g.mode=="title","Quitting from below is safe")
	g.set_process(true)

const Drowned = preload("res://scripts/drowned.gd")

func reach_from(v,start:Vector2) -> Dictionary:
	var solid=v.blockers();var seen={};var queue=[start]
	while not queue.is_empty():
		var at=queue.pop_back()
		if seen.has(at) or not v.open_at(at,solid): continue
		seen[at]=true
		for d in [Vector2(15,0),Vector2(-15,0),Vector2(0,15),Vector2(0,-15)]: queue.append(at+d)
	return seen

func usable_in(v,seen:Dictionary) -> Array:
	var ids=[]
	for place in v.places():
		for at in seen:
			if at.distance_to(place.at)<70 and v.near(at).get("id","")==place.id:
				ids.append(place.id)
				break
	return ids

func test_tide_rules() -> void:
	var p=Progress.new();p.stage=4;p.mastery=60
	check(not p.in_tide() and not p.tide_mark("t_gate"),"The river waits until the vault's story is told")
	p.ruin=Quests.COMPLETE
	check(p.in_tide() and not p.tide_mark("t_gate") and p.complete_tide("call"),"Orrin opens Chapter Two")
	check(not p.complete_tide("sluice") and p.tide_mark("t_gate") and p.complete_tide("sluice"),"The drain must be opened")
	check(not p.tide_mark("t_seal1") and p.tide_mark("t_husk") and p.tide_mark("t_seal1") and not p.awaken_water(),"Water needs both seals")
	p.tide_mark("t_stalker");p.tide_mark("t_seal2");p.hp=12;p.injury=3
	check(p.awaken_water() and p.water and p.hp==p.max_hp() and p.injury==0 and not p.awaken_water(),"Water awakens once and heals every wound")
	check(not p.tide_mark("t_stranger") and not p.complete_tide("drown"),"The Warden comes before the stranger")
	var copy=Progress.from_code(p.to_code())
	check(copy.water_mastery==1 and copy.tide=="drown" and copy.marks.t_awake==true and copy.mastery==60,"Water and Chapter Two survive saving")
	copy.restore_snapshot({"version":2,"stage":4,"ruin":"done","affinity_mastery":{"ember":100}})
	check(copy.in_tide() and copy.tide=="call" and not copy.water,"Finished vaults lead into Chapter Two")
	check("Water mastery +6" in p.reward("Thornback",true,80,0,2) and p.water_mastery==7,"Landing Tide in a won fight trains Water")
	p.water_mastery=39;p.reward("Thornback",true,80,0,9)
	check(p.water_mastery==Progress.WATER_CAP,"Water stops at its first cap")

func test_tide_combat() -> void:
	var p=Progress.new();p.stage=4;p.mastery=60
	var d=Duel.new(p,"Thornback");d.tide()
	check(d.tides==0 and d.stamina==100,"Tide does nothing before Water awakens")
	p.water_mastery=1
	d=Duel.new(p,"Thornback");d.player_x=500;d.enemy_x=620;d.hp=50;d.tide()
	check(d.tides==1 and d.hp>50 and d.slow>0 and d.tide_cd>0 and d.enemy_hp<d.enemy_max,"Tide hurts, slows and mends a little")
	var used=d.stamina;d.tide();check(d.stamina==used and d.tides==1,"Tide has a cooldown")
	var plain=Duel.new(p,"Thornback");plain.player_x=500;plain.enemy_x=590
	d.enemy_x=590;d.hp=100
	for x in [d,plain]: x._wind_up("light")
	for i in range(20):
		d.step(1.0/60);plain.step(1.0/60)
	check(d.warning>plain.warning+.08,"A slowed enemy takes longer to strike")
	var w=Duel.new(p,"Tide Warden");w.player_x=500;w.enemy_x=640
	var full=w.enemy_hp;w.command();var weak=full-w.enemy_hp
	check(w.shell==2 and weak<14,"Fire alone cannot get through the shell")
	w.stamina=100;w.tide();w.tide_cd=0;w.stamina=100;w.tide()
	check(w.shell==0 and w.recovering>0 and w.warning==0,"Two waves break the shell and open the Warden")
	full=w.enemy_hp;w.spell_cd=0;w.stamina=100;w.command()
	check(full-w.enemy_hp>weak*3,"Fire bites once the shell is gone")
	w.player_x=100;w.enemy_x=1100;w.recovering=0
	for i in range(60*9):
		w.warning=0;w.timer=1.0;w.enemy_x=1100;w.step(1.0/60)
	check(w.shell==2,"The shell grows back")
	w.enemy_hp=w.enemy_max*.5;w.step(.01)
	check(w.enraged and w.shell==3,"At half health the shell thickens")
	check(Duel.TUNING["Tide Warden"].light==.57,"The surge never leaks into the next fight")

func test_drowned_hall() -> void:
	var v=Drowned.new()
	var start=Vector2(870,1690)
	v.marks={};v.refresh()
	var low=usable_in(v,reach_from(v,start))
	check("wheel0" in low and "husk" in low and "exit" in low and not "wheel1" in low and not "chest" in low and not "stalker" in low,"Low water opens the eastern way only: "+str(low))
	v.marks={"t_high":true};v.refresh()
	var up=usable_in(v,reach_from(v,start))
	check("wheel1" in up and "chest" in up and not "husk" in up and not "stalker" in up and not "pool" in up,"High water floats the rafts north: "+str(up))
	v.marks={};v.refresh()
	var north=usable_in(v,reach_from(v,Vector2(870,810)))
	check("stalker" in north and "wheel1" in north and not "wheel0" in north,"Draining from the north opens the western way: "+str(north))
	v.marks={"t_husk":true};v.refresh();check("seal0" in usable_in(v,reach_from(v,start)),"The first seal can be reached")
	v.marks={"t_stalker":true};v.refresh();check("seal1" in usable_in(v,reach_from(v,Vector2(870,810))),"The second seal can be reached")
	v.marks={"t_high":true,"t_seal1":true,"t_seal2":true};v.refresh()
	check("pool" in usable_in(v,reach_from(v,start)),"Both seals open the way to the basin")
	v.marks={"t_high":true,"t_seal1":true,"t_seal2":true,"t_awake":true};v.refresh()
	check("warden" in usable_in(v,reach_from(v,start)),"The Warden can be faced again after a loss")
	v.marks={};v.level=.5
	var still=usable_in(v,reach_from(v,start))
	check(not "husk" in still and not "wheel1" in still and "wheel0" in still,"Nobody crosses while the water is moving")

func test_tide_play(g) -> void:
	g.model=Progress.new();g.model.set_name("player","Jason");g.model.set_name("beast","Vesper")
	g.model.mastery=60;g.model.stage=4;g.model.ruin="done";g.model.bond=50;g.world=World.new();g.in_vault=false
	g.set_process(false)
	use(g,World.SITES[1].at);check(g.talk_id=="call","Orrin starts Chapter Two");await read_through(g)
	use(g,Quests.SLUICE);check(g.talk_id=="open_drain","The drain opens");await read_through(g)
	use(g,Quests.SLUICE);await read_through(g)
	check(g.mode=="vault" and g.below=="tide" and g.model.tide=="drown","The drain leads under the river")
	var act=func(id):
		g.mode="vault"
		for place in g.vault.places():
			if place.id==id: g.interact_vault(place)
	act.call("wheel0");check(g.model.marks.t_high==true and g.vault.moving(),"A wheel raises the water")
	act.call("wheel0");check(g.model.marks.t_high==true,"The wheel waits for the water")
	for i in range(4): g.vault.step(1.0)
	act.call("chest");check(g.model.count_item("core_water")==2,"The chest holds Water cores")
	act.call("husk");check(g.round_kind=="Drowned Husk","The husk fights");g.queue_redraw();await process_frame;win(g)
	act.call("seal0")
	act.call("pool");check(g.mode=="vault","The basin sleeps until both seals wake")
	act.call("stalker");win(g);act.call("seal1")
	for i in range(4): g.vault.step(1.0)
	act.call("pool");check(g.talk_id=="basin","The basin calls");await read_through(g,1)
	check(g.mode=="awakening" and g.model.water and g.awaken_kind=="water","Water awakens")
	for age in [.3,1.6,2.5,2.7,4.0]:
		g.awaken_age=age;g.queue_redraw();await process_frame
	g.dispatch("return")
	check(g.talk_id=="words" and "I checked" in str(g.talk_lines),"Vesper speaks, and remembers how it was done");await read_through(g)
	check(g.mode=="fight" and g.round_kind=="Tide Warden" and g.duel.water,"The Tide Warden rises")
	g.duel.enemy_x=g.duel.player_x+150;g.dispatch("tide");check(g.duel.shell==1,"The Tide button strips the shell")
	g.queue_redraw();await process_frame
	g.duel.result=-1;g.finish_duel(false);g.result_elapsed=1;g.dispatch("return")
	check(g.mode=="hub" and g.model.water,"Losing to the Warden keeps Water")
	g.model.hp=100;use(g,Quests.SLUICE);act.call("warden");check(g.mode=="fight","The Warden can be fought again");win(g)
	g.mode="vault";g.hero=Vector2(870,400);g._process(.01)
	check(g.talk_id=="grey","The man in grey appears");await read_through(g)
	check(g.model.tide=="ashore" and g.mode=="vault","He leaves them standing")
	act.call("exit");use(g,World.SITES[1].at)
	check(g.talk_id=="ashore","Orrin hears about the first word");await read_through(g)
	check(not g.model.in_tide() and g.mode=="hub","Chapter Two ends")
	g.toast_time=0.0;g.bark="";g.bark_time=.01;g.advance_barks(.1)
	check(not g.bark.is_empty(),"Vesper talks while walking");g.queue_redraw();await process_frame
	for mode in ["terminal","inventory","settings","controls"]:
		g.mode=mode;g.queue_redraw();await process_frame
	g.mode="hub";g.bark="";g.set_process(true)

func test_leaps() -> void:
	var p=Progress.new();p.stage=4;p.mastery=60
	for kind in ["Hollow Thornback","Silt Stalker","Tide Warden"]:
		check(Duel.TUNING[kind].lunge>=.80 and Duel.TUNING[kind].lunge>Duel.PERFECT*2,kind+" gives time to read a leap")
		for gap in [100.0,320.0]:
			var d=Duel.new(p,kind);d.max_hp=99999;d.hp=99999
			var styles=[];var before=0.0
			for i in range(60*40):
				d.player_x=300;d.enemy_x=clampf(d.enemy_x,300+gap*.95,300+gap) if d.warning<=0 else d.enemy_x
				d.step(1.0/60)
				if d.warning>before and d.warning==d.warning_total: styles.append("leap" if d.lunging else "other")
				before=d.warning
			var twice=false
			for i in range(1,styles.size()): twice=twice or (gap<200 and styles[i]=="leap" and styles[i-1]=="leap")
			check(styles.size()>8 and not twice,"%s keeps a steady rhythm at %d" % [kind,gap])

func run_tests() -> void:
	test_leaps()
	test_tide_rules()
	test_tide_combat()
	test_drowned_hall()
	test_vault_rules()
	test_prologue_rules()
	test_tempo()
	var p=Progress.new()
	check(not p.can_awaken(),"Awakening starts locked")
	var old_save=Progress.new()
	check(old_save.restore_snapshot({"version":1,"stage":4,"coins":223,"cores":15,"affinity_mastery":{"ember":80}}) and old_save.player_name=="" and old_save.beast_name=="" and old_save.mastery==80 and old_save.coins==223,"Old save preserves progress and requests missing names")
	check(not old_save.ember_complete(),"Boss completion does not imply mastery completion")
	check(old_save.count_item("core_legacy")==15 and old_save.count_item("core_ember")==0 and old_save.fire_cap==80,"Migration preserves untyped stock and earned mastery cap")
	check(old_save.calibrate_legacy() and old_save.cores==15 and old_save.count_item("core_ember")==15 and not old_save.calibrate_legacy(),"Legacy calibration is one-for-one and cannot repeat")
	old_save.mastery=100
	check(old_save.ember_complete(),"Fire complete at mastery 100")
	check(not old_save.set_name("player","  ") and not old_save.set_name("beast","a".repeat(21)),"Empty and oversized names rejected")
	check(old_save.set_name("player","  Jason ") and old_save.set_name("beast","Vesper") and old_save.player_name=="Jason","Names are validated and trimmed")
	var restored=Progress.new()
	check(restored.restore_snapshot(old_save.snapshot()) and restored.player_name=="Jason" and restored.beast_name=="Vesper" and restored.mastery==100 and restored.cores==15,"Names and campaign survive snapshot restoration")
	var d=Duel.new(p,"Training")
	d.player_x=500
	d.enemy_x=630
	var before=d.enemy_hp
	d.command()
	check(d.enemy_hp==before and d.casts==0 and d.cast==0 and d.stamina==100 and d.effects.is_empty(),"Null-affinity snake cannot attack, even via keyboard")
	d.attack()
	check(d.enemy_hp==before and d.attack_windup>0 and d.effects.is_empty() and d.strike_index==1,"Physical strike has a wind-up, no premature impact effect")
	d.step(.2)
	check(d.enemy_hp<before and d.effects.size()==1 and d.effects[0].kind=="strike","Strike lands and emits effect after its wind-up")
	var corner = Duel.new(p,"Thornback")
	corner.player_x=85
	corner.enemy_x=210
	corner.dodge()
	check(corner.player_x>=corner.enemy_x+77 and corner.evade>0 and corner.stamina==75,"Neutral evade escapes left wall past nearby foe")
	check(is_equal_approx(corner.visual_player_x(),85.0),"Evade animation starts at original position")
	corner.step(.12)
	check(corner.visual_player_x()>85 and corner.visual_player_x()<corner.player_x,"Evade animation moves through intermediate positions")
	corner.step(.5)
	var escaped_x = corner.player_x
	corner.move_axis(1,.1)
	check(corner.player_x>escaped_x,"Movement remains responsive after corner escape")
	corner = Duel.new(p,"Thornback")
	corner.player_x=1195
	corner.enemy_x=1070
	corner.dodge()
	check(corner.player_x<=corner.enemy_x-77,"Neutral evade escapes right wall past nearby foe")
	var directional = Duel.new(p,"Thornback")
	directional.player_x=500
	directional.enemy_x=625
	directional.dodge(1)
	check(directional.player_x>=directional.enemy_x+77,"Forward evade rolls through nearby foe")
	var retreat = Duel.new(p,"Thornback")
	retreat.player_x=500
	retreat.enemy_x=625
	retreat.dodge()
	check(retreat.player_x<500,"Neutral evade retreats when there is room")
	var far = Duel.new(p,"Thornback")
	far.player_x=500
	far.enemy_x=700
	far.dodge(1)
	check(far.player_x<=far.enemy_x-77,"Forward roll does not overlap a distant foe")
	var reckless=Duel.new(p,"Thornback")
	reckless.player_x=500
	reckless.enemy_x=625
	for i in range(1600):
		if reckless.result!=0:break
		reckless.attack()
		reckless.step(.045)
	print("Reckless: hp=",reckless.hp," enemy=",reckless.enemy_hp)
	check(reckless.result==-1 or reckless.hp<35,"Reckless attack spam is punished")
	d=skilled_fight(p,"Training")
	print("Training: hp=",d.hp," enemy=",d.enemy_hp)
	check(d.result==1,"Timing-based training bout is winnable")
	p.reward("Training",true,40,0)
	check(p.training==1 and p.hp==100 and p.bond==5,"Training rewards bond and protects health")
	p.counter=true
	var hunt=skilled_fight(p,"Thornback")
	print("Thornback: hp=",hunt.hp," enemy=",hunt.enemy_hp)
	check(hunt.result==1,"A skilled unawakened fighter can beat a Thornback alone")
	p.reward("Thornback",true,int(hunt.hp),0)
	check(p.count_item("core_earth")==1 and p.count_item("core_ember")==0,"Thornback drops Earth, not Fire")
	check(not p.can_awaken(),"Research and core requirements gate awakening")
	p.collect("free_core","core")
	check(p.cores==2 and p.collect("free_core","core")=="" and p.cores==2,"Free core pickup is awarded once")
	p.collect("twig_a","twig")
	p.collect("herb_a","herb")
	check(p.inventory.twig==2 and p.inventory.herb==1,"Forage diverse items without combat")
	check(p.study() and not p.can_awaken(),"Fire analysis does not substitute Earth for Fire")
	var cinder=skilled_fight(p,"Cinderback")
	check(cinder.result==1,"Cinderback can be hunted before awakening")
	p.reward("Cinderback",true,int(cinder.hp),0)
	check(p.awaken() and p.fire and p.cores==1 and p.count_item("core_earth")==1 and p.mastery==1,"Core assimilation initializes Fire at mastery 1")
	check(not p.awaken(),"Duplicate awakening denied")
	var fire_duel=Duel.new(p,"Thornback")
	fire_duel.player_x=500
	fire_duel.enemy_x=900
	fire_duel.command()
	check(fire_duel.casts==1 and fire_duel.enemy_hp<fire_duel.enemy_max and fire_duel.effects[0].kind=="fire","Fire command hits at range and emits an impact") 
	var fire_miss=Duel.new(p,"Thornback")
	fire_miss.player_x=100
	fire_miss.enemy_x=950
	fire_miss.command()
	check(fire_miss.casts==0 and not fire_miss.cast_hit and fire_miss.cast_target<fire_miss.enemy_x and fire_miss.effects.is_empty(),"Missed Fire animates only to its true range, no false impact")
	var guard_duel=Duel.new(p,"Training")
	guard_duel.player_x=500
	guard_duel.enemy_x=625
	guard_duel.warning=.01
	guard_duel.guard=true
	guard_duel.step(.02)
	check(guard_duel.hp==100 and guard_duel.effects.any(func(e): return e.kind=="perfect_guard"),"Perfect guard emits feedback without damage")
	guard_duel.advance_visuals(1)
	check(guard_duel.effects.is_empty(),"Old visual effects expire")
	p.reward("Thornback",true,40,3)
	check(p.mastery==10,"Successful casting advances affinity mastery")
	p.reward("Thornback",false,0,0)
	check(p.injury==1 and p.max_hp()==90,"Defeat applies injury")
	check(p.treat("standard"),"Paid treatment succeeds")
	check(p.hp==100 and p.injury==0,"Infirmary heals injuries")
	var boss=skilled_fight(p,"Ember Sentinel")
	print("Boss: hp=",boss.hp," enemy=",boss.enemy_hp)
	check(boss.result==1,"Prepared player can defeat first boss by timing attacks")
	p.reward("Ember Sentinel",true,50,2)
	check(p.stage==4,"Campaign milestone recorded")
	# Separate economy fixtures so the battle regression remains comparable.
	var economy=Progress.new()
	economy.add_item("core_earth",5)
	check(not economy.study() and not economy.breakthrough() and not economy.spend_item("core_earth",6),"Wrong item, locked affinity and overspend rejected")
	economy.fire=true
	economy.practice(100,3)
	check(economy.mastery==20 and economy.fire_cap==20,"Practice stops at first mastery cap")
	check(not economy.breakthrough() and economy.cores==5,"Earth cannot buy Fire breakthrough")
	economy.add_item("core_ember",3)
	check(economy.breakthrough() and economy.fire_cap==40 and economy.mastery==20 and economy.count_item("core_ember")==2,"Breakthrough consumes matching core and raises cap, not mastery")
	check(not economy.breakthrough(),"Cannot skip required practice")
	economy.practice(100,2)
	check(economy.breakthrough() and economy.fire_cap==60 and economy.count_item("core_ember")==0,"Second breakthrough costs two Fire cores")
	economy.hp=42
	var recovery=Duel.new(economy,"Thornback")
	check(recovery.use_core("core_earth") and recovery.hp==67 and economy.hp==67 and economy.count_item("core_earth")==4,"Emergency recovery consumes Earth and updates persistent HP")
	check(not recovery.use_core("core_earth") and economy.count_item("core_earth")==4,"Cooldown rejects duplicate healing")
	recovery.step(8.1)
	economy.add_item("core_legacy")
	recovery.hp=92
	check(recovery.use_core("core_legacy") and recovery.hp==100 and economy.cores==4,"Legacy core works and healing clamps to maximum")
	recovery.step(8.1)
	recovery.hp=30
	check(not recovery.use_core("core_earth"),"Two heals per fight limit")
	var training_recovery=Duel.new(economy,"Training")
	training_recovery.hp=30
	check(not training_recovery.use_core("core_earth"),"Safe sparring cannot waste cores")
	var finished=Duel.new(economy,"Thornback")
	finished.hp=0
	check(not finished.use_core("core_earth"),"No healing after defeat")
	finished.hp=100
	check(not finished.use_core("core_earth"),"No healing at full HP")
	economy.coins=100
	check(not economy.upgrade_gear("blade"),"Gear upgrade requires materials")
	economy.add_item("twig",5)
	check(economy.upgrade_gear("blade") and economy.blade==2 and economy.coins==75 and economy.count_item("twig")==3,"Blade consumes exact material and coin cost")
	check(economy.upgrade_gear("armour") and economy.armour==2 and economy.coins==55 and economy.count_item("twig")==1,"Armour consumes exact material and coin cost")
	var armored=Duel.new(economy,"Thornback")
	armored.hp=100
	armored.player_x=500
	armored.enemy_x=625
	armored.warning=.01
	armored.step(.02)
	check(is_equal_approx(armored.hp,100.0-22.0*.88),"Armour genuinely reduces incoming damage")
	economy.hp=50
	economy.injury=1
	economy.add_item("herb")
	check(economy.treat("herb") and economy.hp==100 and economy.injury==0 and economy.count_item("herb")==0 and economy.coins==47,"Herb and coins pay for accelerated treatment")
	check(not economy.treat("standard"),"No treatment charged when fully healthy")
	economy.hp=10
	economy.coins=0
	check(not economy.treat("herb") and not economy.treat("standard") and economy.treat("charity") and economy.hp==100,"Broke players can recover without negative coins")
	check(Progress.TREATMENT_SECONDS.herb<Progress.TREATMENT_SECONDS.standard,"Herbs shorten treatment time")
	var save_path="user://pactborne_smoke_economy.json"
	var loaded=Progress.new()
	check(economy.save(save_path) and loaded.load_save(save_path) and loaded.cores==4 and loaded.fire_cap==60 and loaded.armour==2 and loaded.blade==2,"Atomic save preserves spent cores, mastery cap and gear")
	check(loaded.save(save_path) and loaded.load_save(save_path),"Atomic overwrite and reload succeed")
	var old_file=FileAccess.open(save_path,FileAccess.WRITE)
	old_file.store_string(JSON.stringify({"version":1,"stage":4,"player_name":"Jason","beast_name":"Vesper","hp":56,"injury":2,"coins":223,"cores":15,"affinity_mastery":{"ember":80},"blade":3,"inventory":{"twig":6,"herb":4},"looted":{"c1":true},"location":{"x":1500,"y":850}}))
	old_file.close()
	var migrated=Progress.new()
	check(migrated.load_save(save_path) and migrated.stage==4 and migrated.hp==56 and migrated.injury==2 and migrated.mastery==80 and migrated.cores==15 and migrated.count_item("core_legacy")==15 and migrated.count_item("herb")==4 and migrated.blade==3 and migrated.looted.has("c1") and migrated.location.x==1500,"Actual v1 JSON migration preserves campaign, names, wounds, loot, gear and location")
	check(migrated.save(save_path) and migrated.load_save(save_path) and migrated.cores==15,"Migrated save cannot re-award legacy cores")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))
	var world=World.new()
	var valid_atlases=true
	for i in range(12):
		valid_atlases = valid_atlases and Rect2(Vector2.ZERO,Woodland.PROPS.get_size()).encloses(Woodland.region(i,Woodland.PROP_BOUNDS))
	check(valid_atlases and Woodland.TERRAIN.get_size()==Vector2(1254,1254) and Woodland.ARENA.get_size()==Vector2(1672,941),"Woodland textures load and atlas regions remain inside their sources")
	# Regression for the white source-matte halo reported on Android. The three
	# foliage cells must keep substantial visible artwork, transparent gutters,
	# and very few opaque near-white/neutral pixels (they are not snow sprites).
	var prop_image = Woodland.PROPS.get_image()
	var clean_trees = true
	for i in range(3):
		var solid = 0
		var pale = 0
		for y in range(362):
			for x in range(i*362,(i+1)*362):
				var pixel = prop_image.get_pixel(x,y)
				if pixel.a > .5:
					solid += 1
					var low = minf(pixel.r,minf(pixel.g,pixel.b))
					var high = maxf(pixel.r,maxf(pixel.g,pixel.b))
					if low > 150.0/255.0 and high-low < 50.0/255.0:
						pale += 1
		clean_trees = clean_trees and solid > 18000 and solid < 80000 and pale < solid*.01
		clean_trees = clean_trees and prop_image.get_pixel(i*362,0).a < .01
	check(clean_trees,"Woodland foliage retains its silhouettes without opaque white matte halos")
	check(Woodland.walk_direction(Vector2.RIGHT,Vector2(.69,.72))==Vector2.RIGHT and Woodland.walk_direction(Vector2.DOWN,Vector2(.72,.69))==Vector2.DOWN,"Diagonal joystick jitter does not switch sprite sheets")
	check(Woodland.walk_direction(Vector2.RIGHT,Vector2(.2,-.9))==Vector2.UP,"Intentional turns change sprite direction")
	check(is_equal_approx(Woodland.advance_gait(0,141),.5) and is_equal_approx(Woodland.advance_gait(.5,0),.5),"Gait phase is proportional to actual traveled distance")
	_check_rigs()
	var quads=world.ground_batches.quad_count
	var total_meshes=world.ground_batches.chunks.size()
	var nearby_meshes=world.ground_batches.visible_count(Rect2(600,550,1600,720))
	var mesh_quads=0
	for chunk in world.ground_batches.chunks:
		mesh_quads+=chunk.mesh.surface_get_array_len(0)/4
	check(mesh_quads==quads and quads>1000 and total_meshes<25 and nearby_meshes<=12,"All ground quads are cached in a small number of visible atlas meshes")
	# Things standing in the river, or on the bridge, cast no ground shadow.
	var wet=["bridge_front","river_rock","reeds"]
	var grounded=world.furnishings.filter(func(item): return not item.kind in wet)
	check(world.furnishings.all(func(item): return not item.kind in wet or world.prop_shadow_layers(item).is_empty()),"River props skip ground shadows")
	check(world.shadow_batches.quad_count==2*grounded.size() and world.detail_batches.quad_count>=world.undergrowth.size(),"Directional and contact shadows plus undergrowth are cached once")
	# The overlapping projected shadows from v0.3.1 looked like floating
	# sprites. Ensure each foundation/root contact is below its actual sprite
	# and the low-alpha falloff stays close to the base, not down the path.
	var close_shadows=true
	var foundation_shapes=true
	var subtle_shadows=true
	for item in grounded:
		var layers=world.prop_shadow_layers(item)
		close_shadows=close_shadows and layers.size()==2
		for layer in layers:
			close_shadows=close_shadows and layer.rect.has_point(item.at) and layer.rect.end.y-item.at.y<=23
			subtle_shadows=subtle_shadows and layer.opacity>0 and layer.opacity<=.85
			foundation_shapes=foundation_shapes and layer.foundation==(item.kind in ["house","ruins"])
		subtle_shadows=subtle_shadows and layers[0].opacity<=.25 and layers[1].opacity>layers[0].opacity
	check(close_shadows,"Both scenery shadow layers touch the real footprint and stay close to the base")
	check(foundation_shapes,"Cottages and ruins use rounded foundation masks; natural props use ellipses")
	check(subtle_shadows,"Broad fill stays weak and contact shade gets the stronger weight")
	var shadow_masks=Woodland.prop_shadow_image()
	var n=Woodland.PROP_SHADOW_CELL
	check(shadow_masks.get_pixel(n/2,n/2).a<=.43 and shadow_masks.get_pixel(n+n/2,n/2).a<=.43 and shadow_masks.get_pixel(0,n/2).a==0 and shadow_masks.get_pixel(2*n-1,n/2).a==0,"Shadow masks are translucent with fully transparent outside edges")
	check(shadow_masks.get_pixel(n+int(n*.22),n/2).a>shadow_masks.get_pixel(int(n*.22),n/2).a,"Foundation mask gives an even shadow along the base rather than an oval puddle")
	print("World render geometry: ",quads," ground quads in ",total_meshes," chunks; ",nearby_meshes," visible for wide river crossing")
	check(world.path_cells.has(Vector2(640,768)) and not world.path_cells.has(Vector2(16,16)),"Paving follows existing routes instead of filling the map")
	var feathered=false
	for cover in world.path_cover.values():
		for value in cover:
			if value>.05 and value<.95: feathered=true
	check(feathered,"Paths have soft coverage at their edges")
	check(world._river_alpha(Vector2(1332,400)).y>.99 and world._river_alpha(Vector2(1190,400)).y<.01,"River art stays within its existing banks")
	check(world.undergrowth.size()>30 and world.furnishings.size()>world.trees.size(),"Decorative vegetation and depth-sorted props are present")
	check(world.move(Vector2(1245,400),Vector2(18,0)).x<1260,"River blocks off-bridge movement")
	# River shading, geometry and walkability must stay in the same corridor.
	var banks_aligned=true
	for y in range(0,2000,32):
		banks_aligned=banks_aligned and world._river_alpha(Vector2(1239,y)).y<.01 and world._river_alpha(Vector2(1426,y)).y<.01
		banks_aligned=banks_aligned and world._river_alpha(Vector2(1332,y)).y>.99
	check(banks_aligned,"Irregular shores stay inside the existing blocked river corridor")
	var depth_view=Rect2(0,0,3200,2000)
	var test_hero=Vector2(1500,700)
	var test_pet=Vector2(1520,750)
	world._prepare_depth(depth_view,1,test_hero,test_pet)
	var sorted_y=true
	var hero_index=-1
	var pet_index=-1
	for i in range(world.depth_layers.size()):
		if i>0 and world.depth_layers[i-1].at.y>world.depth_layers[i].at.y: sorted_y=false
		if world.depth_layers[i].kind=="hero": hero_index=i
		if world.depth_layers[i].kind=="companion": pet_index=i
	check(sorted_y and hero_index>=0 and pet_index>hero_index,"All tall scenery, beasts and both companions share feet-based depth order")
	world._prepare_depth(depth_view,1,test_hero,Vector2(1520,680))
	hero_index=-1
	pet_index=-1
	for i in range(world.depth_layers.size()):
		if world.depth_layers[i].kind=="hero": hero_index=i
		if world.depth_layers[i].kind=="companion": pet_index=i
	check(pet_index>=0 and hero_index>pet_index,"Companion travelling behind the player correctly draws first")
	var light_pos=world.trees[0]
	var h=world._tree_height(0)
	var under_canopy:Vector2=world._tree_shade_center(light_pos,h)
	check(world.actor_tint(under_canopy).r<world.ambient_tint(under_canopy).r,"Actor shading responds to nearby canopy shadows")
	var start=Vector2(650,780)
	var walk60=start
	for i in range(6): walk60=world.advance_walk(walk60,Vector2.RIGHT,1.0/60.0)
	var walk_stalled=world.advance_walk(start,Vector2.RIGHT,.1)
	check(walk60.distance_to(walk_stalled)<.01 and absf(walk_stalled.x-start.x-28.2)<.01,"Walking covers equal distance at 60 Hz and a brief frame stall")
	check(world.advance_walk(Vector2(1245,400),Vector2.RIGHT,.12).x<1260,"Walk substeps cannot tunnel across river colliders")
	var crossing=Vector2(1190,850)
	for i in range(18): crossing=world.move(crossing,Vector2(18,0))
	check(crossing.x>1410,"Bridge is walkable")
	var lanes=true
	for y in [World.BRIDGE_FAR+1,World.BRIDGE_NEAR-1]:
		var lane=Vector2(1200,y)
		for i in range(18): lane=world.move(lane,Vector2(18,0))
		lanes=lanes and lane.x>1410
	check(lanes and world.move(Vector2(1333,850),Vector2(0,60)).y<=World.BRIDGE_NEAR and world.move(Vector2(1333,850),Vector2(0,-60)).y>=World.BRIDGE_FAR,"Railings match the walkable width of the bridge")
	check(world.bridge_rise(Vector2(1333,850))>9.0 and world.bridge_rise(Vector2(1230,850))==0.0 and world.bridge_rise(Vector2(1333,400))==0.0,"Deck rise only applies on the bridge")
	check(world.on_bridge(Vector2(1333,915)).y<World.BRIDGE_NEAR and world.on_bridge(Vector2(700,915)).y==915,"Companion stays between the railings while crossing")
	var spaced=true
	for i in range(world.trees.size()):
		for j in range(i): spaced=spaced and world.trees[i].distance_to(world.trees[j])>70.0
	check(spaced and world.trees.size()>60,"Trees stay plentiful without merging into each other")
	var rocks_match=true
	var shader_code:String=load("res://shaders/woodland_ground.gdshader").code
	for rock in World.RIVER_ROCKS: rocks_match=rocks_match and shader_code.contains("vec3(%.1f, %.1f, %.1f)"%[rock.x,rock.y,rock.z])
	check(rocks_match,"River boulders and their shader foam share coordinates")
	var pickup=World.PICKUPS[0]
	check(world.near(pickup.at,{},1).type=="pickup","Forest item can be approached and interacted with")
	check(world.near(pickup.at,{pickup.id:true},1).is_empty(),"Collected pickups disappear")
	var beast=World.ENCOUNTERS[0]
	check(world.near(beast.at,{},1).type=="encounter","Visible enemy is an optional encounter")
	world.mark_encounter(beast.id,true)
	check(not world.encounter_available(beast.id),"Defeated encounter temporarily disappears")
	world.step(51)
	check(world.encounter_available(beast.id),"Ordinary encounter respawns")
	check(world.camera(Vector2(1500,1000),Vector2(1600,720))==Vector2(700,640),"Wide camera follows player without letterbox")
	var g=load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.set_process(false)
	# A developer's own save must not change which screen opens.
	g.model=Progress.new()
	g.dispatch("new")
	check(g.mode=="name_player" and g.name_edit.visible,"New journey opens player naming")
	# Name entry stays above the Android IME even when the view does not
	# resize; when a platform does resize, the band follows the visible top.
	for view in [Rect2(0,0,1280,720),Rect2(-160,0,1600,720),Rect2(0,0,1280,220)]:
		var occlusion:float = 560.0 if view.size.y==720.0 else 0.0
		var layout:Dictionary=g.naming_layout_for(view,occlusion)
		var usable=Rect2(view.position,Vector2(view.size.x,view.size.y-occlusion))
		check(usable.encloses(layout.field) and usable.encloses(layout.confirm) and usable.encloses(layout.back),"Name field and buttons remain visible with landscape keyboard / resized viewport")
		check(not layout.field.intersects(layout.confirm),"Name and confirm hit regions stay separate")
	var normal_layout:Dictionary=g.naming_layout_for(Rect2(0,0,1280,720),0.0)
	check(normal_layout.field.position.y<100 and normal_layout.confirm.position.y<100,"Name field and confirmation start near top before keyboard appears")
	check(g.name_edit.position==g.name_layout.field.position,"Actual LineEdit follows responsive layout")

	g.confirm_name()
	check(g.mode=="name_player" and not g.name_error.is_empty(),"Blank UI name stays on entry")
	g.name_edit.text="Jason"
	g.confirm_name()
	check(g.mode=="intro" and g.model.player_name=="Jason" and not g.name_edit.visible,"Player name leads to opening story")
	g.replaying=true
	g.dispatch("skip_prologue")
	for i in range(2):g.dispatch("next")
	check(g.mode=="name_beast" and g.name_edit.visible,"Beast naming occurs after hatching")
	g.name_edit.text="Vesper"
	g.confirm_name()
	check(g.mode=="intro" and g.dialogue_index==3 and g.model.beast_name=="Vesper","Beast name leads to pact scene")
	await test_prologue_play(g)
	await test_finale(g)
	await test_vault_play(g)
	await test_tide_play(g)
	g.model=economy
	g.mode="heal"
	economy.hp=50
	economy.coins=20
	g.dispatch("standard")
	check(g.treatment_kind=="standard" and economy.coins==20 and economy.hp==50,"Treatment charges only after completion")
	g.dispatch("return")
	check(g.treatment_kind.is_empty() and economy.coins==20 and economy.hp==50,"Cancelled treatment consumes nothing")
	g.model=p
	for state in ["title","intro","hub","arena","mentor","lab","heal","terminal","inventory","guide","forge","awakening","fight","result"]:
		g.mode=state
		if state in ["fight","result"]:
			g.duel=Duel.new(p,"Ember Sentinel")
			g.round_kind="Ember Sentinel"
			g.result_text="Smoke test."
			if state=="result":
				g.duel.result=1
				g.result_elapsed=.75
		g.queue_redraw()
		await process_frame
		await process_frame
		if state=="hub":
			check(g.ground_layer.visible and g.ground_layer.show_behind_parent and g.ground_layer.position==g.bounds.position-g.camera_origin(),"Ground shader layer follows camera world space behind the HUD")
		else:
			check(not g.ground_layer.visible,"Ground layer hidden outside exploration: "+state)
		print("Rendered state: ",state)
	# Exercise draw paths for active animation poses as well as idle.
	g.mode="fight"
	g.duel=Duel.new(p,"Ember Sentinel")
	g.duel.player_x=540
	g.duel.enemy_x=665
	g.duel.attack()
	for dt in [.08,.12,.08]:
		g.duel.step(dt)
		g.queue_redraw()
		await process_frame
	g.duel.dodge(-1)
	g.duel.step(.12)
	g.queue_redraw()
	await process_frame
	g.duel=Duel.new(p,"Ember Sentinel")
	g.duel.player_x=540
	g.duel.enemy_x=665
	g.duel.command()
	g.duel.warning=.7
	g.duel.heavy=true
	g.queue_redraw()
	await process_frame
	g.duel.warning=.01
	g.duel.step(.02)
	g.queue_redraw()
	await process_frame
	g.mode="hub"
	g.hero=Vector2(2740,450)
	g.companion_pos=g.hero+Vector2(-36,19)
	g.world_direction=Vector2.LEFT
	g.world_moving=true
	g.queue_redraw()
	await process_frame
	g.update_layout()
	g._press_at(g.joy_center()+Vector2(35,-35),2)
	check(g.joy_value.x>0 and g.joy_value.y<0,"Thumbstick accepts diagonal movement")
	g.reset_joy()
	check(g.joy_value==Vector2.ZERO,"Touch release stops movement")
	await _check_touch(g)
	_check_v1_safety(g)
	_check_sound(g)
	_check_keyboard(g)
	g.queue_free()
	# The audio thread needs a moment to drop finished playbacks.
	await create_timer(.6).timeout
	print("SMOKE TEST COMPLETE: ",failures," failures")
	quit(1 if failures else 0)

func _check_rigs() -> void:
	var sheet=Rect2(Vector2.ZERO,Rig.TEX.get_size())
	var inside=true
	for name in Rig.PARTS: inside=inside and sheet.encloses(Rig.PARTS[name][0])
	check(inside,"Rig parts stay inside their atlas")
	var frames:Array=[]
	for i in range(4): frames.append(Rig.front_frame(false,true,(i+.5)*TAU/4.0))
	check(frames==["down2","down1","down3","down1"] and Rig.front_frame(true,false,3.0)=="up0","Front walk alternates leading legs through a passing pose")
	check(is_equal_approx(fposmod(12.0*Woodland.STRIDES,1.0),0.0),"Gait clock wraps on a whole stride")
	var loops=true
	var first=Rig.walk_pose(0.0,1.0)
	var last=Rig.walk_pose(TAU,1.0)
	for key in first: loops=loops and (absf(first[key]-last[key])<.001 if first[key] is float else first[key]==last[key])
	check(loops,"Side walk cycle loops without a pop")
	# Animation must observe the duel, never change it.
	var duel=Duel.new(Progress.new(),"Thornback")
	duel.player_x=600
	duel.enemy_x=720
	duel.attack()
	duel.step(.1)
	var before=[duel.hp,duel.enemy_hp,duel.player_x,duel.enemy_x,duel.stamina,duel.swing,duel.warning]
	for i in range(5): BattleArt.hero_pose(duel,i*.1,0.0)
	BattleArt.shake(duel)
	check(before==[duel.hp,duel.enemy_hp,duel.player_x,duel.enemy_x,duel.stamina,duel.swing,duel.warning],"Combat posing leaves the simulation untouched")
	duel.step(.1)
	check(BattleArt.shake(duel).length()<=12.0 and BattleArt.hit_stop("strike")>0.0 and BattleArt.hit_stop("dodge")==0.0,"Impact feedback is bounded and limited to contacts")
	for i in range(3): duel.advance_visuals(.1)
	check(BattleArt.shake(duel)==Vector2.ZERO,"Camera kick settles within a third of a second")

func _touch(g,pos:Vector2,index:int,pressed:bool) -> void:
	var event=InputEventScreenTouch.new()
	event.position=g.to_global(pos)
	event.index=index
	event.pressed=pressed
	g._input(event)

func _slide(g,pos:Vector2,index:int) -> void:
	var event=InputEventScreenDrag.new()
	event.position=g.to_global(pos)
	event.index=index
	g._input(event)

func _check_touch(g) -> void:
	var fits=true
	var apart=true
	for size in [Vector2(1280,720),Vector2(1600,720),Vector2(1280,960)]:
		var view=Rect2((Vector2(1280,720)-size)*.5,size)
		var safe=Touch.safe_rect(view,Vector2(2576,1159),Rect2(90,0,2486,1159))
		var spots=Touch.cluster(safe)
		var rest=Touch.stick_rest(safe)
		fits=fits and view.encloses(Rect2(rest,Vector2.ZERO).grow(Touch.STICK_RADIUS)) and rest.x-view.position.x>=185
		for name in spots:
			fits=fits and view.encloses(Rect2(spots[name][0],Vector2.ZERO).grow(spots[name][1])) and not Touch.stick_zone(view).has_point(spots[name][0]-Vector2(spots[name][1],0))
			for other in spots:
				if name!=other and not "interact" in [name,other]: apart=apart and spots[name][0].distance_to(spots[other][0])>spots[name][1]+spots[other][1]
	check(fits,"Thumb controls stay on screen and clear of the steering side at every aspect ratio")
	check(apart,"Combat buttons never overlap")
	check(Touch.stick_response(Vector2(8,0))==Vector2.ZERO and is_equal_approx(Touch.stick_response(Vector2(0,80)).length(),1.0) and Touch.stick_response(Vector2(40,0)).x>.2,"Stick has a dead zone, analogue middle and early full tilt")

	g.set_process(false)
	g.release_all()
	g.mode="hub"
	g.hero=Vector2(700,830)
	g.settle_view()
	g.queue_redraw()
	await process_frame
	await process_frame
	var spot:Vector2=g.bounds.position+Vector2(430,420)
	_touch(g,spot,0,true)
	check(g.joy_index==0 and g.joy_value==Vector2.ZERO and g.joy_base==spot,"Joystick forms under a thumb placed away from the ring")
	_slide(g,spot+Vector2(80,0),0)
	check(is_equal_approx(g.joy_value.x,1.0),"Sliding from that point steers")
	_slide(g,spot+Vector2(400,0),0)
	_slide(g,spot+Vector2(200,0),0)
	check(g.joy_value.x<-.5,"Stick base follows a long slide so reversing responds at once")
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(g.joy_index==-99 and g.joy_value==Vector2.ZERO,"Interrupted touches cannot leave the hero walking")

	var twig=World.PICKUPS[0]
	g.model.looted.erase(twig.id)
	g.hero=twig.at+Vector2(80,0)
	g.collect_nearby()
	var untouched=not g.model.looted.has(twig.id)
	g.hero=twig.at+Vector2(20,0)
	g.collect_nearby()
	var stock=g.model.inventory.duplicate()
	g.collect_nearby()
	check(untouched and g.model.looted.has(twig.id) and g.model.inventory==stock,"Items are picked up by walking over them, exactly once")

	g.hero=World.SITES[0].at
	g.settle_view()
	var door:Vector2=World.SITES[0].at-g.camera_origin()+g.bounds.position-Vector2(0,30)
	g.tap_world(door+Vector2(300,0))
	var ignored=g.mode=="hub"
	g.tap_world(door)
	check(ignored and g.mode=="arena","Tapping the highlighted target interacts; tapping elsewhere does not")

	g.start_duel("Training")
	g.queue_redraw()
	await process_frame
	await process_frame
	var spots=Touch.cluster(g.safe)
	_touch(g,g.joy_center()+Vector2(70,0),0,true)
	_touch(g,spots.guard[0],1,true)
	check(g.joy_value.x>.5 and g._held("guard"),"Moving and guarding work together with two thumbs")
	_touch(g,spots.guard[0],1,false)
	check(g.joy_value.x>.5 and not g._held("guard"),"Releasing guard keeps the movement thumb")
	_touch(g,spots.strike[0]+Vector2(spots.strike[1]+8,0),1,true)
	check(g.duel.swing>0,"Strike accepts a slightly missed tap")
	_touch(g,spots.strike[0],1,false)
	var swings:int=g.duel.strike_index
	g.duel.step(.48)
	_touch(g,spots.strike[0],1,true)
	var waited=g.duel.strike_index==swings
	for i in range(14):
		g.advance_queue(1.0/60.0)
		g.duel.step(1.0/60.0)
	check(waited and g.duel.strike_index==swings+1,"An early strike tap is buffered and lands once")
	g.duel.attack_cd=.67
	_touch(g,spots.strike[0],1,true)
	for i in range(20): g.advance_queue(1.0/60.0)
	g.duel.attack_cd=0
	g.advance_queue(1.0/60.0)
	check(g.duel.strike_index==swings+1,"Stale taps expire instead of firing late")
	_touch(g,Vector2(g.safe.position.x+60,130),2,true)
	g.advance_retreat(.2)
	var stayed=g.mode=="fight"
	_touch(g,Vector2(g.safe.position.x+60,130),2,false)
	g.advance_retreat(.5)
	stayed=stayed and g.mode=="fight"
	_touch(g,Vector2(g.safe.position.x+60,130),2,true)
	g.advance_retreat(.6)
	check(stayed and g.mode=="result","Retreat needs a deliberate hold")

func _check_v1_safety(g) -> void:
	# Never touch the developer's real save or settings here.
	var now="user://smoke_now.json"
	var before="user://smoke_previous.json"
	for path in [now,before]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var first=Progress.new()
	first.set_name("player","First")
	first.stage=3
	first.add_item("twig",4)
	first.fire=true
	check(Progress.archive(now,before) and not Progress.has_previous(before) and not first.swap_previous(now,before),"Nothing to archive or restore on a fresh install")
	first.save(now)
	Progress.archive(now,before)
	var second=Progress.new()
	second.set_name("player","Second")
	second.stage=1
	second.save(now)
	check(Progress.has_previous(before) and second.swap_previous(now,before) and second.player_name=="First" and second.count_item("twig")==4,"A replaced journey can be restored")
	check(second.swap_previous(now,before) and second.player_name=="Second","Restoring keeps the other journey too")
	var copy=Progress.from_code("  "+first.to_code()+"\n")
	check(copy!=null and copy.snapshot()==first.snapshot(),"Save code carries a whole journey")
	var code:String=first.to_code()
	var refused=true
	for bad in ["","hello","PACT1-","PACT1--5","PACT1-AAAA-99999999999",code.left(code.length()/2),code.replace("PACT1","PACT9"),Progress.new().to_code()]:
		refused=refused and Progress.from_code(bad)==null
	check(refused,"Damaged, foreign and empty save codes are refused")
	for path in [now,before]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

	var pupil=Progress.new()
	pupil.fire=true
	pupil.mastery=5
	var idle:String=pupil.reward("Thornback",true,80,0)
	var trained:String=pupil.reward("Thornback",true,80,2)
	pupil.mastery=20
	var capped:String=pupil.reward("Thornback",true,80,4)
	check(idle.contains("hit with Ember") and trained.contains("+6 (11/100)") and capped.contains("cap of 20") and capped.contains("1 Fire core.") and pupil.mastery==20,"Victory explains why Fire mastery did or did not grow")

	var honest=true
	for foe in World.ENCOUNTERS:
		var hunter=Progress.new()
		hunter.reward(foe.kind,true,80,0)
		var fire_drop:bool=hunter.count_item("core_ember")>0
		honest=honest and foe.desc.contains("Fire core")==fire_drop and foe.desc.contains("Earth core")!=fire_drop
	check(honest,"Creature descriptions name the core they really drop")

	var prefs="user://smoke_settings.json"
	var a=Settings.new()
	a.change_size("stick_size",1)
	for i in range(9): a.change_size("button_size",-1)
	a.toggle("left_handed")
	a.save(prefs)
	var b=Settings.new()
	b.load_from(prefs)
	check(is_equal_approx(b.stick_size,1.1) and is_equal_approx(b.button_size,.8) and b.left_handed and b.shake,"Settings persist and stay within limits")
	var file=FileAccess.open(prefs,FileAccess.WRITE)
	file.store_string('{"stick_size":900,"button_size":"big","shake":"no"}')
	file.close()
	var c=Settings.new()
	c.load_from(prefs)
	check(is_equal_approx(c.stick_size,1.2) and is_equal_approx(c.button_size,1.0) and c.shake,"Broken settings fall back safely")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(prefs))

	var fits=true
	for size in [Vector2(1280,720),Vector2(1600,720),Vector2(1280,960)]:
		var view=Rect2((Vector2(1280,720)-size)*.5,size)
		var safe=Touch.safe_rect(view,Vector2.ZERO,Rect2())
		for scale in Settings.SIZES:
			for left in [false,true]:
				fits=fits and view.encloses(Rect2(Touch.stick_rest(safe,scale,left),Vector2.ZERO).grow(Touch.STICK_RADIUS*scale)) and Touch.stick_zone(view,left).has_point(Touch.stick_rest(safe,scale,left))
				var spots=Touch.cluster(safe,scale,left)
				for name in spots:
					var area=Rect2(spots[name][0],Vector2.ZERO).grow(spots[name][1])
					fits=fits and view.encloses(area) and area.position.y>view.position.y+100 and not Touch.stick_zone(view,left).intersects(area)
	check(fits,"Every control size and both hands fit every aspect ratio")

	g.release_all()
	g.model=Progress.new()
	g.model.set_name("player","Keeper")
	g.model.stage=3
	g.mode="title"
	g.dispatch("new")
	check(g.mode=="confirm_new" and g.model.player_name=="Keeper","New journey asks before leaving an existing one")
	g.go_back()
	check(g.mode=="title" and g.model.stage==3,"Backing out keeps the journey")
	g.dispatch("settings")
	var opened=g.mode=="settings"
	g.go_back()
	check(opened and g.mode=="title","Settings open from the title and Back closes them")
	g.start_duel("Training")
	g.go_back()
	check(g.mode=="fight" and not g.get_tree().quit_on_go_back,"Android Back cannot quit or abandon a fight")
	var preset=ConfigFile.new()
	preset.load("res://export_presets.cfg")
	check(preset.get_value("preset.2.options","version/name")==ProjectSettings.get_setting("application/config/version"),"Title and Android package share one version")
	g.mode="title"

func _check_sound(g) -> void:
	var s=g.sound
	var loaded=true
	for name in Sound.EFFECTS: loaded=loaded and s.streams[name]!=null and s.streams[name].get_length()>.03 and s.streams[name].get_length()<6.0
	for name in Sound.LOOPS: loaded=loaded and s.loops[name].stream!=null and s.loops[name].stream.loop and s.loops[name].stream.get_length()>10.0
	check(loaded,"Every sound loads and every song loops")
	check(g.world.surface(Vector2(1333,850))=="wood" and g.world.surface(Vector2(1800,850))=="stone" and g.world.surface(Vector2(2050,1150))=="grass","Footsteps know bridge, path and grass")
	for i in range(30): s.scene("hub",1250.0,.1)
	var close:float=s.gains.river
	for i in range(30): s.scene("hub",2700.0,.1)
	check(close>.5 and s.gains.river==0.0 and s.song=="explore" and s.gains.explore==1.0,"River fades with distance while the song plays")
	for i in range(30): s.scene("fight",0.0,.1)
	check(s.gains.battle==1.0 and s.gains.explore==0.0 and s.gains.title==0.0,"Battle music replaces exploration music")
	var duel=Duel.new(Progress.new(),"Thornback")
	duel.player_x=600
	duel.enemy_x=720
	s.begin_duel()
	duel.attack()
	duel.step(.01)
	s.listen(duel)
	var swung:bool=s.last_played=="swing"
	for i in range(20):
		duel.step(.01)
		s.listen(duel)
	check(swung and s.last_played=="hit","A strike is heard as a swing, then a hit")
	var before=[duel.hp,duel.enemy_hp,duel.stamina,duel.effects.size()]
	duel.heavy=true
	duel.warning=.5
	s.listen(duel)
	check(s.last_played=="roar" and before==[duel.hp,duel.enemy_hp,duel.stamina,duel.effects.size()],"Heavy attacks roar a warning; listening changes nothing")
	var volume=Settings.new()
	for i in range(20): volume.change_volume("music_volume",-1)
	s.apply(volume)
	var silent:bool=AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Effects"))
	for i in range(20): volume.change_volume("music_volume",1)
	s.apply(volume)
	check(silent and volume.music_volume==1.0 and not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")),"Volume sliders clamp, and zero is silent for that bus only")

func _key(g,code:int) -> void:
	var event=InputEventKey.new()
	event.physical_keycode=code
	event.pressed=true
	g._input(event)

func _click(g,button:int,pos:Vector2) -> void:
	var event=InputEventMouseButton.new()
	event.button_index=button
	event.position=g.to_global(pos)
	event.pressed=true
	g._input(event)

func _check_keyboard(g) -> void:
	var b=Bindings.new()
	var complete=true
	for entry in Bindings.ACTIONS: complete=complete and b.keys.has(entry[0]) and not b.label(entry[0]).is_empty()
	check(complete and b.keys.size()==Bindings.ACTIONS.size() and b.action_for(KEY_Q)=="command" and b.action_for(-MOUSE_BUTTON_RIGHT)=="strike" and b.action_for(KEY_J)=="strike","Q commands Ember, right click strikes, and old keys still work")
	b.rebind("command",KEY_SPACE)
	check(b.keys.command==KEY_SPACE and b.keys.guard==KEY_Q,"Taking a used key swaps the two controls")
	b.rebind("heal_core",KEY_J)
	check(b.action_for(KEY_J)=="heal_core" and not b.rebind("strike",KEY_ESCAPE) and not b.rebind("strike",-MOUSE_BUTTON_LEFT),"A chosen key beats an alternate; menu keys stay reserved")
	var copy=Bindings.new()
	copy.restore(JSON.parse_string(JSON.stringify(b.keys)))
	var same=true
	for action in b.keys: same=same and copy.keys[action]==b.keys[action]
	copy.restore({"strike":"nonsense","guard":KEY_ESCAPE})
	check(same and copy.keys==Bindings.DEFAULTS,"Custom keys survive a restart; bad data falls back to defaults")

	var kept=g.settings
	g.settings=Settings.new()
	g.release_all()
	g.mode="hub"
	g.hero=World.SITES[0].at
	_key(g,KEY_E)
	check(g.mode=="arena" and not g.touch_mode,"Interact key opens a building and hides the joystick")
	g.start_duel("Ember Sentinel")
	g.duel.fire=true
	_click(g,MOUSE_BUTTON_RIGHT,Vector2(640,360))
	check(g.duel.swing>0 and g.joy_index==-99,"Right click strikes without creating a joystick")
	g.duel.swing=0
	g.duel.attack_cd=0
	_click(g,MOUSE_BUTTON_LEFT,g.bounds.position+Vector2(300,420))
	check(g.duel.swing>0 and g.joy_index==-99,"Left click on the scene also strikes")
	_key(g,KEY_Q)
	check(g.duel.cast>0,"Q casts Ember")
	_key(g,KEY_ESCAPE)
	check(g.mode=="fight","Escape never abandons a fight")
	g.mode="controls"
	g.dispatch("bind_command")
	_key(g,KEY_ESCAPE)
	var cancelled:bool=g.rebinding.is_empty() and g.settings.bindings.keys.command==KEY_Q
	check(cancelled and g.mode=="controls","Escape cancels a key change")
	g.settings=kept
	g.mode="title"
