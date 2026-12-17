extends Control

signal selected(action: String)
const LABELS := {"crouch":"Присед", "interact":"Взять", "drop":"Бросить", "flashlight":"Свет", "pause_game":"Ⅱ"}
var editing := false
var focus_action := "interact"
var fingers := {}
var stick_center := Vector2.ZERO
var offset := Vector2.ZERO
var safe := Rect2()
var guides := Vector2(-1,-1)
var editor_panel: Control
var C := ControlConfig
var M := InputManager

func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	process_mode = PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	resized.connect(refresh)
	C.changed.connect(refresh)
	M.device_changed.connect(func(_device): refresh())
	M.touch_cancelled.connect(cancel)
	refresh()

func refresh() -> void:
	safe = safe_rect()
	visible = editing or (M.kind == "touch" and not M.blocked)
	queue_redraw()

func safe_rect() -> Rect2:
	var canvas := Rect2(Vector2.ZERO,size)
	if not is_inside_tree():
		return canvas
	var inv := get_viewport().get_screen_transform().affine_inverse()
	if OS.has_feature("mobile"):
		var usable := DisplayServer.get_display_safe_area()
		if usable.has_area():
			var clipped := canvas.intersection(inv * Rect2(usable))
			if clipped.has_area():
				canvas = clipped
	var pad := inv.basis_xform(Vector2.ONE*float(C.opts.edge_dead_margin_px)).abs()
	pad = pad.min(canvas.size*0.2)
	return Rect2(canvas.position+pad,canvas.size-2.0*pad)

func radius(a: String) -> float:
	var r := 96.0 if a == "stick" else 52.0
	return minf(r*float(C.layout[a][2]),minf(safe.size.x,safe.size.y)*0.45)

func clamp_center(a: String, p: Vector2) -> Vector2:
	var extent := Vector2.ONE*radius(a)
	return p.clamp(safe.position+extent,safe.end-extent)

func center(a: String) -> Vector2:
	var l: Array = C.layout[a]
	return clamp_center(a,safe.position+safe.size*Vector2(l[0],l[1]))

func cancel() -> void:
	fingers.clear()
	guides = Vector2(-1,-1)
	M.reset_touch()
	queue_redraw()

func hit(p: Vector2) -> String:
	for a in LABELS:
		if p.distance_to(center(a)) <= radius(a):
			return a
	if p.distance_to(center("stick")) <= radius("stick"):
		return "stick"
	return ""

func begin(id: int, p: Vector2) -> bool:
	if not safe.has_point(p) or fingers.has(id):
		return false
	var a := hit(p)
	if editing:
		if a == "" or not fingers.is_empty() or (editor_panel and editor_panel.get_global_rect().has_point(p)):
			return false
		focus_action = a
		offset = center(a)-p
		fingers[id] = a
		selected.emit(a)
		queue_redraw()
		return true
	var mode: int = C.opts.joystick
	if a == "" and mode != 0 and p.x < safe.get_center().x:
		a = "stick"
	if a == "":
		a = "look"
	if a in fingers.values():
		return true
	fingers[id] = a
	match a:
		"stick":
			stick_center = center(a) if mode == 0 else clamp_center(a,p)
			_move_stick(p)
		"look":
			pass
		_:
			M.press(a,"touch")
	queue_redraw()
	return true

func _move_stick(p: Vector2) -> void:
	var range_px := radius("stick") * 0.73
	if C.opts.joystick == 2:
		stick_center = clamp_center("stick",p+(stick_center-p).limit_length(range_px))
	M.touch_move = ((p-stick_center)/range_px).limit_length()

func drag(id: int, p: Vector2, delta: Vector2, speed: float) -> bool:
	if not fingers.has(id):
		return false
	var a: String = fingers[id]
	if editing:
		var pos := clamp_center(a,p+offset)
		guides = Vector2(-1,-1)
		var anchors := [safe.get_center()]
		for k in C.HUD:
			if k != a:
				anchors.append(center(k))
		for target in anchors:
			for axis in 2:
				if absf(pos[axis]-target[axis]) <= 10:
					pos[axis] = target[axis]
					guides[axis] = target[axis]
		var uv := (clamp_center(a,pos)-safe.position)/safe.size
		C.layout[a][0] = uv.x
		C.layout[a][1] = uv.y
	elif a == "stick":
		_move_stick(p)
	elif a == "look":
		M.drag_look(delta,speed)
	queue_redraw()
	return true

func finish(id: int) -> bool:
	if not fingers.has(id):
		return false
	var a: String = fingers[id]
	fingers.erase(id)
	if editing:
		guides = Vector2(-1,-1)
		C.mark()
	elif a == "stick":
		M.touch_move = Vector2.ZERO
	elif a == "crouch":
		M.touch_down = false
	queue_redraw()
	return true

func _input(e: InputEvent) -> void:
	if not visible and not M.blocked and e is InputEventScreenTouch and e.pressed:
		M.set_kind("touch")
	if not visible or e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var handled := false
	if e is InputEventScreenTouch:
		handled = begin(e.index,e.position) if e.pressed and not e.canceled else finish(e.index)
	elif e is InputEventScreenDrag:
		handled = drag(e.index,e.position,e.relative,e.velocity.length())
	elif editing or "--touch" in OS.get_cmdline_user_args():
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			handled = begin(-1,e.position) if e.pressed else finish(-1)
		elif e is InputEventMouseMotion:
			handled = drag(-1,e.position,e.relative,0.0)
	if handled:
		get_viewport().set_input_as_handled()

func _draw() -> void:
	var tint := Color("e5c28a")
	if editing:
		draw_rect(safe,Color(tint,0.65),false,2)
		if guides.x >= 0:
			draw_line(Vector2(guides.x,safe.position.y),Vector2(guides.x,safe.end.y),tint,2)
		if guides.y >= 0:
			draw_line(Vector2(safe.position.x,guides.y),Vector2(safe.end.x,guides.y),tint,2)
	for a in C.HUD:
		var active: bool = a in fingers.values()
		var p := center(a)
		var r := radius(a)
		var col := Color(tint if active or (editing and focus_action==a) else Color.WHITE,float(C.layout[a][3]))
		if a == "stick" and active and not editing:
			p = stick_center
		draw_circle(p,r,Color(0.02,0.04,0.05,0.45*col.a),true,-1,true)
		draw_arc(p,r-2,0,TAU,80,col,2.5,true)
		if a == "stick":
			draw_circle(p+M.touch_move*r*0.73,r*0.26,col,true,-1,true)
		else:
			var fs := int(clampf(r*0.38,11,26))
			draw_string(ThemeDB.fallback_font,p+Vector2(-r,fs*0.34),LABELS[a],HORIZONTAL_ALIGNMENT_CENTER,r*2,fs,col)
