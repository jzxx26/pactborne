extends Node
## All audio playback. It observes game state and never changes it.
## Files are synthesized by tools/build_audio.py.
const VOICES = 12
const MUSIC_DB = -4.0
# Quiet arrangements get a lift so songs feel equally present.
const SONG_DB = {"title":4.0,"explore":1.0,"battle":-2.0}
const FADE = 1.1
const VARIANTS = {"step_grass":3,"step_stone":3,"step_wood":3,"swing":2,"hit":2}
const EFFECTS = ["tap","back","confirm","pickup","coins","heal","swing0","swing1","hit0","hit1","wood_hit","hurt","block","perfect","counter","dodge","claw","slam","growl","roar","creak","fire_cast","fire_hit","tide_cast","tide_hit","wheel","stone_cast","stone_block","quake","slab","glass","jolt_cast","jolt_hit","bolt","thunder","gather","discharge","ring","toll","flap","dive","spark","switch","forge","victory","defeat","awaken",
	"step_grass0","step_grass1","step_grass2","step_stone0","step_stone1","step_stone2","step_wood0","step_wood1","step_wood2"]
const LOOPS = ["title","explore","battle","river","forest","rain"]
const LEVELS = {"tap":-9.0,"back":-9.0,"confirm":-8.0,"step_grass":-17.0,"step_stone":-15.0,"step_wood":-14.0,"swing":-8.0,"dodge":-6.0,
	"growl":-6.0,"roar":-2.0,"creak":-8.0,"pickup":-6.0,"coins":-9.0,"heal":-6.0,"victory":-3.0,"defeat":-3.0,"claw":-5.0,"forge":-6.0,"hurt":-2.0,"slab":-3.0,"quake":-1.0,"thunder":-9.0,"gather":-5.0,"ring":-5.0,"flap":-9.0,"switch":-6.0,"spark":-5.0}
# Which song and how much forest each screen wants.
const SCENES = {"title":"title","confirm_new":"title","settings":"title","controls":"title","intro":"title","name_player":"title","name_beast":"title",
	"hub":"explore","arena":"explore","lab":"explore","mentor":"explore","heal":"explore","terminal":"explore","inventory":"explore","guide":"explore","forge":"explore",
	"talk":"explore","vault":"title","fight":"battle","result":"","awakening":""}
var streams: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var loops: Dictionary = {}
var gains: Dictionary = {}
var song: String = ""
var river_near: float = 0.0
var last_played: String = ""
var _next: int = 0
var _swings: int = 0
var _evade: float = 0.0
var _cast: float = 0.0
var _warning: float = 0.0

func _ready() -> void:
	for bus in ["Music","Effects"]:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
			AudioServer.set_bus_send(AudioServer.bus_count-1,"Master")
	if AudioServer.get_bus_effect_count(0)==0:
		# Overlapping impacts must never crackle on a small speaker.
		var limiter=AudioEffectHardLimiter.new()
		limiter.ceiling_db=-1.0
		AudioServer.add_bus_effect(0,limiter)
	for name in EFFECTS: streams[name]=load("res://assets/audio/%s.wav" % name)
	for i in range(VOICES):
		var voice=AudioStreamPlayer.new()
		voice.bus="Effects"
		add_child(voice)
		voices.append(voice)
	for name in LOOPS:
		var player=AudioStreamPlayer.new()
		if name=="rain":
			var wet:AudioStreamWAV=load("res://assets/audio/rain.wav")
			wet.loop_mode=AudioStreamWAV.LOOP_FORWARD
			wet.loop_end=int(wet.get_length()*wet.mix_rate)
			player.stream=wet
		else:
			player.stream=load("res://assets/audio/%s.ogg" % name)
			player.stream.loop=true
		player.bus="Effects" if name in ["river","forest","rain"] else "Music"
		player.volume_db=-80.0
		add_child(player)
		loops[name]=player
		gains[name]=0.0

func _exit_tree() -> void:
	# Let the mixer release every playback before the engine shuts down.
	for player in voices+loops.values():
		player.stop()
		player.stream=null
	streams.clear()

func apply(settings) -> void:
	for pair in [["Music",settings.music_volume],["Effects",settings.effects_volume]]:
		var bus=AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_mute(bus,pair[1]<=.001)
		# Squared: equal slider steps then sound like equal steps.
		AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,pair[1]*pair[1])))

func play(name:String,pitch:float=1.0,vary:float=.05) -> void:
	var file=name
	if VARIANTS.has(name): file=name+str(randi()%VARIANTS[name])
	if not streams.has(file): return
	last_played=name
	var voice:AudioStreamPlayer=null
	for i in range(VOICES):
		var candidate=voices[(_next+i)%VOICES]
		if not candidate.playing:
			voice=candidate
			break
	if voice==null: voice=voices[_next]
	_next=(voices.find(voice)+1)%VOICES
	voice.stream=streams[file]
	voice.volume_db=LEVELS.get(name,0.0)
	voice.pitch_scale=pitch*randf_range(1.0-vary,1.0+vary)
	voice.play()

