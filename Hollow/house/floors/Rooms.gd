extends "res://house/art/Decor.gd"
const P := preload("res://house/floors/Plans.gd")
const EAST := PI/2
const WEST := -PI/2
var fx
var story: int
var room: String
var bounds: Rect2

func furnish(id: String,floor_node,effects) -> void:
	fx = effects
	story = floor_node.level
	room = id
	bounds = floor_node.rooms[id]
	var c := bounds.get_center()
	var head := 2.45 if story<0 else 2.98
	var l := Vector3(c.x,head-.39,c.y)
	match id:
		"fire": l = Vector3(-5.36,2.52,-8.22)
		"robes": l = Vector3(7.553,2.65,2.928)
		"service": l.x = 8.19
		"hall3": l.x = -3.1
		"toys","scrap": l.y = 1.99
		"well": l.x = 4.93
		"bath": l.x = 10.317
		"boiler": l.x = 6.99
		"cellar": l.x = -7.3
	if id not in ["eaves","fire","dock","maze"]:
		hanging(l,head)
	if story>0 and id!="eaves":
		fx.spray(root,l-Vector3.UP*.802,"dust")
	var nw := Vector3(bounds.position.x+.65,head-.495,bounds.position.y+.132)
	fx.stain(root,nw,Vector2(1.11,1.14),"web",true)
	fx.stain(root,Vector3(c.x,.255,bounds.position.y+.132),Vector2(3.43,.97),"rust" if story<=0 else "soot",true)
	if story<0:
		fx.stain(root,Vector3(c.x-.98,.043,c.y+1.24),Vector2(2.12,1.44),"oil" if id=="garage" else "wet")
		pipes()
	else:
		fx.stain(root,Vector3(bounds.end.x-.83,1.71,bounds.position.y+.125),Vector2(.834,1.45),"crack",true)
	match story:
		1: downstairs(id)
		2: library(id)
		3: bedrooms(id)
		4: attic(id)
		-1: works(id)
		-2: depths(id)
	flush(21.)

func pos(x: float,z: float,yaw := 0.,height := 0.) -> void:
	at(Vector3(x,height,z),yaw)

func hanging(p: Vector3,top: float) -> void:
	var color := "ice" if story in [-2,4] else ("shade" if story==2 else "flame")
	var origin := Vector3(p.x,top,p.z)
	bar(origin,p,.012,"soot")
	cylinder(p+Vector3.UP*.114,.231,.143,"steel" if story<0 else "brass",Vector3.ZERO,.21)
	oval(p,Vector3(.069,.108,.069),color)
	if story<0:
		for j in 6:
			cylinder(p+Vector3(.091*sin(j*PI/3),-.033,.091*cos(j*PI/3)),.008,.263,"rust")
		ring(p-Vector3.UP*.149,.096,.014,"steel")
	var gel: Color = {-2:Color("70e8da"),-1:Color("e9cfab"),1:Color("ffeece"),2:Color("98dcaa"),3:Color("f4bca3"),4:Color("9fbfff")}[story]
	fx.lamp(root,p-Vector3.UP*.176,1.61 if story<0 else 2.34,6.42,"cold" if story in [-2,2,4] else "warm",gel,true,"electric" if story==-1 else "")

func pipes() -> void:
	for i in 2:
		var y := 2.118+i*.211
		var z := bounds.position.y+.243
		if room=="maze":
			continue
		bar(Vector3(bounds.position.x+.13,y,z),Vector3(bounds.end.x-.14,y,z),.059,"rust" if i==0 else "steel")
		for n in int(bounds.size.x/1.82):
			cylinder(Vector3(bounds.position.x+.37+n*1.82,y,z),.081,.067,"steel",LONG)
	cable(Vector3(bounds.position.x+.154,2.485,bounds.position.y+.99),Vector3(bounds.end.x-.157,2.485,bounds.position.y+.99),.291,.013,"rubber")

