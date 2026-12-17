extends Node
var C := ControlConfig
var M := InputManager
var failed := 0
var count := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failed += 1
		push_error(label)

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func finger(id: int, p: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = p
	event.index = id
	event.pressed = down
	get_viewport().push_input(event,true)

func pad_button(code: JoyButton, down: bool) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = code
	event.device = 0
	event.pressed = down
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func tick(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func _ready() -> void:
	C.config_path = "user://control-test-%d.json" % OS.get_process_id()
	C.load_config()
	var room := preload("res://stage1/Calibration.tscn").instantiate()
	room.process_mode = PROCESS_MODE_PAUSABLE
	add_child(room)
	var ui = room.get_node("Controls")
	var touch = ui.touch
	var player = room.get_node("Player")
	await tick(4)
	check(not InputMap.has_action("jump"),"jump")
	check(player.beam.light_projector != null and player.beam.shadow_enabled,"projector")
	check(M.pad_family("DualSense Wireless Controller")=="ps","PS")
	check(M.pad_family("Steam Deck")=="deck","Deck")
	check(M.shape_stick(Vector2(0.1,0)) == Vector2.ZERO,"inner deadzone")
	check(M.shape_stick(Vector2(0.99,0)).is_equal_approx(Vector2.RIGHT),"outer deadzone")
	check(C.bind_action("drop",KEY_E,false) != "","key conflict")
	check(C.bind_action("interact",JOY_BUTTON_X,true) != "","gamepad conflict")
	check(C.bind_action("drop",KEY_R,false) == "","remap")
	check(C.bind_action("interact",205,true) == "","trigger")
	C.opts.pad_y = 3.2
	C.layout.stick[0] = 0.22
	C.save_config()
	C.reset_bindings(false)
	C.reset_bindings(true)
	C.load_config()
	check(C.keys.drop == KEY_R and C.buttons.interact == 205,"saved bindings")
	check(is_equal_approx(C.opts.pad_y,3.2) and is_equal_approx(C.layout.stick[0],0.22),"saved settings")
	check(C.read_layout({"stick":[]}).is_empty(),"malformed layout")
	var bad := C.HUD.duplicate(true)
	bad.stick[2] = 10
	check(C.read_layout(bad).is_empty(),"oversized HUD")
	key(KEY_F,true)
	key(KEY_F,false)
	check(not player.beam.visible,"flashlight off")
	key(KEY_F16,true)
	key(KEY_F16,false)
	check(player.beam.visible,"Steam Input F16")
	pad_button(JOY_BUTTON_Y,true)
	pad_button(JOY_BUTTON_Y,false)
	check(not player.beam.visible and M.is_pad(),"gamepad switch and torch")
	pad_button(JOY_BUTTON_Y,true)
	pad_button(JOY_BUTTON_Y,false)
	check(player.beam.visible,"gamepad release")
	var before: Vector3 = player.basis.z
	key(KEY_Q,true)
	key(KEY_Q,false)
	check(player.basis.z.is_equal_approx(-before),"turn around")
	key(KEY_Q,true)
	key(KEY_Q,false)
	key(KEY_W,true)
	await tick(82)
	check(player.position.z > 1.0 and player.position.z < 1.2,"standing collision")
	key(KEY_CTRL,true)
	await tick(7)
	check(player.shape.height < 1.84 and player.shape.height > 0.87,"smooth crouch")
	await tick(51)
	check(player.crouched and absf(player.position.z) < 0.65,"entered crawl")
	key(KEY_CTRL,false)
	await tick(8)
	check(player.stand_blocked and player.shape.height < 1.0,"head clearance")
	await tick(80)
	key(KEY_W,false)
	check(not player.crouched and player.position.z < -1.5 and is_equal_approx(player.shape.height,1.84),"stood up after crawl")
	key(KEY_ESCAPE,true)
	key(KEY_ESCAPE,false)
	await tick(3)
	check(ui.overlay.visible and M.blocked and get_tree().paused,"menu pause")
	for i in 5:
		ui.switch(i)
		await tick(3)
		check(ui.panel.position.y >= 0 and ui.panel.get_global_rect().end.y <= ui.overlay.size.y,"menu tab %d" % i)
	ui.switch(0)
	ui.listen("flashlight")
	key(KEY_T,true)
	key(KEY_T,false)
	check(C.keys.flashlight == KEY_T and ui.capture == "","keyboard capture")
	ui.switch(1)
	ui.listen("flashlight")
	pad_button(JOY_BUTTON_LEFT_SHOULDER,true)
	pad_button(JOY_BUTTON_LEFT_SHOULDER,false)
	check(C.buttons.flashlight == JOY_BUTTON_LEFT_SHOULDER and ui.capture == "","gamepad capture")
	ui._edit()
	await tick(2)
	finger(4,touch.center("stick"),true)
	touch.drag(4,Vector2(-20,-20),Vector2.ZERO,0)
	finger(4,Vector2.ZERO,false)
	check(touch.center("stick").x >= touch.safe.position.x+touch.radius("stick")-0.1,"safe clamp")
	ui.editor.reset()
	ui.editor.close()
	ui.close_menu()
	await tick(2)
	var left: Vector2 = touch.center("stick")
	var right: Vector2 = touch.safe.get_center()+Vector2(70,0)
	finger(0,left,true)
	finger(1,right,true)
	finger(2,touch.center("crouch"),true)
	finger(3,touch.center("flashlight"),true)
	finger(4,touch.center("drop"),true)
	finger(5,touch.center("interact"),true)
	check(touch.fingers.size()==6 and M.wants_crouch() and not player.beam.visible,"six simultaneous touches")
	touch.drag(0,left-Vector2(0,100),Vector2.ZERO,0)
	touch.drag(1,right+Vector2(50,0),Vector2(50,0),1300)
	check(M.movement().y < -0.95 and M.consume_look(0.02).x > 0,"touch move and aim")
	for id in 6:
		finger(id,right,false)
	check(touch.fingers.is_empty() and M.movement() == Vector2.ZERO,"touch release")
	M.clear_input()
	M.drag_look(Vector2(100,0),300)
	var slow := M.consume_look(0.04)
	M.clear_input()
	M.drag_look(Vector2(100,0),900)
	var fast := M.consume_look(0.02)+M.consume_look(0.02)
	check(slow.is_equal_approx(fast),"linear touch and exponential smoothing")
	finger(9,touch.center("pause_game"),true)
	check(M.blocked and touch.fingers.is_empty(),"touch pause cleanup")
	ui.close_menu()
	C.save_config()
	check(not C.dirty,"save existing")
	DirAccess.remove_absolute(C.config_path)
	print("Stage 1: %d checks, %d failures" % [count,failed])
	get_tree().quit(1 if failed else 0)
