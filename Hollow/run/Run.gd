extends Node3D
const Graph := preload("res://run/SpawnGraph.gd")
const Pickup := preload("res://run/Pickup.gd")
const Hand := preload("res://run/Hand.gd")
const Exits := preload("res://run/Exits.gd")
const Journal := preload("res://run/Journal.gd")
const Finale := preload("res://run/Finale.gd")
const Sound := preload("res://run/Sound.gd")
var world
var player
var hand := Hand.new()
var held
var graph
var items := []
var exits := Exits.new()
var journal := Journal.new()
var finale
var sound := Sound.new()
var label := Label.new()
signal item_changed(id: String)
signal beacon(active: bool, actor: Node3D)
signal escaped(route: String)

func setup(house,number: int) -> void:
	world = house
	player = house.player
	player.reach.collision_mask = 1|8|16
	player.camera.add_child(hand)
	hand.setup(player)
	player.drop_requested.connect(drop)
	add_child(sound)
	graph = Graph.new(_locations())
	if not graph.generate(number):
		push_error("No valid spawn for run "+str(number))
		world.message("Ошибка генерации тайников")
		return
	for n in graph.layout:
		var s: Dictionary = graph.slots[n]
		var item := Pickup.new()
		s.anchor.add_child(item,true)
		item.setup(self,s,graph.layout[n])
		items.append(item)
		if s.kind=="drawer":
			s.guards[0].set_meta("contents",item)
	add_child(exits)
	exits.setup(self)
	var ui = world.get_node("Controls")
	ui.add_child(label)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size",19)
	label.add_theme_color_override("font_color",Color("edc897"))
	label.add_theme_constant_override("outline_size",6)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.offset_left = -328
	label.offset_top = 107
	label.size = Vector2(656,40)
	journal.setup(self)

func _locations() -> Array:
	var result := []
	for a in get_tree().get_nodes_in_group("loot"):
		if not world.is_ancestor_of(a):
			continue
		var room: Node = a
		while room and not room.get_parent() in world.floors.values():
			room = room.get_parent()
		if not room:
			continue
		var kind: String = a.get_meta("kind")
		var guards: Array = a.get_meta("guards",[])
		var key := ""
		for g in guards:
			if g.lock_id!="":
				key = g.lock_id
		# Cloth-covered crates and the broken dolls are scenic pieces.
		if kind=="crate" and room.name in ["toys","attic","scrap"]:
			continue
		result.append({"room":str(room.name),"level":room.get_parent().level,
			"kind":kind,"key":key,"guards":guards,"anchor":a})
	return result

func carried() -> String:
	return held.id if held else ""

func _changed() -> void:
	hand.present(held)
	item_changed.emit(carried())
	beacon.emit(carried()=="doll",player)

func take(item) -> void:
	if not item.can_take or held or finale:
		return
	held = item
	_changed()
	sound.play_at("take",player.global_position+Vector3.UP)
	if held.id=="doll":
		world.message("Кукла зовёт Смотрительницу")
	elif held.id=="code":
		world.message("Записка  ·  17 / 04  ·  Держите её у сейфа")

func spend(node: Node3D = null,p := Vector3.ZERO,r := Vector3.ZERO,scale_factor := 1.) -> void:
	var item = held
	held = null
	if node:
		item.fit(node,p,r,scale_factor)
	else:
		item.mode = Pickup.State.FITTED
		item.reparent(self,false)
		item.hide()
	_changed()

func drop() -> void:
	if not held or finale or InputManager.blocked:
		return
	var item = held
	held = null
	item.toss(player.camera)
	_changed()

func impact(p: Vector3) -> void:
	world.mechanical_noise(p,16.,3,&"drop")
	sound.play_at("drop",p)

func recall() -> int:
	var count := 0
	for item in items:
		if item.mode in [Pickup.State.DROPPED,Pickup.State.FALLING]:
			item.restore()
			count += 1
	return count

func _pickup(target):
	if target is Pickup:
		return target
	if target and target.has_meta("contents"):
		var item = target.get_meta("contents")
		if item.mode==Pickup.State.STORED and item.can_take:
			return item
	return null

func prompt(target) -> String:
	if not target or finale:
		return ""
	var item = _pickup(target)
	if item:
		if held:
			return "Освободите руку  ·  "+Pickup.title(item.id)
		return "Взять  ·  "+Pickup.title(item.id)
	if target==exits.entry:
		return exits.prompt("exit")
	if target.has_method("hint"):
		if target is AnimatableBody3D and target.lock_id!="" and target.lock_id!="mechanism":
			return ("Отпереть  ·  " if target.lock_id==carried() else "Нужно  ·  ")+Pickup.title(target.lock_id)
		return target.hint()
	return ""

func interact(target) -> bool:
	if not target or finale:
		return true
	var item = _pickup(target)
	if item:
		take(item)
		return true
	if target==exits.entry:
		exits.activate("exit")
		return true
	if target is AnimatableBody3D and target.lock_id!="" and target.lock_id!="mechanism":
		if target.lock_id!=carried():
			world.message(prompt(target))
			return true
		if target.is_door:
			target.get_parent().unlock()
		else:
			target.lock_id = ""
		sound.play_at("click",target.global_position)
		world.mechanical_noise(target.global_position,7.,2)
	return false

func finish(route: String) -> void:
	if finale:
		return
	escaped.emit(route)
	hand.hide()
	finale = Finale.new()
	add_child(finale)
	finale.begin(self,route)

func _process(_dt: float) -> void:
	label.visible = held!=null and not InputManager.blocked
	if label.visible:
		label.text = Pickup.title(held.id)+"     /     ["+InputManager.glyph("drop")+"]  Бросить"
