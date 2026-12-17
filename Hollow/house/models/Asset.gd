extends Node3D
## Static presentation root. Moving parts retain separate bodies.
const Builder := preload("res://house/models/Models.gd")
@export var asset_id := "pursuer"
var build_id := ""

func _ready() -> void:
	build(asset_id)

func build(id: String) -> void:
	if build_id==id:
		return
	for node in get_children():
		remove_child(node)
		node.queue_free()
	build_id = id
	var override := SurfaceLibrary.model(id)
	var k := Builder.new(self)
	k.local_uv = id in Builder.ITEMS
	match id:
		"car": k.car()
		"boat": k.boat()
		"well": k.winch()
		"pursuer": k.pursuer()
		_: k.item(id)
	k.flush(32.)
	if override:
		for node in get_children():
			if node is VisualInstance3D or str(node.name).begins_with("Arm") or str(node.name).begins_with("Leg") or node.name in ["Skull","Wheels","Pail"]:
				node.hide()
		add_child(override)