func downstairs(id: String) -> void:
	match id:
		"fire":
			pos(-8.,-9.53)
			chimney()
			picture(Vector3(-8.,2.34,-9.443),0,1.688,1.127,"family")
			fx.stain(root,Vector3(-8.,1.16,-9.202),Vector2(1.933,1.325),"soot",true)
			var fire := Node3D.new()
			fire.name = "Flames"
			root.add_child(fire)
			fx.hearth(fire,Vector3(-8.,.338,-9.097))
			for kind in ["fire","sparks"]:
				fx.spray(fire,Vector3(-8.,.338,-8.912),kind)
			fx.lamp(fire,Vector3(-8.,.788,-8.421),5.87,5.63,"warm",Color("ff863b"),true,"fire")
			pos(-8.,-6.92)
			carpet(3.88,2.74)
			pos(-10.128,-7.00,2.055)
			chair(true)
			pos(-5.944,-7.09,-2.083)
			chair(true)
			pos(-10.822,-7.928)
			lamp(Vector3.ZERO,1.463,"flame")
			fx.lamp(root,Vector3(-10.83,1.323,-7.719),1.938,3.54,"warm")
			pos(-11.39,-5.954,EAST)
			dresser()
			candle(Vector3(.38,1.064,0))
			pos(-4.501,-8.489,WEST)
			shelf("china",1.866)
			pos(-11.799,-8.692,EAST,1.743)
			window(1.391)
			fx.lamp(root,Vector3(-11.37,1.838,-8.691),1.17,4.2,"cold")
		"foyer":
			pos(-5.75,3.54)
			carpet(2.836,10.227)
			pos(-3.17,9.441,PI)
			dresser(2.497,2)
			picture(Vector3(-3.17,1.83,9.843),PI,1.761,1.906,"mirror")
			pos(-10.87,8.33,PI)
			cabinet()
			pos(-7.537,9.427,PI)
			for i in 6:
				cylinder(Vector3((i-3)*.255,1.603,0),.018,.33,"brass")
				oval(Vector3((i-3)*.255,1.207,0),Vector3(.141,.426,.081),"navy" if i%2==0 else "leather")
			box(Vector3(0,1.776,0),Vector3(1.98,.161,.1),"oak")
			pos(-.502,1.113,WEST)
			clock()
			pos(-8.613,.0,EAST)
			dresser(2.029)
			picture(Vector3(-9.171,1.907,.0),EAST)
			pos(-3.531,-3.883)
			dresser()
			pos(-11.78,5.647,EAST,1.62)
			window(2.21)
			pos(-2.324,2.242)
			chair(true)
			chair_cluster(-5.62,6.57)
			pos(-1.133,8.657)
			crate()
			fx.lamp(root,Vector3(-5.83,2.12,8.741),2.73,5.36,"warm")
			fx.lamp(root,Vector3(-7.721,2.37,-2.986),1.33,6.41,"cold")
			picture(Vector3(-4.286,1.99,-4.341),0,1.38,1.447)
		"dining":
			pos(-.344,-7.45)
			carpet(5.5,3.88)
			table(4.127,1.393)
			for s in [-1,1]:
				for i in 3:
					pos(-1.806+i*1.424,-7.45+s*1.184,PI if s>0 else 0.)
					chair()
			pos(3.462,-8.787,WEST)
			shelf("china",1.81)
			pos(-2.351,-9.411)
			dresser()
			pos(-2.344,-9.374,0,1.061)
			gramophone()
			pos(.529,-9.811,0,1.64)
			window(2.07)
			picture(Vector3(-3.86,1.93,-8.317),EAST)
		"kitchen":
			pos(2.941,2.238,PI/2)
			table(3.474,1.43)
			pos(.824,-2.785,EAST)
			cabinet("fridge")
			pos(.778,.363,EAST)
			cooker()
			pos(.755,2.721,EAST)
			bath(true)
			for z in [2.09,3.185]:
				pos(.302,z,EAST,1.911)
				medicine_cabinet(false)
			pos(5.991,2.35,WEST)
			shelf("china")
			pos(5.82,5.23,WEST)
			dresser(1.78)
			pos(3.28,9.34,PI)
			dresser(3.667)
			for j in 7:
				bottle(Vector3((j-3)*.259,1.061,0),"jade")
			pos(3.279,9.812,PI,1.971)
			window(2.446)
			pos(4.861,7.824,.453,.315)
			frame.basis *= Basis(Vector3.BACK,PI/2)
			chair()
			pos(1.433,7.912)
			crate()
			fx.lamp(root,Vector3(2.41,2.,-3.13),1.584,4.23,"cold")
		"pantry":
			for x in [5.462,10.63]:
				pos(x,-9.231)
				shelf("jars")
			pos(11.25,-6.176)
			crate()
		"service":
			pos(6.753,3.2,EAST,1.421)
			switchbox()
			fx.spray(root,Vector3(7.041,1.397,3.282),"electric")
			fx.lamp(root,Vector3(7.319,1.588,3.251),1.53,2.6,"cold",Color.WHITE,false,"electric")
			pos(10.462,9.225,PI)
			shelf("tools")
			for z in [6.083,7.126]:
				pos(11.34,z)
				crate()

