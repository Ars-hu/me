extends Node
const Station := preload("res://run/Station.gd")
const Pickup := preload("res://run/Pickup.gd")
var session
var world
var entry
var car
var boat
var winch
var flames
var doll
var state := {}
var stations := {}
var levers := {}
var gates := {}
var wire_sparks
var red_lamp

func station(node: Node3D,key: String,point: Vector3,dims: Vector3,guard = null) -> void:
	var target := Station.new()
	target.setup(session,key,point,dims,guard)
	node.add_child(target)
	stations[key] = target

func setup(run) -> void:
	session = run
	world = run.world
	var ground = world.floors[1]
	var lower = world.floors[-2]
	for d in get_tree().get_nodes_in_group("main_exit"):
		if world.is_ancestor_of(d):
			entry = d.leaf
	for g in get_tree().get_nodes_in_group("gates"):
		if world.is_ancestor_of(g):
			gates["sluice" if g.name=="Sluice" else "shutter"] = g
	car = world.floors[-1].get_node("garage/Car")
	boat = lower.get_node("dock/Boat")
	winch = lower.get_node("well/Well")
	flames = ground.get_node("fire/Flames")
	flames.hide()
	wire_sparks = ground.get_node("service/Electric")
	red_lamp = world.fx.lamp(ground,Vector3(-4.92,1.68,9.58),.61,1.52,"warm",Color("ff2f18"),false)
	for m in get_tree().get_nodes_in_group("endpoints"):
		if not world.is_ancestor_of(m):
			continue
		match m.get_meta("kind"):
			"panel":
				var key: String = {"service":"power","garage":"shutter","dock":"sluice"}[str(m.get_parent().name)]
				levers[key] = m
				station(m.get_parent(),key,m.position+Vector3.UP*.1,Vector3(.62,1.17,.88))
			"hearth":
				station(m,"hearth",Vector3(0,.14,.12),Vector3(1.81,1.18,.72))
	station(car,"engine",Vector3(0,.952,1.637),Vector3(1.47,.37,1.05),car.get_node("Hood"))
	station(car,"driver",Vector3(.799,1.134,.361),Vector3(.284,.73,.886),car.get_node("Driver"))
	for sign_x in [-1,1]:
		station(car,"tank" if sign_x==1 else "tank2",Vector3(.975*sign_x,.787,-1.792),Vector3(.211,.446,.519))
	station(boat,"stern",Vector3(.183,.835,-1.927),Vector3(1.14,.914,.772))
	station(boat,"helm",Vector3(.48,.91,.614),Vector3(.865,.9,1.13))
	station(winch,"winch",Vector3(-1.064,1.732,.037),Vector3(.72,1.178,.907))
	station(winch,"bucket",Vector3(.316,1.128,.129),Vector3(.727,.823,.72))

func has(flag: String) -> bool:
	return state.has(flag)

func ready(keys: Array) -> bool:
	for k in keys:
		if not has(k):
			return false
	return true

func prompt(key: String) -> String:
	var id: String = session.carried()
	match key:
		"exit":
			if not has("boards"):
				return "Снять доски  ·  молоток"
			if not has("power"):
				return "Под напряжением  ·  щиток у чёрной лестницы"
			if not has("lock"):
				return "Снять замок  ·  мастер-ключ или отмычка"
			return "Открыть дверь и выйти"
		"power":
			return "Питание снято" if has(key) else "Обесточить  ·  кусачки или предохранитель"
		"shutter","sluice":
			if has(key):
				return "Ворота подняты" if gates[key].progress==1. else "Механизм работает"
			return "Поднять шлюз" if key=="sluice" else "Поднять ворота гаража"
		"engine":
			if id in ["spark","battery"] and not has(id):
				return "Установить  ·  "+Pickup.title(id)
			if not has("battery"):
				return "Нужен аккумулятор"
			return "Двигатель готов" if has("spark") else "Нужна свеча зажигания"
		"tank","tank2":
			return "Бак полон" if has("tank") else "Заправить машину  ·  бензин"
		"driver":
			if not ready(["battery","spark"]):
				return "Проверьте двигатель под капотом"
			if not has("tank"):
				return "Заправьте бак у заднего колеса"
			if gates.shutter.progress<1.:
				return "Поднимите ворота на щитке в гараже"
			return "Уехать  ·  ключ зажигания"
		"stern":
			if id=="fuel" and not has("boat_fuel"):
				return "Заправить лодку"
			if not has("motor"):
				return "Поставить мотор на корму"
			return "Мотор готов" if has("boat_fuel") else "Заправить лодку  ·  бензин"
		"helm":
			if not has("wheel"):
				return "Установить штурвал"
			if not ready(["motor","boat_fuel"]):
				return "Проверьте мотор и топливо на корме"
			if gates.sluice.progress<1.:
				return "Откройте шлюз у причала"
			return "Уплыть по каналу"
		"winch","bucket":
			if not session.graph.well:
				return "Лебёдка сломана  ·  в доме нет деталей"
			if ready(["gear","crank"]):
				return "Подняться в ведре" if key=="bucket" else "Лебёдка готова"
			if key=="bucket":
				return "Почините лебёдку слева"
			if id in ["gear","crank"] and not has(id):
				return "Установить  ·  "+Pickup.title(id)
			return "Нужна шестерня" if not has("gear") else "Нужна рукоять"
		"hearth":
			return "Зажечь  ·  спички или зажигалка" if has("doll") else "Положить куклу в камин"
	return ""

