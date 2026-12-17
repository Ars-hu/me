extends Control

signal closed
var router
var panel := PanelContainer.new()
var title := Label.new()
var scale_bar := HSlider.new()
var opacity := HSlider.new()
var status := Label.new()
var bottom := false
var C := ControlConfig

func setup(touch) -> void:
	router = touch
	router.editor_panel = panel
	router.selected.connect(select)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var bg := ColorRect.new()
	bg.color = Color(0.02,0.04,0.05,0.58)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(title)
	_slider(col,"Размер",scale_bar,0.5,2.0,2)
	_slider(col,"Прозрачность",opacity,0.1,1.0,3)
	var line := HBoxContainer.new()
	col.add_child(line)
	_button(line,"Сброс",reset)
	_button(line,"Копировать",copy)
	_button(line,"Вставить",paste)
	_button(line,"↕",flip)
	_button(line,"Готово",close)
	col.add_child(status)
	resized.connect(place)
	hide()

func _slider(col: Control, label: String, bar: HSlider, low: float, high: float, slot: int) -> void:
	var row := HBoxContainer.new()
	col.add_child(row)
	var text := Label.new()
	text.text = label
	text.custom_minimum_size.x = 170
	row.add_child(text)
	bar.min_value = low
	bar.max_value = high
	bar.step = 0.05
	bar.custom_minimum_size = Vector2(286,40)
	bar.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(bar)
	bar.value_changed.connect(func(v):
		C.layout[router.focus_action][slot] = v
		C.mark()
		select(router.focus_action))

func _button(parent: Control, label: String, callback: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size.y = 48
	b.pressed.connect(callback)
	parent.add_child(b)

func open() -> void:
	show()
	router.editing = true
	router.refresh()
	select(router.focus_action)
	place.call_deferred()
	scale_bar.grab_focus()

func select(a: String) -> void:
	var l: Array = C.layout[a]
	scale_bar.set_value_no_signal(l[2])
	opacity.set_value_no_signal(l[3])
	title.text = "%s   /   ×%.2f    %d%%" % ["Джойстик" if a == "stick" else C.ACTIONS[a],l[2],roundi(l[3]*100)]
	status.text = "Перетащите круг. ↕ перемещает панель."

func flip() -> void:
	bottom = not bottom
	place()

func place() -> void:
	if not visible:
		return
	panel.reset_size()
	var safe: Rect2 = router.safe_rect()
	panel.position = Vector2(safe.get_center().x-panel.size.x/2,safe.end.y-panel.size.y if bottom else safe.position.y)

func reset() -> void:
	C.layout = C.HUD.duplicate(true)
	C.mark()
	select(router.focus_action)

func copy() -> void:
	DisplayServer.clipboard_set(JSON.stringify(C.layout))
	status.text = "Раскладка скопирована в JSON"

func paste() -> void:
	var parser := JSON.new()
	var text := DisplayServer.clipboard_get()
	if text.length() <= 8192 and parser.parse(text) == OK:
		var data := C.read_layout(parser.data)
		if not data.is_empty():
			C.layout = data
			C.mark()
			select(router.focus_action)
			status.text = "Раскладка загружена"
			return
	status.text = "Неверная раскладка в буфере обмена"

func close() -> void:
	router.cancel()
	router.editing = false
	router.refresh()
	C.mark()
	hide()
	closed.emit()
