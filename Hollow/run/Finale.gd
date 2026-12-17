extends Node3D
const Kit := preload("res://house/art/Kit.gd")
const CREDITS := {
	"exit":["До рассвета","Замок щёлкнул в последний раз. Дом остался за спиной."],
	"car":["Седьмой километр","Скрежет заглох далеко позади. В баке ещё полканистры."],
	"boat":["Ниже по течению","Шлюз закрылся. На воде больше не слышно шагов."],
	"well":["Серебряная нить","Сквозь шесть этажей камня. Наверху пахнет мокрой травой."],
	"soul":["Колыбельная","Дочь свободна. Впервые за много лет мать уснула."]}

var run
var ex
var cam: Camera3D
var route := ""
var time := 0.
var origin := Vector3.ZERO
var subject: Node3D
var glow: OmniLight3D
var lift_parts := []
var layer := CanvasLayer.new()
var fade := ColorRect.new()
var card := VBoxContainer.new()
var done := false
var restart: Button
var closed := false
const LENGTH := 7.6

func begin(session,id: String) -> void:
	run = session
	ex = run.exits
	route = id
	InputManager.set_blocked(true)
	run.player.set_physics_process(false)
	run.player.set_process(false)
	run.player.beam.hide()
	run.world.get_node("Controls").hide()
	cam = run.player.camera
	cam.top_level = true
	cam.fov = 63.
	_overlay()
	run.sound.score(id)
	match route:
		"exit":
			origin = Vector3(-5.8,0,10)
			_outside()
		"car","boat":
			subject = ex.car if id=="car" else ex.boat
			origin = subject.global_position
			for c in subject.get_children():
				if c is AnimatableBody3D and c.opened:
					c._start(false,false,false)
			for emitter in subject.find_children("*","GPUParticles3D",true,false):
				emitter.emitting = true
			glow = _light(subject,Vector3(0,1.14,2.38),Color("ffdaa4") if id=="car" else Color("8bddff"),3.7)
			_lanterns()
		"well":
			for floor_node in run.world.floors.values():
				floor_node.show()
			origin = ex.winch.global_position
			subject = ex.winch.get_node("Pail")
			for part in run.items:
				if part.id in ["crank","gear"]:
					lift_parts.append(part)
			_well()
		"soul":
			origin = ex.doll.global_position
			_soul()
	_shot(0.)

func _light(parent: Node3D,p: Vector3,tint: Color,power: float) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = power
	light.omni_range = 6.
	light.position = p
	parent.add_child(light)
	return light

func _outside() -> void:
	var k := Kit.new(self)
	k.at(origin)
	k.box(Vector3(0,-.116,11),Vector3(44,.218,22),"moss")
	k.box(Vector3(0,-.051,11),Vector3(2.4,.102,22),"b1_floor")
	for s in [-1,1]:
		for i in 26:
			var p := Vector3(s*k.rng.randf_range(2.1,10.),-.1,1.+i*.77)
			var top := p+Vector3(k.rng.randf_range(-1.,1.),7.,0.)
			k.bar(p,top,.26,"ebony",.23)
			for j in 9:
				var a := p.lerp(top,.31+j*.064)
				var b := a+Vector3(cos(j*4.),.69,sin(j*4.))*1.56
				k.bar(a,b,.063,"walnut",.18)
				k.bar(a.lerp(b,.59),b+Vector3(.34,.62,.51),.031,"ebony",.12)
		for j in 36:
			k.cylinder(Vector3(1.71*s,.432,.7+j*.39),.023,.88,"steel")
		k.bar(Vector3(1.71*s,.757,.65),Vector3(1.71*s,.757,14.61),.043,"rust")
		for z in [3.,9.,15.]:
			var p := Vector3(1.75*s,1.26,z)
			k.cylinder(p,.063,2.52,"steel")
			k.oval(p+Vector3.UP*1.36,Vector3(.147,.247,.147),"ice")
			_light(self,origin+p+Vector3.UP*1.18,Color("98c5ef"),3.)
	for i in 26:
		var p := Vector3(k.rng.randf_range(-15.,15.),-.317,k.rng.randf_range(18.,21.))
		k.oval(p,Vector3(2.84,k.rng.randf_range(.59,1.85),2.42),"moss")
	for j in 128:
		var p := Vector3(k.rng.randf_range(-16.,16.),k.rng.randf_range(1.7,13.),24.5)
		k.oval(p,Vector3.ONE*k.rng.randf_range(.007,.023),"ice")
	k.oval(Vector3(0,4.7,19.),Vector3.ONE*.793,"ice")
	k.flush(42.)

