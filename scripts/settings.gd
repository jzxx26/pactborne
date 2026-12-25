extends RefCounted
## Device preferences. Kept apart from the campaign save on purpose, so
## neither can damage the other.
const Bindings = preload("res://scripts/bindings.gd")
const PATH = "user://pactborne_settings.json"
const SIZES = [.8,.9,1.0,1.1,1.2]
var stick_size: float = 1.0
var button_size: float = 1.0
var music_volume: float = .7
var effects_volume: float = .9
var left_handed: bool = false
var shake: bool = true
var show_fps: bool = false
var bindings = Bindings.new()

func change_size(which: String, direction: int) -> void:
	if not which in ["stick_size","button_size"]: return
	set(which,SIZES[clampi(_nearest(get(which))+direction,0,SIZES.size()-1)])

func change_volume(which: String, direction: int) -> void:
	if which in ["music_volume","effects_volume"]: set(which,clampf(snappedf(get(which)+direction*.1,.1),0.0,1.0))

func toggle(which: String) -> void:
	if which in ["left_handed","shake","show_fps"]: set(which,not get(which))

func save(path: String = PATH) -> bool:
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify({"music_volume":music_volume,"effects_volume":effects_volume,"stick_size":stick_size,"button_size":button_size,"left_handed":left_handed,"shake":shake,"show_fps":show_fps,"keys":bindings.keys}))
	return f.get_error()==OK

func load_from(path: String = PATH) -> void:
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary: return
	for key in ["stick_size","button_size"]:
		if data.get(key) is float: set(key,SIZES[_nearest(data[key])])
	for key in ["music_volume","effects_volume"]:
		if data.get(key) is float: set(key,clampf(snappedf(data[key],.1),0.0,1.0))
	for key in ["left_handed","shake","show_fps"]:
		if data.get(key) is bool: set(key,data[key])
	bindings.restore(data.get("keys"))

static func _nearest(value: float) -> int:
	var best = 0
	for i in range(SIZES.size()):
		if absf(SIZES[i]-value)<absf(SIZES[best]-value): best = i
	return best
