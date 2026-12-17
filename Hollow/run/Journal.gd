extends RefCounted
var session
var menu
var sheet := PanelContainer.new()
var rows := []
var heading: Label
var close: Button
var recall: Button

func setup(run) -> void:
	session = run
	menu = run.world.get_node("GraphicsPanel")
	var button: Button = menu._action(menu.entry,"Дневник побега",open)
	menu.entry.move_child(button,4)
	menu.view.add_child(sheet)
	sheet.hide()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation",10)
	sheet.add_child(col)
	heading = menu._text(col,"",menu.GOLD,19)
	for title in ["01    Парадная дверь    /    +1","02    Машина    /    −1","03    Лодка    /    −2","04    Колодец    /    −2","05    Последняя просьба    /    +1"]:
		menu._text(col,title,menu.GOLD,21)
		var label: Label = menu._text(col,"",menu.WHITE,18)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size = Vector2(692,47)
		rows.append(label)
	var bar := HBoxContainer.new()
	col.add_child(bar)
	close = menu._action(bar,"Назад",back)
	recall = menu._action(bar,"Вернуть брошенные вещи",recover)
	menu.get_viewport().size_changed.connect(resize)
	menu.journal = self

func resize() -> void:
	if not sheet.visible:
		return
	var safe: Rect2 = menu.ui.touch.safe_rect()
	sheet.reset_size()
	var factor := minf(1.,minf((safe.size.x-32.)/sheet.size.x,(safe.size.y-32.)/sheet.size.y))
	sheet.scale = Vector2.ONE*factor
	sheet.position = safe.get_center()-sheet.size*factor*.5

func open() -> void:
	var ex = session.exits
	heading.text = "Д Н Е В Н И К     /     "+str(session.graph.run_seed)
	var list := [
		[["boards","Доски · молоток"],["power","Щиток чёрного хода · кусачки или предохранитель"],["lock","Замок · мастер-ключ или отмычка"]],
		[["battery","Аккумулятор"],["spark","Свеча под капотом"],["tank","Бензин у заднего колеса"],["shutter","Ворота"],["ignition","Ключ у руля за левой дверью"]],
		[["motor","Мотор на корме"],["boat_fuel","Бензин"],["wheel","Штурвал"],["sluice","Рычаг шлюза"],["sail","К штурвалу"]],
		[["gear","Шестерня"],["crank","Рукоять"],["lift","Ведро"]],
		[["doll","Кукла в камине"],["burn","Спички или зажигалка"]]]
	for i in rows.size():
		var segments := PackedStringArray()
		for item in list[i]:
			segments.append(("✓ " if ex.has(item[0]) else "○ ")+item[1])
		rows[i].text = "    ".join(segments)
	if not session.graph.well:
		rows[3].text = "В эту ночь обе детали лебёдки потеряны."
	menu.entry.hide()
	sheet.show()
	close.grab_focus()
	resize.call_deferred()

func recover() -> void:
	var count: int = session.recall()
	heading.text = "Возвращено в исходные тайники  ·  "+str(count)
	close.grab_focus()

func back() -> void:
	sheet.hide()
	menu.entry.show()
	menu.start.grab_focus()
