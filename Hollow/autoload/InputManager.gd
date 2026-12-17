extends Node

signal device_changed(kind: String)
signal action_requested(action: String)
signal pause_requested
signal touch_cancelled

var C := ControlConfig
const PAD_NAMES := ["A","B","X","Y","View","Guide","Menu","LS","RS","LB","RB","↑","↓","←","→","Share","R4","L4","R5","L5","Pad"]
const PS_NAMES := ["×","○","□","△","Create","PS","Options","L3","R3","L1","R1","↑","↓","←","→","Mic","R4","L4","R5","L5","Touch"]
var kind := "keyboard"
var joy := -1
var blocked := false
var touch_move := Vector2.ZERO
var touch_down := false
var crouch_latched := false
var hold_crouch := false
var mouse_delta := Vector2.ZERO
var touch_pending := Vector2.ZERO
var deck_host := false
var last_axis := {}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Input.use_accumulated_input = false
	deck_host = OS.get_environment("SteamDeck") == "1"
	if OS.has_feature("linux") and FileAccess.file_exists("/sys/class/dmi/id/product_name"):
		var product := FileAccess.get_file_as_string("/sys/class/dmi/id/product_name").strip_edges()
		deck_host = deck_host or product in ["Jupiter","Galileo"]
	Input.joy_connection_changed.connect(_connection)
	C.bindings_changed.connect(clear_input)
	C.changed.connect(_refresh_pad)
	if OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args():
		set_kind("touch")
	elif not Input.get_connected_joypads().is_empty():
		_activate(Input.get_connected_joypads()[0])

func _connection(id: int, connected: bool) -> void:
	if connected:
		_activate(id)
	elif id == joy:
		joy = -1
		clear_input()
		set_kind("touch" if OS.has_feature("mobile") else "keyboard")
		for other in Input.get_connected_joypads():
			if other != id:
				_activate(other)
				break

func pad_family(label: String) -> String:
	var name_lower := label.to_lower()
	if deck_host or C.opts.deck or name_lower.contains("steam deck") or name_lower.contains("steam virtual"):
		return "deck"
	for hint in ["dualsense","dualshock","playstation","ps4","ps5","sony","wireless controller (ps"]:
		if name_lower.contains(hint):
			return "ps"
	return "xbox"

func _refresh_pad() -> void:
	if is_pad():
		_activate(joy)

func _activate(id: int) -> void:
	joy = id
	var family := pad_family(Input.get_joy_name(id))
	# SDL encodes Sony vendor 0x054c little endian in the GUID.
	if family == "xbox" and Input.get_joy_guid(id).to_lower().substr(8,4) == "4c05":
		family = "ps"
	set_kind(family)

func is_pad() -> bool:
	return kind in ["deck","ps","xbox"]

func set_kind(next: String) -> void:
	if next == kind:
		return
	kind = next
	if next != "touch":
		reset_touch()
		touch_cancelled.emit()
	device_changed.emit(next)
	_capture()

func _capture() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if blocked or kind == "touch" else Input.MOUSE_MODE_CAPTURED

func set_blocked(value: bool) -> void:
	blocked = value
	clear_input()
	_capture()

func reset_touch() -> void:
	touch_down = false
	touch_move = Vector2.ZERO
	touch_pending = Vector2.ZERO

func clear_input() -> void:
	reset_touch()
	touch_cancelled.emit()
	mouse_delta = Vector2.ZERO
	hold_crouch = false
	last_axis.clear()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED:
		clear_input()
		if is_node_ready() and not blocked:
			pause_requested.emit()

func _input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var pad := e is InputEventJoypadButton or e is InputEventJoypadMotion
	if e is InputEventScreenTouch:
		if e.pressed and not blocked:
			set_kind("touch")
		return
	if pad:
		if e is InputEventJoypadMotion and absf(e.axis_value) < maxf(C.opts.inner,0.22):
			last_axis[e.axis] = false
			return
		_activate(e.device)
	elif e is InputEventMouseMotion:
		if blocked or kind == "touch" and OS.has_feature("mobile"):
			return
		# Steam Input emits ordinary relative mouse events for trackpad/gyro.
		if kind != "deck" and "--touch" not in OS.get_cmdline_user_args() and e.screen_relative.length_squared() > 0.0:
			set_kind("keyboard")
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			mouse_delta += e.screen_relative if C.opts.raw else e.relative
		return
	elif e is InputEventKey or e is InputEventMouseButton:
		if e is InputEventKey and e.echo:
			return
		if e is InputEventKey and e.physical_keycode in [KEY_F13,KEY_F14,KEY_F15,KEY_F16]:
			pad = true
			set_kind("deck")
		elif e.is_pressed():
			set_kind("keyboard")
	else:
		return
	if blocked:
		return
	if e is InputEventJoypadMotion:
		if e.axis < JOY_AXIS_TRIGGER_LEFT or e.axis_value < 0.5 or last_axis.get(e.axis,false):
			return
		last_axis[e.axis] = true
	for a in C.ACTIONS:
		if e.is_action_pressed(a):
			press(a, "pad" if pad else "mouse")
			get_viewport().set_input_as_handled()
			return