func chair_cluster(x: float,z: float) -> void:
	pos(x,z,0,2.127)
	chandelier()

func library(id: String) -> void:
	match id:
		"gallery":
			pos(-5.31,-.862)
			carpet(5.127,2.21)
			pos(-3.47,1.931,PI)
			clock()
			pos(2.697,-4.017)
			shelf("china")
			pos(-3.556,-3.921)
			dresser(2.013)
			picture(Vector3(-3.54,1.948,-4.45),0,1.57,1.298)
			pos(4.765,.709,WEST)
			chair(true)
			for x in [-8.,2.91]:
				fx.lamp(root,Vector3(x,1.994,-2.789),1.519,4.726,"warm")
		"west":
			pos(-8.421,7.226)
			table(2.119,1.132)
			pos(-11.552,6.369,EAST)
			shelf()
			pos(-8.117,9.603,PI,1.71)
			window()
		"books":
			for i in 4:
				pos(-3.263+i*2.236,-7.373,EAST)
				shelf("books",2.52)
			pos(.24,-9.257)
			table(2.106,.788)
			lamp(Vector3(.581,1.095,0),.397,"shade")
			pos(4.712,-7.578,WEST)
			var q = joint("Тайная секция",Vector3.ZERO,Vector3(1.657,2.26,.476),Vector3(0,1.131,0),Vector3.ZERO,Vector3(-1.52,0,0))
			var sliding = preload("res://house/art/Interior.gd").new(q.root)
			sliding.shelf("books",1.65)
			sliding.body.free()
			q.root.get_node("shelf").free()
			sliding.flush()
			marker("book_cache",Vector3(0,1.108,-.319),"loot").set_meta("guards",[q.root])
			for x in [-2.895,-2.466]:
				bar(Vector3(x,0,-6.819),Vector3(x-.17,2.261,-7.337),.032,"oak")
			for i in 8:
				var p := Vector3(-2.895-i*.02,.178+i*.263,-6.858-i*.061)
				bar(p,p+Vector3(.429,0,0),.021,"oak")
			fx.lamp(root,Vector3(.113,1.577,-9.143),1.58,3.963,"cold",Color("94ffb6"))
		"office":
			pos(-8.43,-7.423,.074)
			table(2.995,1.161,true)
			pos(-8.31,-8.712)
			chair(true)
			pos(-11.266,-8.661,EAST)
			cabinet("safe")
			pos(-10.795,-8.661,EAST)
			var cover = joint("Портрет",Vector3(-.677,.87,0),Vector3(1.352,1.579,.102),Vector3(.675,0,0),Vector3(0,-1.69,0))
			cover.box(Vector3(.675,0,0),Vector3(1.33,1.591,.131),"door")
			cover.oval(Vector3(.675,.197,.082),Vector3(.206,.277,.054),"skin")
			for s in [-1,1]:
				cover.oval(Vector3(.673+s*.093,.23,.139),Vector3(.034,.019,.012),"black")
				cover.box(Vector3(.677+s*.625,0,.103),Vector3(.051,1.596,.034),"brass")
			cover.oval(Vector3(.675,-.406,.089),Vector3(.527,.349,.067),"black")
			cover.flush()
			root.get_node("safe").get_meta("guards").append(cover.root)
			pos(-5.978,-9.234)
			dresser(1.347)
			pos(-10.522,-5.399)
			cylinder(Vector3(0,.37,0),.063,.74,"brass")
			oval(Vector3(0,1.115,0),Vector3.ONE*.351,"verdigris")
			ring(Vector3(0,1.115,0),.395,.024,"brass",Vector3(1.571,0,.36))
			fx.lamp(root,Vector3(-9.03,1.623,-7.4),1.56,3.7,"warm")
		"guest":
			pos(-2.617,8.387,PI)
			bed(false)
			pos(-.414,9.216,PI)
			dresser(.91,2)
			pos(3.928,4.547,WEST)
			cabinet()
			for i in 4:
				box(Vector3.ZERO+Vector3((i-1.6)*.477,.873,2.341),Vector3(.521,1.743,.063),"linen",Vector3(0,.261*(-1 if i%2 else 1),0))
			pos(-3.423,3.178)
			crate(1.1,true)
			pos(.19,6.37)
			carpet(2.82,3.671)
			picture(Vector3(.586,1.948,9.657),PI)
		"archive":
			for z in [-7.648,-.29,5.89]:
				pos(6.026,z,EAST)
				shelf("archive")
			pos(9.56,9.044,PI)
			table(2.484,.899,true)
			pos(11.4,6.05)
			crate()
			fx.lamp(root,Vector3(6.777,1.94,-5.412),1.649,5.09,"warm")

