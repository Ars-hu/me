extends CanvasLayer
## Persistent settings, shared by the entry screen and pause.
const GOLD := Color("e4bf87")
const WHITE := Color("e8e7df")
const DIM := Color("a6b1b1")
const LEVELS := ["Выкл","Низкое","Среднее","Высокое","Ультра"]
const AO := ["Выкл","Низкое","Высокое"]
const FLOORS := [4,3,2,1,-1,-2]
const PALETTES := ["+4   Чердак","+3   Спальни","+2   Библиотека","+1   Холл","−1   Гараж","−2   Лабиринт"]
const NOTES := [
	"Холодные тени, густой туман и узкий луч фонаря.",
	"Мягкое освещение и холодная цветокоррекция.",
	"Тёплый рассеянный свет и лёгкая дымка.",
	"Ступенчатый свет и чернильные контуры.",
	"Малиновый и бирюзовый неон, блики на мокром камне."
]
var G := GraphicsConfig
var ui
var stage
var backdrop := TextureRect.new()
var panel := PanelContainer.new()
var entry := VBoxContainer.new()
var tabs := []
var boxes := {}
var readings := {}
var description: Label
var nameplate: Label
var start: Button
var section := 0
var boot := true
var settings_open := false
var scroll := ScrollContainer.new()
var body := VBoxContainer.new()
var shader_note: Label
var view := Control.new()
var saved_rotation := 0.0
var selection: OptionButton
var badge: Label
var updating := false
var journal
var difficulty: OptionButton
var level_note: Label
var home_button: Button
var confirm_home := false

func setup(controls, world) -> void:
	layer = 32
	process_mode = PROCESS_MODE_ALWAYS
	ui = controls
	stage = world
	InputManager.pause_requested.disconnect(ui.open_menu)
	InputManager.pause_requested.connect(pause)
	ui.returned.connect(_from_controls)
	add_child(view)
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.theme = ui.overlay.theme.duplicate()
	view.theme.default_font_size = 18
	view.add_child(backdrop)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var gradient := GradientTexture2D.new()
	gradient.gradient = Gradient.new()
	gradient.gradient.offsets = PackedFloat32Array([0.0,.22,.59,1.0])
	gradient.gradient.colors = PackedColorArray([Color("040608f7"),Color("050709da"),Color("05070822"),Color("05070800")])
	backdrop.texture = gradient
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.add_child(entry)
	entry.add_theme_constant_override("separation",10)
	badge = _text(entry,"И С П Ы Т А Н И Е     /     0 4",GOLD,16)
	nameplate = _text(entry,"ГЛУХОЙ\nДОМ",WHITE,78)
	var serif := SystemFont.new()
	serif.font_names = PackedStringArray(["Georgia","Noto Serif","DejaVu Serif","Times New Roman"])
	nameplate.add_theme_font_override("font",serif)
	nameplate.add_theme_constant_override("line_spacing",-12)
	var gap := Control.new()
	gap.custom_minimum_size.y = 34
	entry.add_child(gap)
	start = _action(entry,("Войти в дом" if stage.has_node("Floors") else "Войти в проход"),resume)
	_action(entry,"Графика и шейдеры",show_graphics)
	_action(entry,"Управление",control_menu)
	_text(entry,"",DIM,14)
	_text(entry,"ВЕРСИЯ   1.0    /    "+("FORWARD+" if G.forward else "MOBILE"),DIM,14)
	_build()
	get_viewport().size_changed.connect(_layout)
	ControlConfig.changed.connect(_layout)
	G.changed.connect(_sync)
	pause()
	_layout.call_deferred()

func _action(parent: Control, label: String, fn: Callable) -> Button:
	var b: Button = ui._button(parent,label,fn)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(335,54)
	b.add_theme_stylebox_override("normal",ui._skin(Color("172024bc"),Color("57636080"),19))
	b.add_theme_font_size_override("font_size",21)
	return b

func _text(parent: Control, msg: String, tint: Color, fs := 18) -> Label:
	var label: Label = ui._label(parent,msg,tint)
	label.add_theme_font_size_override("font_size",fs)
	return label

