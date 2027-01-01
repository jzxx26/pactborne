extends RefCounted
## Keyboard and mouse controls. Codes are physical key codes; mouse buttons are
## stored negative. Each action has one key the player can change, plus fixed
## alternates that step aside when the player gives that key another job.
const ACTIONS = [
	["up","Move up"],["left","Move left"],["down","Move down"],["right","Move right"],
	["interact","Interact"],["terminal","Terminal"],
	["strike","Strike"],["command","Ember ability"],["tide","Tide ability"],["stone","Stone ability"],["jolt","Jolt ability"],["guard","Guard (hold)"],["evade","Evade"],
	["heal_core","Heal with a core"],["cycle_core","Switch core"],["retreat","Retreat (hold)"]]
const DEFAULTS = {"up":KEY_W,"left":KEY_A,"down":KEY_S,"right":KEY_D,"interact":KEY_E,"terminal":KEY_TAB,
	"strike":-MOUSE_BUTTON_RIGHT,"command":KEY_Q,"tide":KEY_R,"stone":KEY_T,"jolt":KEY_G,"guard":KEY_SPACE,"evade":KEY_SHIFT,"heal_core":KEY_F,"cycle_core":KEY_C,"retreat":KEY_X}
const ALTERNATES = {"up":KEY_UP,"left":KEY_LEFT,"down":KEY_DOWN,"right":KEY_RIGHT,"interact":KEY_ENTER,"terminal":KEY_I,
	"strike":KEY_J,"command":KEY_K,"evade":KEY_L,"heal_core":KEY_H}
# Reserved so the menus always work and no one can lock themselves out.
const RESERVED = [KEY_ESCAPE,KEY_F3,KEY_F11,KEY_NONE,-MOUSE_BUTTON_LEFT,-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN,-MOUSE_BUTTON_WHEEL_LEFT,-MOUSE_BUTTON_WHEEL_RIGHT]
var keys: Dictionary = DEFAULTS.duplicate()

static func code_of(event: InputEvent) -> int:
	if event is InputEventKey: return event.physical_keycode
	if event is InputEventMouseButton: return -event.button_index
	return KEY_NONE

func action_for(code: int) -> String:
	if code==KEY_NONE: return ""
	for action in keys:
		if keys[action]==code: return action
	for action in ALTERNATES:
		if ALTERNATES[action]==code: return action
	return ""

func held(action: String) -> bool:
	if _down(keys.get(action,KEY_NONE)): return true
	var spare: int = ALTERNATES.get(action,KEY_NONE)
	return spare!=KEY_NONE and not spare in keys.values() and _down(spare)

static func _down(code: int) -> bool:
	if code<0: return Input.is_mouse_button_pressed(-code)
	return code!=KEY_NONE and Input.is_physical_key_pressed(code)

## Taking a key from another action hands that action the old key, so every
## action always keeps a working control.
func rebind(action: String, code: int) -> bool:
	if not keys.has(action) or code in RESERVED: return false
	for other in keys:
		if other!=action and keys[other]==code: keys[other]=keys[action]
	keys[action]=code
	return true

func reset() -> void:
	keys=DEFAULTS.duplicate()

func restore(data) -> void:
	reset()
	if not data is Dictionary: return
	for action in DEFAULTS:
		var code=data.get(action)
		if code is float or code is int: rebind(action,int(code))

func label(action: String) -> String:
	return code_label(keys.get(action,KEY_NONE))

static func code_label(code: int) -> String:
	if code<0:
		return {MOUSE_BUTTON_RIGHT:"Right click",MOUSE_BUTTON_MIDDLE:"Middle click",MOUSE_BUTTON_LEFT:"Left click"}.get(-code,"Mouse %d" % -code)
	# Show what is printed on this player's keyboard, not the US layout.
	var printed=KEY_NONE
	if DisplayServer.get_name()!="headless": printed=DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(printed if printed!=KEY_NONE else code)
