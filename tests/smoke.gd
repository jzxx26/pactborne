extends SceneTree
const Progress = preload("res://scripts/progress.gd")
const Duel = preload("res://scripts/duel.gd")
var failures: int = 0

func check(condition: bool, description: String) -> void:
	if not condition:
		printerr("FAIL: " + description)
		failures += 1
	else:
		print("PASS: " + description)

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var p = Progress.new()
	check(not p.can_awaken(), "Awakening starts locked")
	var d = Duel.new(p,"Training")
	d.player_x = 500
	d.enemy_x = 630
	for i in range(10):
		d.attack()
		d.step(0.5)
		if d.result != 0: break
	check(d.result == 1, "Training opponent can be defeated with physical strikes")
	p.reward("Training",true,40,0)
	check(p.training == 1 and p.hp == 100 and p.bond == 5,"Training rewards bond and does not injure")
	p.counter = true
	p.reward("Thornback",true,75,0)
	p.reward("Thornback",true,65,0)
	check(not p.can_awaken(),"Research gate blocks premature awakening")
	p.studied = true
	check(p.awaken() and p.fire and p.cores == 0 and p.mastery == 1, "Core assimilation initializes Fire at mastery 1")
	check(not p.awaken(),"Duplicate awakening denied")
	var fire_duel = Duel.new(p,"Thornback")
	fire_duel.player_x = 500
	fire_duel.enemy_x = 900
	fire_duel.command()
	check(fire_duel.casts == 1 and fire_duel.enemy_hp < fire_duel.enemy_max,"Fire command hits at range")
	p.reward("Thornback",true,40,3)
	check(p.mastery == 10,"Successful casting advances affinity mastery")
	p.reward("Thornback",false,0,0)
	check(p.injury == 1 and p.max_hp() == 90,"Defeat applies injury")
	p.heal()
	check(p.hp == 100 and p.injury == 0,"Infirmary heals injuries")
	var boss = Duel.new(p,"Ember Sentinel")
	boss.player_x = 600
	boss.enemy_x = 725
	for i in range(30):
		boss.guard = true
		boss.attack()
		boss.command()
		boss.step(0.48)
		if boss.result != 0: break
	check(boss.result == 1, "Prepared player can defeat first boss")
	p.reward("Ember Sentinel",true,50,2)
	check(p.stage == 4,"Campaign milestone recorded")
	var g = load("res://scenes/main.tscn").instantiate()
	root.add_child(g)
	await process_frame
	g.model = p
	for state in ["title","intro","hub","arena","mentor","lab","heal","wilds","terminal","awakening","fight","result"]:
		g.mode = state
		if state in ["fight","result"]:
			g.duel = Duel.new(p,"Ember Sentinel")
			g.round_kind = "Ember Sentinel"
			g.result_text = "Smoke test."
			if state == "result": g.duel.result = 1
		g.queue_redraw()
		await process_frame
		await process_frame
		print("Rendered state: ",state)
	g.queue_free()
	await process_frame
	print("SMOKE TEST COMPLETE: ",failures," failures")
	quit(1 if failures else 0)