func _build() -> void:
	view.add_child(panel)
	panel.add_theme_stylebox_override("panel",ui._skin(Color("0b1216f4"),Color("4a5656"),22))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",12)
	panel.add_child(col)
	var title := HBoxContainer.new()
	col.add_child(title)
	var head := _text(title,"Графика и шейдеры",WHITE,26)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui._button(title,"Назад",back)
	var bar := HBoxContainer.new()
	col.add_child(bar)
	for i in 3:
		var b: Button = ui._button(bar,["Облик","Эффекты","Рендер"][i],_tab.bind(i))
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tabs.append(b)
	col.add_child(scroll)
	scroll.follow_focus = true
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation",7)
	col.add_child(HSeparator.new())
	var footer := HBoxContainer.new()
	col.add_child(footer)
	var api := _text(footer,"VULKAN   /   "+("FORWARD+" if G.forward else "MOBILE"),GOLD,15)
	api.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui._button(footer,"Автонастройка",_auto)
	ui._button(footer,"Сброс",_defaults)
	panel.hide()

func _layout() -> void:
	if not is_inside_tree() or not ui:
		return
	var safe: Rect2 = ui.touch.safe_rect()
	var factor := minf(float(ControlConfig.opts.ui_scale),minf(safe.size.y/670.,safe.size.x/980.))
	entry.reset_size()
	var fit := minf(factor,safe.size.y*.91/maxf(entry.size.y,1.))
	entry.scale = Vector2.ONE*fit
	entry.position = Vector2(safe.position.x+safe.size.x*.065,safe.get_center().y-entry.size.y*fit*.5)
	panel.scale = Vector2.ONE*factor
	panel.size = Vector2(576,minf(760,safe.size.y/factor-16))
	panel.position = Vector2(safe.position.x+12,safe.get_center().y-panel.size.y*factor*.5)

