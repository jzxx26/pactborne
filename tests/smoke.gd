extends SceneTree
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
const World = preload("res://scripts/world.gd")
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

func run_tests() -> void:
	var p=Progress.new()
	check(not p.can_awaken(),"Awakening starts locked")
	var old_save=Progress.new()
	check(old_save.restore_snapshot({"version":1,"stage":4,"coins":223,"cores":15,"affinity_mastery":{"ember":80}}) and old_save.player_name=="" and old_save.beast_name=="" and old_save.mastery==80 and old_save.coins==223,"Old save preserves progress and requests missing names")
	check(not old_save.ember_complete(),"Boss completion does not imply mastery completion")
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
	check(not p.can_awaken(),"Research and core requirements gate awakening")
	p.collect("free_core","core")
	check(p.cores==2 and p.collect("free_core","core")=="" and p.cores==2,"Free core pickup is awarded once")
	p.collect("twig_a","twig")
	p.collect("herb_a","herb")
	check(p.inventory.twig==1 and p.inventory.herb==1,"Forage diverse items without combat")
	p.studied=true
	check(p.awaken() and p.fire and p.cores==0 and p.mastery==1,"Core assimilation initializes Fire at mastery 1")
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
	p.heal()
	check(p.hp==100 and p.injury==0,"Infirmary heals injuries")
	var boss=skilled_fight(p,"Ember Sentinel")
	print("Boss: hp=",boss.hp," enemy=",boss.enemy_hp)
	check(boss.result==1,"Prepared player can defeat first boss by timing attacks")
	p.reward("Ember Sentinel",true,50,2)
	check(p.stage==4,"Campaign milestone recorded")
	var world=World.new()
	var valid_atlases=true
	for i in range(12):
		valid_atlases = valid_atlases and Rect2(Vector2.ZERO,Woodland.PROPS.get_size()).encloses(Woodland.region(i,Woodland.PROP_BOUNDS))
		valid_atlases = valid_atlases and Rect2(Vector2.ZERO,Woodland.ACTORS.get_size()).encloses(Woodland.region(i,Woodland.ACTOR_BOUNDS))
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
	check(Woodland.hero_frame(Vector2.DOWN,false,5.0)==0 and Woodland.hero_frame(Vector2.UP,false,5.0)==3 and Woodland.hero_frame(Vector2.LEFT,false,5.0)==6,"Explorer idle poses follow all four directions")
	check(Woodland.hero_frame(Vector2.DOWN,true,.16)==1 and Woodland.hero_frame(Vector2.UP,true,.27)==5 and Woodland.hero_frame(Vector2.RIGHT,true,.16)==7,"Directional walk animation selects step frames")
	check(Woodland.walk_direction(Vector2.RIGHT,Vector2(.69,.72))==Vector2.RIGHT and Woodland.walk_direction(Vector2.DOWN,Vector2(.72,.69))==Vector2.DOWN,"Diagonal joystick jitter does not switch sprite sheets")
	check(Woodland.walk_direction(Vector2.RIGHT,Vector2(.2,-.9))==Vector2.UP,"Intentional turns change sprite direction")
	check(is_equal_approx(Woodland.advance_gait(0,141),.5) and is_equal_approx(Woodland.advance_gait(.5,0),.5),"Gait phase is proportional to actual traveled distance")
	var anchors_ok=true
	for frame in range(9):
		var feet=Vector2(100,100)
		for face in [-1.0,1.0]:
			var rect=Woodland.hero_rect(frame,feet,face)
			var anchor=rect.position.x+Woodland.HERO_ANCHOR_X[frame]*Woodland.HERO_SCALE*face
			anchors_ok=anchors_ok and is_equal_approx(anchor,feet.x) and is_equal_approx(rect.end.y,feet.y)
	check(anchors_ok,"Left and right walking frames share a stable body and ground anchor")
	var quads=world.ground_batches.quad_count
	var total_meshes=world.ground_batches.chunks.size()
	var nearby_meshes=world.ground_batches.visible_count(Rect2(600,550,1600,720))
	var mesh_quads=0
	for chunk in world.ground_batches.chunks:
		mesh_quads+=chunk.mesh.surface_get_array_len(0)/4
	check(mesh_quads==quads and quads>1000 and total_meshes<25 and nearby_meshes<=12,"All ground quads are cached in a small number of visible atlas meshes")
	check(world.shadow_batches.quad_count==world.furnishings.size() and world.detail_batches.quad_count>=world.undergrowth.size(),"Shadows and undergrowth are cached once")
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
	var start=Vector2(650,780)
	var walk60=start
	for i in range(6): walk60=world.advance_walk(walk60,Vector2.RIGHT,1.0/60.0)
	var walk_stalled=world.advance_walk(start,Vector2.RIGHT,.1)
	check(walk60.distance_to(walk_stalled)<.01 and absf(walk_stalled.x-start.x-28.2)<.01,"Walking covers equal distance at 60 Hz and a brief frame stall")
	check(world.advance_walk(Vector2(1245,400),Vector2.RIGHT,.12).x<1260,"Walk substeps cannot tunnel across river colliders")
	var crossing=Vector2(1190,850)
	for i in range(18): crossing=world.move(crossing,Vector2(18,0))
	check(crossing.x>1410,"Bridge is walkable")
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
	for i in range(3):g.dispatch("next")
	check(g.mode=="name_beast" and g.name_edit.visible,"Beast naming occurs after hatching")
	g.name_edit.text="Vesper"
	g.confirm_name()
	check(g.mode=="intro" and g.dialogue_index==3 and g.model.beast_name=="Vesper","Beast name leads to pact scene")
	g.model=p
	for state in ["title","intro","hub","arena","mentor","lab","heal","terminal","awakening","fight","result"]:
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
	g.queue_free()
	await process_frame
	print("SMOKE TEST COMPLETE: ",failures," failures")
	quit(1 if failures else 0)
