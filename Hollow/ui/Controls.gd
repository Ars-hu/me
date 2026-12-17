extends CanvasLayer

signal returned

const Router := preload("res://input/TouchInputRouter.gd")
const Editor := preload("res://ui/HudEditor.gd")
const GOLD := Color("e2be86")
const IVORY := Color("e8e4d8")
const MUTED := Color("99aeae")
const OPTIONS := {
	"Мышь и клавиши":[
		["mouse_sens","Чувствительность"],["mouse_invert","Инверсия Y"],
		["raw","Raw Input · смещение в пикселях экрана"],["mouse_toggle","Присед",["Удержание","Переключение"]]],
	"Геймпад":[
		["pad_x","Чувствительность X"],["pad_y","Чувствительность Y"],
		["inner","Внутренняя мёртвая зона"],["outer","Внешняя мёртвая зона"],
		["curve","Отклик стиков",["Линейный","Квадратичный"]],
		["pad_invert","Инверсия Y"],["pad_toggle","Присед",["Удержание","Переключение"]],
		["rumble","Вибрация"]],
	"Сенсор":[
		["touch_x","Чувствительность X"],["touch_y","Чувствительность Y"],
		["acceleration","Ускорение"],["smoothing","Сглаживание, с"],
		["joystick","Джойстик",["Фиксированный","Плавающий","Свободный"]],
		["touch_toggle","Присед",["Удержание","Переключение"]],
		["edge_dead_margin_px","Отступ от краёв, пикс."]],
	"Гироскоп":[
		["gyro","Гироскоп Android",["Выкл","Всегда"]],["gyro_sens","Чувствительность"],
		["gyro_dead","Мёртвая зона, рад/с"],["gyro_invert_x","Инверсия X"],["gyro_invert_y","Инверсия Y"]],
	"Steam Deck":[["deck","Принудительные подсказки Deck"],["ui_scale","Масштаб интерфейса"]]
}
var C := ControlConfig
var M := InputManager
var touch := Router.new()
var editor := Editor.new()
var overlay := ColorRect.new()
var panel := PanelContainer.new()
var body := VBoxContainer.new()
var footer: Label
var resume: Button
var capture := ""
var pad_capture := false
var rebind_buttons := {}
var tab := 0
var tabs := []
var scroll := ScrollContainer.new()
var hint := Label.new()
var cross := Label.new()
var previous_pause := false
var cancel_capture: Button

func _skin(color: Color, border := Color.TRANSPARENT, padding := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(4)
	s.content_margin_left = padding
	s.content_margin_right = padding
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 19
	t.set_color("font_color","Label",IVORY)
	for control in ["Button","OptionButton"]:
		t.set_color("font_color",control,IVORY)
		t.set_color("font_hover_color",control,GOLD)
		t.set_color("font_pressed_color",control,GOLD)
		t.set_stylebox("normal",control,_skin(Color("1d292d"),Color("364347")))
		t.set_stylebox("hover",control,_skin(Color("304042"),GOLD))
		t.set_stylebox("pressed",control,_skin(Color("352d24"),Color("a98b63")))
		t.set_stylebox("focus",control,_skin(Color.TRANSPARENT,GOLD))
	t.set_stylebox("panel","PanelContainer",_skin(Color("10191cfb"),Color("4a5351"),24))
	t.set_stylebox("slider","HSlider",_skin(Color("405052"),Color.TRANSPARENT,0))
	t.set_stylebox("grabber_area","HSlider",_skin(GOLD,Color.TRANSPARENT,0))
	return t

func _ready() -> void:
	layer = 20
	process_mode = PROCESS_MODE_ALWAYS
	var skin := _theme()
	add_child(hint)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color",IVORY)
	hint.add_theme_color_override("font_outline_color",Color.BLACK)
	hint.add_theme_constant_override("outline_size",6)
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cross)
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.text = "•"
	cross.modulate = Color(1,0.93,0.78,0.75)
	cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	add_child(overlay)
	overlay.theme = skin
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.01,0.02,0.03,0.73)
	overlay.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	panel.add_child(col)
	var title := HBoxContainer.new()
	col.add_child(title)
	var head := _label(title,"УПРАВЛЕНИЕ",GOLD)
	head.add_theme_font_size_override("font_size",27)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resume = _button(title,"Вернуться",close_menu)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation",8)
	col.add_child(nav)
	for i in OPTIONS.size():
		var b := _button(nav,OPTIONS.keys()[i],switch.bind(i))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.append(b)
	col.add_child(scroll)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",5)
	scroll.add_child(body)
	var bottom := HBoxContainer.new()
	col.add_child(bottom)
	footer = _label(bottom,"",MUTED)
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.custom_minimum_size.x = 560
	footer.clip_text = true
	cancel_capture = _button(bottom,"Отмена",_abort)
	cancel_capture.hide()
	overlay.hide()
	add_child(editor)
	editor.theme = skin
	add_child(touch)
	editor.setup(touch)
	editor.closed.connect(_back_from_editor)
	M.pause_requested.connect(open_menu)
	M.device_changed.connect(_hints)
	C.bindings_changed.connect(_hints)
	C.changed.connect(_resize)
	get_viewport().size_changed.connect(_resize)
	_resize()
	_hints()