func bedrooms(id: String) -> void:
	match id:
		"hall3":
			for z in [-.657,6.448]:
				pos(-6.96,z)
				carpet(2.73,4.042)
			for x in [-3.676,2.777]:
				pos(x,4.157)
				shelf("books",2.245)
				picture(Vector3(x,1.751,9.411),PI,1.431,1.716)
				pos(x,8.925,PI)
				dresser(1.81)
			# Partition around the interior return passage.
			block(Vector3(-.412,1.59,3.93),Vector3(8.908,3.179,.191),"third_wall")
			pos(-.423,3.234,PI)
			clock()
			for x in [-4.939,-.371,4.474]:
				picture(Vector3(x,1.818,-4.163),0,1.17,1.316)
			pos(-8.549,-.013,EAST)
			dresser()
			for x in [-2.309,1.47]:
				pos(x,-4.143,0,1.931)
				sconce()
				fx.lamp(root,Vector3(x,2.053,-3.746),.922,3.56,"warm",Color("f3bb90"),false)
			pos(-.311,9.363,PI,1.653)
			window()
			fx.lamp(root,Vector3(-.117,2.106,7.459),2.37,6.138,"warm")
		"master":
			pos(-7.134,-8.194)
			bed(true)
			pos(-5.192,-9.072)
			dresser(1.028,2)
			candle(Vector3(0,.799,0))
			pos(-10.755,-7.7,EAST)
			cabinet()
			pos(-3.727,-9.06)
			dresser(1.588)
			picture(Vector3(-3.712,1.775,-9.544),0,1.223,1.366,"mirror")
			pos(-8.283,-5.813)
			carpet(3.384,1.891)
			picture(Vector3(-10.67,1.998,-4.446),PI)
		"child":
			pos(.133,-8.209)
			bed(false,true)
			pos(3.096,-8.963)
			dresser()
			box(Vector3(0,1.178,0),Vector3(.393,.201,.226),"brass")
			box(Vector3(0,1.391,-.139),Vector3(.389,.264,.04),"walnut",Vector3(-.192,0,0))
			picture(Vector3(3.134,1.778,-9.551),0,.794,.743,"drawing")
			pos(4.49,-5.316,PI)
			chair(false,true)
			for i in 9:
				box(Vector3(-.56+.362*sin(i*7.7),.056,.842+.37*cos(i*4.86)),Vector3.ONE*.114,"green" if i%2==0 else "red",Vector3(0,i,0))
		"bath":
			pos(10.862,-7.722,EAST)
			bath()
			pos(6.632,-9.075)
			bath(true)
			pos(6.646,-9.383,0,1.796)
			medicine_cabinet(true)
			pos(6.632,-9.075)
			cylinder(Vector3(.448,.128,1.311),.271,.256,"rust",Vector3.ZERO,1.51)
			fx.spray(root,Vector3(10.838,1.751,-7.768),"leak")
		"robes":
			for z in [.314,3.213]:
				pos(6.543,z,EAST)
				cabinet()
			pos(8.424,8.645,PI)
			cabinet()
			for x in [9.376,10.573]:
				pos(x,6.871)
				crate(.915,true)
			fx.lamp(root,Vector3(9.1,2.31,-3.291),1.43,4.937,"cold")