func press(a: String, source: String) -> void:
	if blocked:
		return
	match a:
		"pause_game":
			pause_requested.emit()
		"crouch":
			if C.opts[source+"_toggle"]:
				crouch_latched = not crouch_latched
				hold_crouch = false
			else:
				crouch_latched = false
				hold_crouch = true
				touch_down = source == "touch"
		"interact","drop","flashlight","turn_around":
			action_requested.emit(a)

func wants_crouch() -> bool:
	return crouch_latched or (hold_crouch and (touch_down or Input.is_action_pressed("crouch")))

func shape_stick(v: Vector2) -> Vector2:
	var n := clampf((v.length()-C.opts.inner)/(1.0-C.opts.inner-C.opts.outer),0.0,1.0)
	return v.normalized() * (n*n if C.opts.curve == 1 else n)

func _stick(axis_x: int, axis_y: int) -> Vector2:
	if joy < 0:
		return Vector2.ZERO
	return shape_stick(Vector2(Input.get_joy_axis(joy,axis_x),Input.get_joy_axis(joy,axis_y)))

func movement() -> Vector2:
	if blocked:
		return Vector2.ZERO
	var digital := Input.get_vector("walk_left","walk_right","walk_forward","walk_back",0.0)
	return (digital+touch_move+_stick(JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y)).limit_length()

func drag_look(pixels: Vector2, speed: float) -> void:
	# Units are canvas pixels per event and per second. No per-frame multiplier.
	var gain: float = 1.0 + C.opts.acceleration * clampf(speed/1800.0,0.0,2.0)
	touch_pending += pixels * Vector2(C.opts.touch_x,C.opts.touch_y) * 0.003 * gain

func consume_look(dt: float) -> Vector2:
	if blocked:
		return Vector2.ZERO
	var o := C.opts
	var result := mouse_delta * Vector2(1,-1 if o.mouse_invert else 1) * float(o.mouse_sens) * 0.002
	mouse_delta = Vector2.ZERO
	var blend := 1.0 if o.smoothing <= 0.0 else 1.0-exp(-dt/float(o.smoothing))
	var step := touch_pending * blend
	touch_pending -= step
	result += step
	var stick := _stick(JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y)
	result += stick * Vector2(o.pad_x,-o.pad_y if o.pad_invert else o.pad_y) * dt
	if o.gyro and OS.has_feature("mobile"):
		var g := Input.get_gyroscope()
		var rate := Vector2(-g.y,-g.x)
		if rate.length() > o.gyro_dead:
			rate *= Vector2(-1 if o.gyro_invert_x else 1,-1 if o.gyro_invert_y else 1)
			result += rate * dt * float(o.gyro_sens)
	return result

func glyph(a: String, family := "") -> String:
	if family.is_empty():
		family = kind
	if family == "touch":
		return C.ACTIONS[a]
	if family == "keyboard":
		var k: int = C.keys[a]
		if k > C.MOUSE_BASE:
			return "M%d" % (k-C.MOUSE_BASE)
		return OS.get_keycode_string(k)
	var index: int = C.buttons[a]
	var labels := PS_NAMES if family == "ps" else PAD_NAMES
	if index >= C.TRIGGER_BASE:
		return (["L2","R2"] if family == "ps" else ["LT","RT"])[index-C.TRIGGER_BASE-JOY_AXIS_TRIGGER_LEFT]
	if family == "deck" and index == 6:
		return "☰"
	return labels[index] if index < labels.size() else "B%d" % index

func vibrate(weak: float, strong: float, seconds: float) -> void:
	var scale: float = C.opts.rumble
	if scale <= 0.0:
		return
	if joy >= 0:
		Input.start_joy_vibration(joy,weak*scale,strong*scale,seconds)
	if OS.has_feature("android"):
		Input.vibrate_handheld(int(seconds*1000),scale)
