extends RefCounted
## Device preferences. Kept apart from the campaign save on purpose, so
## neither can damage the other.
const PATH = "user://pactborne_settings.json"
const SIZES = [.8,.9,1.0,1.1,1.2]
var stick_size: float = 1.0
var button_size: float = 1.0
var left_handed: bool = false
var shake: bool = true
var show_fps: bool = false

func change_size(which: String, direction: int) -> void:
	if not which in ["stick_size","button_size"]: return
	set(which,SIZES[clampi(_nearest(get(which))+direction,0,SIZES.size()-1)])

func toggle(which: String) -> void:
	if which in ["left_handed","shake","show_fps"]: set(which,not get(which))

func save(path: String = PATH) -> bool:
	var f = FileAccess.open(path,FileAccess.WRITE)
	if not f: return false
	f.store_string(JSON.stringify({"stick_size":stick_size,"button_size":button_size,"left_handed":left_handed,"shake":shake,"show_fps":show_fps}))
	return f.get_error()==OK

func load_from(path: String = PATH) -> void:
	if not FileAccess.file_exists(path): return
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary: return
	for key in ["stick_size","button_size"]:
		if data.get(key) is float: set(key,SIZES[_nearest(data[key])])
	for key in ["left_handed","shake","show_fps"]:
		if data.get(key) is bool: set(key,data[key])

static func _nearest(value: float) -> int:
	var best = 0
	for i in range(SIZES.size()):
		if absf(SIZES[i]-value)<absf(SIZES[best]-value): best = i
	return best