func attic(id: String) -> void:
	match id:
		"attic":
			pos(-1.549,1.119)
			chandelier()
			for i in 6:
				pos(-7.244+i*2.843,5.871+cos(i),i*.25)
				crate(1.198,i%2==0)
				if i%2==1:
					oval(Vector3(0,.766,0),Vector3(.819,.569,.719),"linen")
					for j in 16:
						oval(Vector3(.66*sin(j*TAU/16),.621,.546*cos(j*TAU/16)),Vector3(.178,.591,.161),"linen")
			pos(-8.236,-.06,EAST)
			shelf("archive")
			for s in [-1,1]:
				pos(s*5.721,.511)
				crate(1.16,true)
			pos(-11.79,4.264,EAST,1.26)
			window()
			fx.shaft(root,Vector3(-11.42,1.948,4.266),Vector3(-5.273,.126,2.11),9.,19.)
			fx.lamp(root,Vector3(6.03,2.388,-1.491),1.184,5.13,"cold")
		"scrap":
			pos(-10.784,-6.891,EAST)
			bike()
			for x in [-8.79,-2.025]:
				pos(x,-7.694)
				for i in 3:
					box(Vector3(0,.102+i*.649,0),Vector3(2.1,.075,.601),"walnut")
				for s in [-1,1]:
					cylinder(Vector3(s,.774,0),.042,1.554,"oak")
				solid(Vector3(0,.755,0),Vector3(2.13,1.526,.59))
				crate(.618,true)
			pos(-3.121,-5.214)
			crate()
		"toys":
			pos(2.824,-7.559)
			table(2.44,1.05,true)
			marker("workbench",Vector3(-.053,1.221,.275),"loot")
			candle(Vector3(.612,1.082,.071))
			pos(6.063,-5.531,-.713)
			chair(false,true)
			picture(Vector3(2.712,1.732,-8.086),0,.757,.627,"drawing")
			for j in 3:
				pos(10.689,-7.33+j*.883)
				crate(.763,true)
				oval(Vector3(.04,.691,0),Vector3(.097,.109,.101),"ivory")
				oval(Vector3(.04,.72,.093),Vector3(.019,.019,.012),"black")
		"eaves":
			pos(-.216,-8.961)
			marker("attic_cache",Vector3(0,.157,0),"loot")
			fx.lamp(root,Vector3(0,.53,-8.887),.573,4.212,"cold",Color.WHITE,false)

func works(id: String) -> void:
	match id:
		"garage":
			pos(-.729,-4.574,PI)
			vehicle("car")
			for i in 3:
				pos(-4.416,-8.621+i*.877)
				tire(Vector3(0,.398,0))
			pos(-3.192,-7.314,.74)
			jack()
			pos(-4.326,-2.647,EAST)
			shelf("tools")
			for i in 3:
				pos(3.361,-8.763+i*.793)
				drum()
			pos(3.701,-1.713,WEST)
			switchbox_at(1.413)
			pos(2.854,-2.242)
			bottle(Vector3.ZERO,"jade")
			fx.stain(root,Vector3(-.457,.028,-1.99),Vector2(3.81,2.249),"oil")
			fx.lamp(root,Vector3(-.822,2.327,-8.451),3.7,5.94,"cold")
		"shop":
			pos(-4.228,4.274,EAST)
			table(2.904,1.243,true)
			box(Vector3(0,1.733,-.621),Vector3(2.507,1.211,.063),"steel")
			for i in 11:
				for j in 4:
					oval(Vector3((i-5)*.212,1.415+j*.233,-.573),Vector3.ONE*.012,"black")
			for i in 5:
				bar(Vector3(i*.442-.874,1.39,-.56),Vector3(i*.442-.874,1.74,-.56),.021,"steel")
				ring(Vector3(i*.442-.874,1.786,-.56),.047,.015,"steel",SIDE)
			pos(-3.728,3.81,EAST,1.082)
			bench_vise()
			pos(-1.64,9.219,PI)
			shelf("tools")
			pos(2.722,8.963,PI)
			cabinet("locker")
			pos(3.352,3.217,WEST)
			drum()
			pos(-3.172,8.875)
			box(Vector3(0,.573,0),Vector3(.986,.821,.86),"verdigris")
			engine(Vector3(0,.566,.372))
		"boiler":
			pos(6.694,-1.892)
			boiler()
			fx.spray(root,Vector3(7.495,1.773,-1.061),"steam")
			pos(10.703,-6.788)
			drum()
			fx.lamp(root,Vector3(6.532,1.982,-6.514),2.37,5.647,"warm")
			pos(6.874,9.316,PI)
			shelf("tools")
			for i in 37:
				oval(Vector3(rng.randf_range(-3.774,-1.872),rng.randf_range(.046,.416),rng.randf_range(.03,1.242)),Vector3.ONE*rng.randf_range(.103,.263),"soot")
		"cellar":
			for z in [-7.628,.134,6.923]:
				pos(-8.664,z,EAST)
				shelf("wine")
			pos(-6.337,-8.639)
			cabinet("safe")
			for j in 3:
				pos(-6.227,-1.961+j*1.11)
				crate()
			fx.lamp(root,Vector3(-7.456,1.814,-6.074),1.54,5.431,"warm")

