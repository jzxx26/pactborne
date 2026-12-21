extends SceneTree
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
const World = preload("res://scripts/world.gd")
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
	var d=Duel.new(p,"Training")
	d.player_x=500
	d.enemy_x=630
	var before=d.enemy_hp
	d.command()
	check(d.enemy_hp==before and d.casts==0 and d.cast==0 and d.stamina==100,"Null-affinity snake cannot attack, even via keyboard")
	d.attack()
	check(d.enemy_hp==before and d.attack_windup>0,"Physical strike has a wind-up")
	d.step(.2)
	check(d.enemy_hp<before,"Strike lands after its wind-up")
	var corner = Duel.new(p,"Thornback")
	corner.player_x=85
	corner.enemy_x=210
	corner.dodge()
	check(corner.player_x>=corner.enemy_x+77 and corner.evade>0 and corner.stamina==75,"Neutral evade escapes left wall past nearby foe")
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
	check(fire_duel.casts==1 and fire_duel.enemy_hp<fire_duel.enemy_max,"Fire command hits at range")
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
	check(world.move(Vector2(1245,400),Vector2(18,0)).x<1260,"River blocks off-bridge movement")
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
	g.model=p
	for state in ["title","intro","hub","arena","mentor","lab","heal","terminal","awakening","fight","result"]:
		g.mode=state
		if state in ["fight","result"]:
			g.duel=Duel.new(p,"Ember Sentinel")
			g.round_kind="Ember Sentinel"
			g.result_text="Smoke test."
			if state=="result":g.duel.result=1
		g.queue_redraw()
		await process_frame
		await process_frame
		print("Rendered state: ",state)
	g.mode="hub"
	g.update_layout()
	g._press_at(g.joy_center()+Vector2(35,-35),2)
	check(g.joy_value.x>0 and g.joy_value.y<0,"Thumbstick accepts diagonal movement")
	g.reset_joy()
	check(g.joy_value==Vector2.ZERO,"Touch release stops movement")
	g.queue_free()
	await process_frame
	print("SMOKE TEST COMPLETE: ",failures," failures")
	quit(1 if failures else 0)
