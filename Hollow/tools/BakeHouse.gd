extends Node
const Bake := preload("res://house/navigation/HouseBake.gd")
func _ready() -> void:
	var world := preload("res://house/HouseRoot.tscn").instantiate()
	add_child(world)
	var nav := Bake.bake(world)
	print("Polygons: ",nav.get_polygon_count())
	if nav.get_polygon_count()==0 or ResourceSaver.save(nav,Bake.PATH)!=OK:
		get_tree().quit(1)
		return
	get_tree().quit()