func switchbox_at(h: float) -> void:
	frame.origin.y = h
	switchbox()

func depths(id: String) -> void:
	match id:
		"maze":
			for s in [-1,1]:
				for z in [-3.574,3.516]:
					hanging(Vector3(s*5.396,2.163,z),2.54)
					fx.spray(root,Vector3(s*3.961,2.534,z),"leak")
			fx.lamp(root,Vector3(.191,1.944,.03),1.02,4.943,"cold",Color("86caaa"))
		"dock":
			pos(-8.344,-8.437)
			pool(Vector3(0,-.217,0),Vector2(7.354,2.85))
			solid(Vector3(0,.05,0),Vector3(7.282,.486,2.7))
			for j in 22:
				box(Vector3((j-10)*.311,.018,1.887),Vector3(.303,.058,1.114),"oak")
			for j in 5:
				cylinder(Vector3((j-2)*1.392,.139,1.39),.093,1.197,"oak")
				for n in 4:
					ring(Vector3((j-2)*1.392,.447+n*.044,1.39),.104,.022,"linen")
			pos(-8.319,-8.467,-EAST,-.23)
			vehicle("boat")
			pos(-4.425,-9.707)
			switchbox_at(1.442)
			fx.lamp(root,Vector3(-7.64,2.19,-7.115),3.61,6.971,"cold",Color("6cc1b5"))
			fx.lamp(root,Vector3(-3.212,1.738,-7.881),1.243,4.463,"warm")
		"well":
			pos(8.,-7.62)
			vehicle("well")
			for i in 24:
				var a := i*TAU/24
				if cos(a)<-.741 or sin(a)>.796:
					var v := Vector3(2.246*sin(a),1.305,2.154*cos(a))
					box(v,Vector3(.642,2.592,.146),"b2_wall",Vector3(0,a,0))
					solid(v,Vector3(.642,2.592,.146),Vector3(0,a,0))
			fx.shaft(root,Vector3(8.,4.226,-7.621),Vector3(8.003,.3,-7.61),6.,13.)
			fx.spray(root,Vector3(8.,2.323,-7.613),"leak")
		"south":
			for x in [-2.93,2.93]:
				pos(x,6.772)
				block(Vector3(0,1.29,0),Vector3(.881,2.58,2.266),"moss")
		_:
			pos(bounds.get_center().x,bounds.end.y-.543,PI)
			if id=="vault1":
				pos(0,-9.494)
			shelf("tools")
			pos(bounds.position.x+.895,bounds.position.y+1.131)
			crate(.856,true)
			pos(bounds.end.x-1.186,bounds.position.y+.795)
			crate()

func vehicle(id: String) -> void:
	var model := preload("res://house/models/Asset.gd").new()
	model.name = id.capitalize()
	model.asset_id = id
	model.set_meta("unrepaired",true)
	model.transform = frame
	root.add_child(model)