func mark(key: String,station_key: String,message: String,clip := "work") -> void:
	state[key] = true
	var p: Vector3 = entry.global_position if station_key=="exit" else stations[station_key].global_position
	world.mechanical_noise(p,24. if clip=="gate" else 12.,2)
	session.sound.play_at(clip,p)
	world.message(message)

func pull(key: String) -> void:
	var lever = levers[key]
	var finish: Basis = lever.basis*Basis(Vector3.RIGHT,1.56)
	create_tween().tween_property(lever,"basis",finish,.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func activate(key: String) -> void:
	if session.finale:
		return
	var id: String = session.carried()
	match key:
		"exit":
			if not has("boards") and id=="hammer":
				entry.get_node("Seal/Boards").hide()
				mark("boards",key,"Доски сняты")
				return
			if ready(["boards","power"]) and not has("lock") and id in ["master_key","lockpick"]:
				entry.get_node("Seal/Padlock").hide()
				mark("lock",key,"Замок снят","click")
				return
			if ready(["boards","power","lock"]):
				entry.get_parent().unlock()
				entry.use(session.player,false)
				session.finish("exit")
				return
		"power":
			if not has(key) and id in ["fuse","cutter"]:
				if id=="fuse":
					session.spend()
				pull(key)
				red_lamp.hide()
				world.floors[1].get_node("Indicator").hide()
				wire_sparks.emitting = false
				for f in world.fx.flickering:
					if f[0].get_parent().name=="service":
						f[0].hide()
				mark(key,key,"Электрозамок отключён","click")
				return
		"sluice","shutter":
			if not has(key):
				pull(key)
				gates[key]._start(true,false,false)
				gates[key].duration = 2.45
				mark(key,key,"Ворота поднимаются","gate")
				return
		"engine":
			if id in ["battery","spark"] and not has(id) and car.get_node("Hood").progress>.83:
				if id=="battery":
					session.spend(car,Vector3(.468,.899,1.631),Vector3.ZERO,.76)
				else:
					session.spend(car,Vector3(.141,.941,1.576),Vector3(0,0,-.33))
				mark(id,key,"Установлено  ·  "+Pickup.title(id))
				return
		"tank","tank2":
			if not has("tank") and id=="fuel":
				session.spend()
				mark("tank",key,"Машина заправлена")
				return
		"driver":
			if id=="ignition" and ready(["battery","spark","tank","shutter"]) and gates.shutter.progress==1. and car.get_node("Driver").progress>.83:
				session.spend()
				session.finish("car")
				return
		"stern":
			if id=="motor" and not has(id):
				session.spend(boat,Vector3(0,.866,-2.021))
				mark(id,key,"Мотор установлен")
				return
			if id=="fuel" and not has("boat_fuel"):
				session.spend()
				mark("boat_fuel",key,"Лодка заправлена")
				return
		"helm":
			if id=="wheel" and not has(id):
				session.spend(boat,Vector3(.354,1.052,.547))
				mark(id,key,"Штурвал на месте")
				return
			if ready(["wheel","motor","boat_fuel","sluice"]) and gates.sluice.progress==1.:
				session.finish("boat")
				return
		"winch":
			if session.graph.well and id in ["crank","gear"] and not has(id):
				if id=="gear":
					session.spend(winch,Vector3(-1.148,1.931,0),Vector3(0,PI/2,0))
				else:
					session.spend(winch,Vector3(-1.309,1.827,.095),Vector3(0,PI/2,0),1.41)
				mark(id,key,"Лебёдка  ·  "+Pickup.title(id))
				return
		"bucket":
			if session.graph.well and ready(["gear","crank"]):
				session.finish("well")
				return
		"hearth":
			if not has("doll") and id=="doll":
				doll = session.held
				session.spend(flames.get_parent(),Vector3(-8.,.648,-8.875),Vector3(-.38,0,.17))
				mark("doll",key,"Кукла в камине. Нужен огонь.","take")
				return
			if has("doll") and id in ["matches","lighter"]:
				session.spend()
				flames.show()
				session.finish("soul")
				return
	world.message(prompt(key))