func _lanterns() -> void:
	var dir := Vector3.FORWARD if route=="car" else Vector3.LEFT
	for j in 4:
		var p := origin+dir*(5.9+j*3.13)+Vector3.UP*1.86
		_light(self,p,Color("ff984a") if route=="car" else Color("5cbab9"),1.3)

func _well() -> void:
	# Continue above the attic with a moonlit rim and masonry lining.
	var k := Kit.new(self)
	k.at(origin)
	for i in 26:
		var a := i*TAU/26.
		var dir := Vector3(sin(a),0,cos(a))
		k.box(dir*.923+Vector3.UP*18.76,Vector3(.242,1.31,.184),"stone",Vector3(0,a,0))
	k.oval(Vector3(.19,25.,-.17),Vector3.ONE*1.12,"ice")
	k.cylinder(Vector3(-.44,11.12,.28),.018,19.1,"linen")
	k.flush(35.)
	glow = _light(self,origin+Vector3.UP*3.,Color("b0dcff"),1.5)
	_light(self,origin+Vector3.UP*19.92,Color("d8edff"),6.2)

func _soul() -> void:
	subject = Node3D.new()
	add_child(subject)
	subject.global_position = origin
	var k := Kit.new(subject)
	var ghost := ShaderMaterial.new()
	ghost.shader = preload("res://run/Spirit.gdshader")
	k.palette["ice"] = ghost
	k.oval(Vector3(0,.32,0),Vector3(.101,.123,.093),"ice")
	k.cylinder(Vector3(0,.024,0),.203,.401,"ice",Vector3.ZERO,.328)
	for j in 17:
		var a := j*TAU/17.
		var dir := Vector3(cos(a),0,sin(a))
		k.bar(dir*.067+Vector3.UP*.175,dir*.198+Vector3.DOWN*(.168+.019*cos(4*a)),.012,"ice",1.58)
	for i in 3:
		k.oval(Vector3(0,.156-.05*i,.085+.014*i),Vector3.ONE*.009,"eye")
	for s in [-1,1]:
		k.bar(Vector3(s*.078,.191,0),Vector3(s*.237,.083,.051),.036,"ice",.47)
		k.bar(Vector3(s*.063,-.134,0),Vector3(s*.095,-.31,.027),.032,"ice",.55)
		k.oval(Vector3(s*.097,.303,-.038),Vector3(.048,.107,.04),"ice")
		for i in 23:
			var a := i*2.39
			k.oval(Vector3(.37*cos(a),i*.052-.72,s*.37*sin(a)),Vector3.ONE*(.004+i*.00042),"eye")
	k.flush()
	glow = _light(subject,Vector3.ZERO,Color("99e3ff"),1.)

func _process(dt: float) -> void:
	if done:
		return
	time = minf(LENGTH,time+dt)
	_shot(time)
	fade.color.a = maxf(1.-smoothstep(.0,.56,time),smoothstep(6.32,LENGTH,time))
	if time>=LENGTH:
		done = true
		run.sound.silence()
		card.show()
		restart.grab_focus()
		_resize.call_deferred()