func _row(title: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.custom_minimum_size.y = 45
	body.add_child(row)
	var label := _text(row,title,WHITE)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row

func _choice(title: String, items: Array, selected: int, fn: Callable, width := 207) -> OptionButton:
	var row := _row(title)
	var opt := OptionButton.new()
	for item in items:
		opt.add_item(item)
	opt.select(selected)
	opt.custom_minimum_size.x = width
	opt.fit_to_longest_item = false
	opt.item_selected.connect(fn)
	row.add_child(opt)
	return opt

func _enum(k: String, title: String, items := ["Выкл","Вкл"], width := 207) -> void:
	var opt := _choice(title,items,int(G.settings[k]),func(i):
		if not updating:
			G.edit(k,bool(i) if G.DEFAULT[k] is bool else i),width)
	boxes[k] = opt
	if not G.forward:
		if k in ["ssao","ssil","ssr","gi","upscale"]:
			opt.disabled = true
		if k=="aa":
			opt.set_item_disabled(4,true)

func _slider(k: String, title: String, step := 1.0) -> void:
	var row := _row(title)
	var bar := HSlider.new()
	bar.min_value = G.LIMIT[k][0]
	bar.max_value = G.LIMIT[k][1]
	bar.step = step
	bar.value = G.settings[k]
	bar.custom_minimum_size.x = 150
	row.add_child(bar)
	var val := _text(row,"",GOLD,16)
	val.custom_minimum_size.x = 60
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boxes[k] = bar
	readings[k] = val
	bar.value_changed.connect(func(v): G.edit(k,v))

func _tab(index: int) -> void:
	section = index
	for i in tabs.size():
		tabs[i].set_pressed_no_signal(i==index)
	for node in body.get_children():
		body.remove_child(node)
		node.queue_free()
	boxes.clear()
	readings.clear()
	selection = null
	description = null
	shader_note = null
	match section:
		0:
			_text(body,"ЦВЕТ  И  ОСВЕЩЕНИЕ",GOLD,15)
			_enum("style","Визуальный стиль",G.STYLES,242)
			description = _text(body,"",DIM,16)
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_slider("brightness","Яркость / гамма")
			_slider("neon","Интенсивность неона")
			_enum("lighting","Качество освещения",LEVELS)
			_enum("shadows","Мягкие тени",LEVELS)
			_enum("fog","Объёмный туман" if G.forward else "Дистанционный туман")
			_slider("density","Плотность тумана")
			if stage.has_method("preview_floor"):
				body.add_child(HSeparator.new())
				_text(body,"ПРОСМОТР МАТЕРИАЛОВ",GOLD,15)
				_choice("Стены и пол",PALETTES,FLOORS.find(stage.floor_id),func(i):stage.preview_floor(FLOORS[i]),242)
		1:
			_text(body,"НАСТРОЙКА ШЕЙДЕРОВ И ЭФФЕКТОВ",GOLD,15)
			_enum("glow","Свечение")
			_slider("bloom","Интенсивность свечения")
			_slider("grain","Зерно плёнки")
			_enum("vhs","VHS / CRT и аберрация")
			_slider("distortion","Сила помех")
			_slider("vignette","Виньетка")
			_slider("outline","Толщина контура",.1)
			_slider("sharp","Резкость")
			_enum("ssao","Затенение SSAO",AO)
			_enum("ssil","Отражённый свет SSIL",AO)
			_enum("gi","Рассеянный свет SDFGI")
			_enum("ssr","Отражения SSR")
			_enum("probes","Локальные отражения")
			if not G.forward:
				_text(body,"На Mobile используются карты AO и локальные отражения.",DIM,15)
		2:
			_text(body,"БЫСТРЫЕ ПРОФИЛИ",GOLD,15)
			selection = _choice("Устройство",G.HARDWARE,G.hardware,func(i):G.preset(i),288)
			_slider("scale","Масштаб рендера")
			_enum("upscale","Апскейлер",["Билинейный","AMD FSR 1.0","AMD FSR 2.2"])
			_enum("aa","Сглаживание",["Выкл","FXAA","MSAA 2×","MSAA 4×","TAA"])
			_enum("fps","Ограничение FPS",["30","40","45","60","90","120","Без лимита"])
			_enum("vsync","V-Sync")
			shader_note = _text(body,"",DIM,16)
			shader_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scroll.scroll_vertical = 0
	_sync("all")
	tabs[index].grab_focus()
	_layout.call_deferred()

func _sync(_key: String) -> void:
	updating = true
	var s := G.settings
	for k in boxes:
		var control = boxes[k]
		if control is OptionButton:
			control.select(int(s[k]))
		else:
			control.set_value_no_signal(s[k])
			readings[k].text = ("%.1f px" % s[k]) if k=="outline" else ("%d%%" % s[k])
	if description:
		description.text = NOTES[s.style]
		boxes.neon.get_parent().visible = s.style==4
	if selection:
		selection.select(G.hardware)
		shader_note.text = "FSR 2.2 включает временное сглаживание. Другой режим сглаживания отключает FSR 2.2." if G.forward else "На Mobile доступны билинейное масштабирование, FXAA и MSAA."
	if boxes.has("outline") and s.style==3 and s.outline==0:
		readings.outline.text = "Авто"
	updating = false

func _auto() -> void:
	G.preset(G.detect())

func _defaults() -> void:
	G.preset(G.detect(),true)

func pause() -> void:
	if InputManager.blocked:
		return
	if difficulty:
		_hud(false)
		difficulty.visible = boot
		level_note.visible = boot
		home_button.visible = not boot
		confirm_home = false
		home_button.text = "В главное меню"
		if not boot:
			badge.text = "П А У З А    /    "+difficulty.get_item_text(difficulty.selected).to_upper()
	saved_rotation = stage.get_node("Player").rotation.y
	InputManager.set_blocked(true)
	ui.touch.refresh()
	ui.hint.hide()
	ui.cross.hide()
	get_tree().paused = true
	view.show()
	entry.show()
	panel.hide()
	backdrop.show()
	nameplate.text = "ГЛУХОЙ\nДОМ" if boot else "ПАУЗА"
	start.text = ("Войти в дом" if stage.has_node("Floors") else "Войти в проход") if boot else "Продолжить"
	start.grab_focus()
	_layout.call_deferred()

func show_graphics() -> void:
	settings_open = true
	entry.hide()
	backdrop.hide()
	panel.show()
	if boot:
		stage.get_node("Player").rotation.y = saved_rotation+.32
	_tab(section)

func control_menu() -> void:
	view.hide()
	InputManager.set_blocked(false)
	ui.open_menu()

func _from_controls() -> void:
	get_tree().paused = false
	pause()

func back() -> void:
	if journal and journal.sheet.visible:
		journal.back()
		return
	if settings_open:
		settings_open = false
		stage.get_node("Player").rotation.y = saved_rotation
		panel.hide()
		entry.show()
		backdrop.show()
		if G.dirty:
			G.save_config()
		start.grab_focus()
	elif not boot:
		resume()

func resume() -> void:
	if difficulty:
		_hud(true)
		if boot:
			stage.hunt.start(difficulty.selected)
			SoundBus.mode = difficulty.selected
		if stage==get_tree().current_scene:
			SoundBus.save()
	boot = false
	view.hide()
	get_tree().paused = false
	InputManager.set_blocked(false)
	ui.cross.show()
	ui.touch.refresh()
	ui._hints()

func _input(e: InputEvent) -> void:
	if not view.visible or e.is_echo():
		return
	var pause_key := e.is_action_pressed("pause_game") and not (
		e is InputEventMouseButton or e.is_action_pressed("ui_accept") or
		e.is_action_pressed("ui_left") or e.is_action_pressed("ui_right") or
		e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up"))
	if e.is_action_pressed("ui_cancel") or pause_key:
		get_viewport().set_input_as_handled()
		back()

func _notification(what: int) -> void:
	if what==NOTIFICATION_WM_GO_BACK_REQUEST and view.visible:
		back()

func night_options() -> void:
	var modes := preload("res://hunt/Modes.gd")
	difficulty = OptionButton.new()
	for title in modes.NAMES:
		difficulty.add_item(title)
	entry.add_child(difficulty)
	entry.move_child(difficulty,3)
	difficulty.custom_minimum_size = Vector2(370,46)
	level_note = _text(entry,"",DIM,16)
	level_note.custom_minimum_size = Vector2(360,40)
	level_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	entry.move_child(level_note,4)
	difficulty.item_selected.connect(_mode)
	var idx: int = SoundBus.mode
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--difficulty="):
			idx = clampi(int(arg.get_slice("=",1)),0,6)
	difficulty.select(idx)
	_mode(idx)
	var effects := CheckButton.new()
	effects.text = "Снизить вспышки и тряску"
	effects.button_pressed = SoundBus.reduced
	effects.toggled.connect(_reduce)
	entry.add_child(effects)
	var row := HBoxContainer.new()
	entry.add_child(row)
	_text(row,"Звук",DIM,17)
	var volume := HSlider.new()
	volume.custom_minimum_size = Vector2(215,30)
	volume.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	volume.value = round(SoundBus.volume*100)
	row.add_child(volume)
	volume.value_changed.connect(func(value): SoundBus.volume_change(value*.01))
	home_button = _action(entry,"В главное меню",_home)
	home_button.hide()
	if not OS.has_feature("mobile"):
		_action(entry,"Выйти из игры",_quit)
	entry.get_child(2).custom_minimum_size.y = 1.
	badge.text = "П Е Р В А Я    Н О Ч Ь"
	_hud(false)
	if SoundBus.quick_start<0:
		stage.hunt.title_scene()
	if SoundBus.quick_start>=0:
		difficulty.select(SoundBus.quick_start)
		SoundBus.quick_start = -1
		resume.call_deferred()
	_layout.call_deferred()

func _hud(on: bool) -> void:
	stage.alert.visible = on
	stage.prompt.visible = on
	stage.run.label.visible = on

func _mode(index: int) -> void:
	level_note.text = preload("res://hunt/Modes.gd").NOTES[index]

func _reduce(enabled: bool) -> void:
	SoundBus.reduced = enabled

func _home() -> void:
	if not confirm_home:
		home_button.text = "Завершить текущий забег?"
		confirm_home = true
		return
	SoundBus.save()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://house/HouseRoot.tscn")

func _quit() -> void:
	SoundBus.save()
	G.save_config()
	stage.hunt.silence()
	await get_tree().create_timer(.12,true,false,true).timeout
	get_tree().quit()
