extends Node3D

const Kit := preload("res://house/art/Kit.gd")
@export var metal := false
@export var lock_id := ""
@export var title := "Дверь"
@export var grille := false
@onready var leaf := $Hinge

func _ready() -> void:
	add_to_group("doors")
	leaf.swing = Vector3(0,2.994,0)
	leaf.lock_id = lock_id
	leaf.title = title
	leaf.is_door = true
	var k := Kit.new(self)
	var rim := "steel" if metal else "walnut"
	for s in [-1,1]:
		for i in [-1,1]:
			k.box(Vector3(s*.639,1.155,i*.113),Vector3(.126,2.31,.066),rim)
			k.box(Vector3(s*.66,1.16,i*.154),Vector3(.03,2.32,.031),"rust" if metal else "oak")
			k.box(Vector3(s*.64,.12,i*.123),Vector3(.151,.24,.086),rim)
		k.box(Vector3(0,2.314,s*.125),Vector3(1.45,.135,.1),rim)
		k.box(Vector3(0,2.39,s*.14),Vector3(1.51,.045,.14),rim)
		for y in [.24,1.13,1.94]:
			k.cylinder(Vector3(-.571,y,s*.047),.021,.18,"brass")
	k.flush()
	var visual := Node3D.new()
	k = Kit.new(visual)
	k.at(Vector3(.568,0,0))
	if grille:
		for i in 10:
			k.cylinder(Vector3(-.50+i*.111,1.12,0),.021,2.22,"rust")
		for y in [.08,1.03,2.16]:
			k.box(Vector3(0,y,0),Vector3(1.12,.11,.075),"steel")
	else:
		k.box(Vector3(0,1.117,0),Vector3(1.126,2.22,.066),"verdigris" if metal else "door")
		for s in [-1,1]:
			for x in [-.24,.24]:
				for y in [.55,1.64]:
					k.box(Vector3(x,y,.04*s),Vector3(.391,.778,.024),rim)
					k.box(Vector3(x,y,.055*s),Vector3(.339,.716,.022),"verdigris" if metal else "oak")
			for y in [.14,1.06,2.08]:
				k.box(Vector3(0,y,s*.052),Vector3(1.095,.088,.034),rim)
				for x in [-.47,-.37,.37,.47]:
					k.oval(Vector3(x,y,s*.074),Vector3(.016,.016,.009),"brass")
	for s in [-1,1]:
		k.box(Vector3(.423,1.042,s*.068),Vector3(.094,.273,.022),"brass")
		k.cylinder(Vector3(.422,1.103,.108*s),.033,.092,"brass",Vector3(PI/2,0,0))
		k.bar(Vector3(.423,1.10,.15*s),Vector3(.244,1.088,.15*s),.022,"gold",1.35)
		k.oval(Vector3(.42,.98,.081*s),Vector3(.013,.025,.007),"soot")
	k.flush()
	SurfaceLibrary.mount(leaf,"steel_door" if metal else "wood_door",visual)
	if lock_id!="":
		var seal := Node3D.new()
		seal.name = "Seal"
		leaf.add_child(seal)
		var padlock := Node3D.new()
		padlock.name = "Padlock"
		seal.add_child(padlock)
		k = Kit.new(padlock)
		var boards := Node3D.new()
		boards.name = "Boards"
		seal.add_child(boards)
		var wood := Kit.new(boards)
		for s in [-1,1]:
			if lock_id=="hammer":
				for h in [0.65,1.45]:
					wood.box(Vector3(.56,h,.091*s),Vector3(1.41,.148,.046),"oak",Vector3(0,0,.26 if h<1. else -.17))
					for x in [-.587,.587]:
						wood.oval(Vector3(.56+x,h+x*(.26 if h<1. else -.17),.118*s),Vector3(.013,.013,.008),"steel")
			if lock_id!="hammer" or title=="Главный выход":
				k.ring(Vector3(1.,.96,.144*s),.064,.014,"steel",Vector3(PI/2,0,0))
				k.box(Vector3(1.,.899,.144*s),Vector3(.168,.127,.067),"brass")
				k.oval(Vector3(1.,.896,.181*s),Vector3(.013,.026,.008),"black")
		wood.flush()
		k.flush()

signal unlocked

func unlock() -> void:
	leaf.lock_id = ""
	lock_id = ""
	unlocked.emit()
	if leaf.has_node("Seal"):
		leaf.get_node("Seal").queue_free()