func _shot(t: float) -> void:
	var u := smoothstep(.71,7.36,t)
	var p := Vector3.ZERO
	var aim := Vector3.ZERO
	match route:
		"exit":
			p = origin+Vector3(.034*sin(9.*t),1.578+.037*sin(13.*t),-1.42+u*10.4)
			aim = origin+Vector3(.2,1.26+u*2.41,3.8+u*11.)
		"car":
			var travel := pow(u,1.63)*15.
			subject.global_position = origin+Vector3.FORWARD*travel
			for tire in subject.get_node("Wheels").get_children():
				tire.rotation.x = travel/.392
			p = origin+Vector3(2.8-2.43*smoothstep(.15,2.34,t),1.41,-3.93+7.61*u)
			if t>=1.94:
				p = subject.global_position+Vector3(.31,1.46,3.47)
			aim = subject.global_position+Vector3(0,.849,-.26)
			glow.light_energy = 4.+.55*cos(21*t)
		"boat":
			subject.global_position = origin+Vector3(-14.73*u,.039*sin(4.1*t),.046*sin(1.7*t))
			subject.rotation.z = .022*sin(3.2*t)
			p = subject.global_position+Vector3(3.34,1.69,1.49-.991*smoothstep(.1,2.1,t))
			aim = subject.global_position+Vector3(-.74,.61,0)
		"well":
			subject.position.y = 1.014+.409*smoothstep(.15,1.6,t)
			for part in lift_parts:
				part.rotation.x = -3.76*t
			if t<1.6:
				p = origin+Vector3(-1.41,1.49+.18*t,1.91)
				aim = origin+Vector3(.17,1.28,0)
			else:
				var rise := smoothstep(1.54,7.1,t)
				p = origin+Vector3(.076*sin(3*t),2.71+rise*17.76,.04)
				aim = p+Vector3(.018,1.,-.172)
				glow.global_position = p+Vector3.UP*1.31
		"soul":
			p = origin+Vector3(.33*sin(t*.71),.35+u*.823,1.74+1.79*u)
			subject.position = origin+Vector3(.149*sin(t*2.),.29+u*2.13,.14+.77*u)
			subject.rotation.y = u*TAU
			subject.scale = Vector3.ONE*(.001+smoothstep(.91,2.87,t)*(1.-smoothstep(5.3,6.53,t)))
			ex.doll.scale = Vector3.ONE*maxf(.001,1.-smoothstep(.14,3.19,t))
			glow.light_energy = 1.07*sin(PI*u)
			aim = origin+Vector3(0,.21+1.77*u,0)
	cam.global_position = p
	cam.look_at(aim)

func _overlay() -> void:
	layer.layer = 72
	add_child(layer)
	layer.add_child(fade)
	fade.color = Color("050708")
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for bottom in [false,true]:
		var bar := ColorRect.new()
		layer.add_child(bar)
		bar.color = Color.BLACK
		bar.anchor_right = 1.
		bar.anchor_top = .904 if bottom else 0.
		bar.anchor_bottom = 1. if bottom else .096
	layer.add_child(card)
	card.theme = run.world.get_node("Controls").overlay.theme
	card.add_theme_constant_override("separation",19)
	for i in 3:
		var line := Label.new()
		line.text = ["Г Л У Х О Й   Д О М     /     Ф И Н А Л",CREDITS[route][0],CREDITS[route][1]][i]
		line.add_theme_font_size_override("font_size",[16,49,21][i])
		line.add_theme_color_override("font_color",Color("dfbe8e") if i!=2 else Color("dedfdb"))
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(line)
	restart = Button.new()
	restart.text = "Новый забег"
	restart.custom_minimum_size = Vector2(278,54)
	restart.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.add_child(restart)
	restart.pressed.connect(_restart)
	card.hide()
	get_viewport().size_changed.connect(_resize)

func _resize() -> void:
	card.reset_size()
	var safe: Rect2 = run.world.get_node("Controls").touch.safe_rect()
	var factor := minf(1.,minf((safe.size.x-38.)/card.size.x,(safe.size.y-38.)/card.size.y))
	card.scale = Vector2.ONE*factor
	card.position = safe.get_center()-card.size*factor*.5

func _restart() -> void:
	if closed:
		return
	closed = true
	get_tree().change_scene_to_file("res://house/HouseRoot.tscn")