func _resize() -> void:
	var safe := touch.safe_rect()
	var factor := minf(float(C.opts.ui_scale),minf(safe.size.x/1070.0,safe.size.y/640.0))
	factor = maxf(0.55,factor)
	panel.scale = Vector2.ONE*factor
	panel.size = Vector2(1020,minf(710,safe.size.y/factor-32))
	panel.position = (safe.get_center()-panel.size*factor/2).round()
	var font := hint.get_theme_font("font")
	var width := font.get_string_size(hint.text,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	hint.add_theme_font_size_override("font_size",floori(17*minf(C.opts.ui_scale,safe.size.x/maxf(1,width+30))))
	hint.position = Vector2(safe.position.x,safe.end.y-54)
	hint.size = Vector2(safe.size.x,40)
	editor.place.call_deferred()

func _hints(_kind := "") -> void:
	if overlay.visible and capture.is_empty():
		for a in rebind_buttons:
			rebind_buttons[a].text = _binding(a)
	hint.visible = not M.blocked and M.kind != "touch"
	var parts := PackedStringArray()
	for a in ["crouch","flashlight","turn_around","pause_game"]:
		parts.append("[%s]  %s" % [M.glyph(a),C.ACTIONS[a]])
	hint.text = "    ·    ".join(parts)
	hint.clip_text = true
	_resize()

func _label(parent: Control, text: String, color := IVORY) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color",color)
	parent.add_child(l)
	return l

func _button(parent: Control, text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size.y = 46
	parent.add_child(b)
	b.pressed.connect(f)
	return b

func _row(label: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 48
	body.add_child(row)
	var title := _label(row,label)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row

func _choices(row: Control, names: Array, current: int, f: Callable) -> void:
	var opt := OptionButton.new()
	for n in names:
		opt.add_item(n)
	opt.select(current)
	opt.custom_minimum_size.x = 344
	opt.item_selected.connect(f)
	row.add_child(opt)

func _option(entry: Array) -> void:
	var k: String = entry[0]
	var spec = C.OPTIONS[k]
	var row := _row(entry[1])
	if entry.size() == 3 or spec is bool:
		_choices(row,entry[2] if entry.size() == 3 else ["Выкл","Вкл"],int(C.opts[k]),func(i):
			C.opts[k] = bool(i) if spec is bool else i
			C.mark())
	else:
		var s := HSlider.new()
		s.min_value = spec[1]
		s.max_value = spec[2]
		s.step = spec[3]
		s.value = C.opts[k]
		s.custom_minimum_size.x = 270
		row.add_child(s)
		var readout := _label(row,"%.2f" % s.value,GOLD)
		readout.custom_minimum_size.x = 70
		readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		s.value_changed.connect(func(v):
			readout.text = "%.2f" % v
			C.opts[k] = v
			C.mark())

func _binding(a: String) -> String:
	return M.glyph(a,(M.kind if M.is_pad() else "xbox") if pad_capture else "keyboard")

func switch(index: int) -> void:
	_abort()
	tab = index
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i == index)
	for child in body.get_children():
		body.remove_child(child)
		child.queue_free()
	rebind_buttons.clear()
	pad_capture = tab == 1
	if tab == 2:
		_button(body,"Кастомизация HUD",_edit)
	for entry in OPTIONS.values()[tab]:
		_option(entry)
	match tab:
		0,1:
			if tab == 1:
				_button(body,"Проверить вибрацию",M.vibrate.bind(0.5,0.85,0.25))
			_label(body,"НАЗНАЧЕНИЯ",GOLD)
			for a in C.ACTIONS:
				var row := _row(C.ACTIONS[a])
				var b := _button(row,_binding(a),listen.bind(a))
				b.custom_minimum_size.x = 344
				rebind_buttons[a] = b
			_button(body,"Сбросить назначения",reset_bindings)
		2:
			_label(body,"Плавающий стик возникает под пальцем. Свободный следует за ним.",MUTED)
		3:
			_label(body,"Для гироскопа Deck выберите «Как мышь» в Steam Input.",MUTED)
		4:
			_label(body,"Правый трекпад и гироскоп → мышь в Steam Input. Лепестки → F13–F16.",MUTED)
			for i in 4:
				var row := _row(["L4","R4","L5","R5"][i]+"   ·   F"+str(13+i))
				_choices(row,C.ACTIONS.values(),C.ACTIONS.keys().find(C.deck[i]),_paddle.bind(i))
	scroll.scroll_vertical = 0
	tabs[tab].grab_focus()
	_resize()
	_resize.call_deferred()

func _paddle(index: int, slot: int) -> void:
	C.deck[slot] = C.ACTIONS.keys()[index]
	C.apply_bindings()
	C.mark()

func reset_bindings() -> void:
	C.reset_bindings(pad_capture)
	switch(tab)

func _edit() -> void:
	overlay.hide()
	editor.open()

func _back_from_editor() -> void:
	overlay.show()
	switch(2)

func open_menu() -> void:
	if M.blocked:
		return
	previous_pause = get_tree().paused
	M.set_blocked(true)
	touch.refresh()
	get_tree().paused = true
	overlay.show()
	cross.hide()
	_hints()
	switch(2 if M.kind == "touch" else (1 if M.is_pad() else tab))

func close_menu() -> void:
	if not capture.is_empty():
		_abort()
		return
	overlay.hide()
	get_tree().paused = previous_pause
	M.set_blocked(false)
	touch.refresh()
	cross.show()
	_hints()
	if C.dirty:
		C.save_config()
	returned.emit()

func listen(a: String) -> void:
	_abort()
	capture = a
	footer.text = "Нажмите кнопку. Для отмены используйте «Отмена»."
	cancel_capture.show()
	rebind_buttons[a].text = "…"

func _abort() -> void:
	if rebind_buttons.has(capture):
		rebind_buttons[capture].text = _binding(capture)
	capture = ""
	footer.text = "Изменения сохраняются автоматически"
	cancel_capture.hide()

func _input(e: InputEvent) -> void:
	if not M.blocked or e.is_echo() or not (overlay.visible or editor.visible):
		return
	if capture.is_empty():
		var pause_shortcut := e.is_action_pressed("pause_game") and not (
			e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_left") or
			e.is_action_pressed("ui_right") or e.is_action_pressed("ui_up") or
			e.is_action_pressed("ui_down") or e is InputEventMouseButton)
		if pause_shortcut or e.is_action_pressed("ui_cancel"):
			if get_viewport().gui_get_focus_owner() is OptionButton and get_viewport().gui_get_focus_owner().get_popup().visible:
				return
			get_viewport().set_input_as_handled()
			if editor.visible:
				editor.close()
			else:
				close_menu()
		return
	if e is InputEventMouseButton and cancel_capture.get_global_rect().has_point(e.position):
		return
	if e is InputEventScreenTouch or e is InputEventScreenDrag or e.device == InputEvent.DEVICE_ID_EMULATION:
		return
	get_viewport().set_input_as_handled()
	var code := -1
	if pad_capture:
		if e is InputEventJoypadButton and e.pressed:
			code = e.button_index
		elif e is InputEventJoypadMotion and e.axis >= JOY_AXIS_TRIGGER_LEFT and e.axis_value > 0.7:
			code = C.TRIGGER_BASE+e.axis
		elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			_abort()
	elif e is InputEventKey and e.pressed:
		code = e.physical_keycode
	elif e is InputEventMouseButton and e.pressed:
		code = C.MOUSE_BASE + e.button_index
	if code >= 0:
		var error := C.bind_action(capture,code,pad_capture)
		_abort()
		if error != "":
			footer.text = error

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if editor.visible:
			editor.close()
		elif overlay.visible:
			close_menu()
		elif not M.blocked:
			M.pause_requested.emit()
