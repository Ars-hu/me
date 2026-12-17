extends Node

signal changed
signal bindings_changed
var config_path := "user://controls_config.json"
const ACTIONS := {
	"walk_forward":"Вперёд", "walk_back":"Назад", "walk_left":"Влево", "walk_right":"Вправо",
	"crouch":"Присед", "interact":"Взаимодействие", "drop":"Бросить",
	"flashlight":"Фонарь", "turn_around":"Разворот на 180°", "pause_game":"Управление / пауза"
}
const PADDLES := ["deck_l4", "deck_r4", "deck_l5", "deck_r5"]
const DECK_DEFAULT := ["crouch", "drop", "turn_around", "flashlight"]
# Each array stores default, minimum, maximum, increment. Booleans are switches.
const OPTIONS := {
	"mouse_sens":[1.0,0.05,5.0,0.05], "mouse_invert":false, "raw":true, "mouse_toggle":false,
	"touch_x":[1.0,0.05,5.0,0.05], "touch_y":[1.0,0.05,5.0,0.05],
	"acceleration":[0.0,0.0,2.0,0.05], "smoothing":[0.04,0.0,0.3,0.01],
	"joystick":[1,0,2,1], "touch_toggle":true, "edge_dead_margin_px":[12,0,160,1],
	"gyro":false, "gyro_sens":[1.0,0.05,6.0,0.05], "gyro_dead":[0.03,0.0,0.5,0.01],
	"gyro_invert_x":false,"gyro_invert_y":false,
	"pad_x":[2.8,0.2,9.0,0.1], "pad_y":[2.1,0.2,9.0,0.1],
	"inner":[0.16,0.0,0.45,0.01], "outer":[0.04,0.0,0.45,0.01],
	"curve":[0,0,1,1], "pad_invert":false, "pad_toggle":true,
	"rumble":[0.75,0.0,1.0,0.05], "deck":false, "ui_scale":[1.0,0.8,1.3,0.05]
}
# Normalized centers in the safe rectangle, per-button size and opacity.
const HUD := {
	"stick":[0.145,0.74,1.0,0.65], "crouch":[0.91,0.85,1.0,0.7],
	"interact":[0.90,0.62,1.15,0.8], "drop":[0.77,0.81,1.0,0.7],
	"flashlight":[0.91,0.39,0.9,0.7], "pause_game":[0.935,0.095,0.75,0.7]
}
const MOUSE_BASE := 100000000
const TRIGGER_BASE := 200
var opts := {}
var layout := HUD.duplicate(true)
var deck := DECK_DEFAULT.duplicate()
var keys := {}
var buttons := {}
var originals := {}
var dirty := false
var delay := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for a in ACTIONS.keys() + PADDLES:
		var events := InputMap.action_get_events(a)
		originals[a] = [events[0].physical_keycode, events[1].button_index]
	load_config()

func load_config() -> void:
	var data := {}
	if FileAccess.file_exists(config_path):
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(config_path)) == OK and json.data is Dictionary:
			data = json.data
	for k in OPTIONS:
		var spec = OPTIONS[k]
		var v = data.get(k)
		if spec is bool:
			opts[k] = v if v is bool else spec
		else:
			if not _number(v):
				v = spec[0]
			v = clampf(v,spec[1],spec[2])
			opts[k] = int(v) if spec[0] is int else float(v)
	layout = read_layout(data.get("layout"))
	if layout.is_empty():
		layout = HUD.duplicate(true)
	deck = DECK_DEFAULT.duplicate()
	var saved = data.get("deck_actions")
	if saved is Array and saved.size() == 4:
		for i in 4:
			if saved[i] is String and ACTIONS.has(saved[i]):
				deck[i] = saved[i]
	keys = _load_bindings(data.get("keys"), false)
	buttons = _load_bindings(data.get("buttons"), true)
	apply_bindings()

func _number(v) -> bool:
	return (v is float or v is int) and is_finite(v)

func read_layout(data) -> Dictionary:
	if not data is Dictionary:
		return {}
	var out := {}
	for k in HUD:
		var entry = data.get(k)
		if not entry is Array or entry.size() != 4:
			return {}
		for i in 4:
			var v = entry[i]
			if not _number(v) or v < [0,0,0.5,0.1][i] or v > [1,1,2,1][i]:
				return {}
		out[k] = entry.duplicate()
	return out

func _load_bindings(data, pad: bool) -> Dictionary:
	var defaults := {}
	for a in ACTIONS:
		defaults[a] = originals[a][int(pad)]
	if not data is Dictionary:
		return defaults
	var result := {}
	for a in ACTIONS:
		var code = data.get(a)
		if not _number(code) or code != floor(code) or result.values().has(int(code)):
			return defaults
		if not valid_code(int(code),pad):
			return defaults
		result[a] = int(code)
	return result

func valid_code(code: int, pad: bool) -> bool:
	for p in PADDLES:
		if code == originals[p][int(pad)]:
			return false
	if pad:
		return (code >= 0 and code < JOY_BUTTON_MAX) or (code-TRIGGER_BASE) in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]
	return (code > 0 and code < 0x800000) or code-MOUSE_BASE in [1,2,3,8,9]

func bind_action(a: String, code: int, pad: bool) -> String:
	if not valid_code(code,pad):
		return "Недоступно или зарезервировано для Steam Deck"
	var table := buttons if pad else keys
	var other = table.find_key(code)
	if other != null and other != a:
		return "Уже назначено на «%s»" % ACTIONS[other]
	table[a] = code
	apply_bindings()
	mark()
	return ""

func reset_bindings(pad: bool) -> void:
	if pad:
		buttons = _load_bindings(null,true)
	else:
		keys = _load_bindings(null,false)
	apply_bindings()
	mark()

func event_for(code: int, pad: bool) -> InputEvent:
	var e: InputEvent
	if pad and code >= TRIGGER_BASE:
		e = InputEventJoypadMotion.new()
		e.axis = code-TRIGGER_BASE
		e.axis_value = 1.0
	elif pad:
		e = InputEventJoypadButton.new()
		e.button_index = code
	elif code > MOUSE_BASE:
		e = InputEventMouseButton.new()
		e.button_index = code-MOUSE_BASE
	else:
		e = InputEventKey.new()
		e.physical_keycode = code
	e.device = -1
	return e

func apply_bindings() -> void:
	for a in ACTIONS:
		Input.action_release(a)
		InputMap.action_erase_events(a)
		InputMap.action_add_event(a,event_for(keys[a],false))
		InputMap.action_add_event(a,event_for(buttons[a],true))
	for i in 4:
		for e in InputMap.action_get_events(PADDLES[i]):
			InputMap.action_add_event(deck[i],e)
	bindings_changed.emit()

func mark() -> void:
	dirty = true
	delay = 0.25
	changed.emit()

func _process(delta: float) -> void:
	if dirty:
		delay -= delta
		if delay <= 0.0:
			save_config()

func _notification(what: int) -> void:
	if dirty and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_EXIT_TREE]:
		save_config()

func save_config() -> void:
	var data := opts.duplicate()
	data.merge({"layout":layout,"keys":keys,"buttons":buttons,"deck_actions":deck,"version":1})
	var f := FileAccess.open(config_path+".tmp",FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data,"  "))
		f.flush()
		var ok := f.get_error() == OK
		f.close()
		if ok and DirAccess.rename_absolute(config_path+".tmp",config_path) == OK:
			dirty = false
			return
	delay = 3.0
	push_error("Не удалось сохранить "+config_path)