## Cut something short, when what it announced is not going to happen.
func hush(name:String) -> void:
	for voice in voices:
		if voice.playing and voice.stream==streams.get(name): voice.stop()

## Cross-fades toward whatever the current screen should sound like.
func scene(mode:String,hero_x:float,delta:float,rain:float=0.0) -> void:
	song=SCENES.get(mode,"explore")
	river_near=pow(1.0-clampf((absf(hero_x-1332.0)-70.0)/560.0,0.0,1.0),1.6) if mode=="hub" else 0.0
	var wild=smoothstep(900.0,1700.0,hero_x)
	var wanted={"river":river_near*.68,"forest":lerpf(.35,.9,wild) if mode=="hub" else (.30 if mode=="fight" and rain<=0.0 else 0.0),"rain":rain}
	for name in LOOPS:
		var goal:float=wanted.get(name,1.0 if name==song else 0.0)
		gains[name]=move_toward(gains[name],goal,delta/FADE)
		var player:AudioStreamPlayer=loops[name]
		if gains[name]<=.001:
			if player.playing: player.stop()
			continue
		player.volume_db=linear_to_db(gains[name]*gains[name])+(0.0 if name in wanted else MUSIC_DB+SONG_DB[name])
		if not player.playing: player.play()

func step_on(surface:String) -> void:
	play("step_"+surface,1.0,.09)

var _tide: float = 0.0
var _stone: float = 0.0
var _jolt: float = 0.0
var _dive: float = 0.0

func begin_duel() -> void:
	_tide=0.0
	_stone=0.0
	_jolt=0.0
	_dive=0.0
	_swings=0
	_evade=0.0
	_cast=0.0
	_warning=0.0

## Turns this frame's changes in the duel into sound.
func listen(duel) -> void:
	var boss:bool=duel.kind in ["Ember Sentinel","Hollow Warden","Stoneback","Steeple Ram","The Proctor"]
	var wooden:bool=duel.kind in ["Training","Vault Sentry","Stone Watcher","Trial Construct","Wound Construct","The Proctor"]
	if duel.strike_index!=_swings: play("swing")
	if duel.evade>_evade: play("dodge")
	if duel.cast>_cast:
		play("fire_cast")
		if duel.cast_hit: play("fire_hit",1.0,.04)
	if duel.tide_cast>_tide:
		play("tide_cast")
		if duel.tide_hit: play("tide_hit",1.0,.04)
	_tide=duel.tide_cast
	if duel.stone_cast>_stone: play("stone_cast")
	_stone=duel.stone_cast
	if duel.jolt_cast>_jolt:
		play("jolt_cast")
		if not duel.gathering: hush("gather")
		if duel.jolt_hit: play("jolt_hit",1.0,.04)
	_jolt=duel.jolt_cast
	if duel.dive>_dive: play("dive")
	_dive=duel.dive
	if duel.warning>_warning:
		if duel.gathering: play("gather",1.0,0.0)
		elif duel.bolting: play("spark",.62)
		elif duel.quaking: play("roar",.58)
		elif duel.sunk: play("slab",.8)
		elif wooden: play("creak",.8 if duel.heavy else 1.0)
		elif duel.lunging: play("growl",1.38,.02)
		elif duel.heavy: play("roar",.80 if boss else 1.0)
		else: play("growl",.72 if boss else 1.0)
	_swings=duel.strike_index
	_evade=duel.evade
	_cast=duel.cast
	_warning=duel.warning
	for event in duel.effects:
		if event.age!=0.0: continue
		match event.kind:
			"quake": play("quake")
			"stone_block": play("stone_block")
			"bolt": play("bolt",1.0,.06)
			"discharge": play("discharge")
			"toll": play("toll",1.0,0.0)
			"dive": play("hit",1.3)
			"sink":
				if not duel.sunk: play("slam",.7)
			"shell_break":
				play("perfect",.62)
				play("tide_hit",.75)
			"shell_up": play("tide_cast",.72)
			"ignite":
				play("roar",.62)
				play("fire_hit",.7)
			"strike": play("wood_hit" if wooden else "hit")
			"counter": play("counter")
			"hurt": play("hurt")
			"block": play("block")
			"perfect_guard": play("perfect")
			"enemy_swing": play("slam" if duel.impact_heavy else "claw",.85 if boss else 1.0)

func pause(on:bool) -> void:
	AudioServer.set_bus_mute(0,on)
