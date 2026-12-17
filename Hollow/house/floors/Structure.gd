extends Node3D
const Data := preload("res://house/floors/Plans.gd")
const Kit := preload("res://house/art/Kit.gd")
const Door := preload("res://house/interactive/InteractiveDoor.tscn")
const Joint := preload("res://house/interactive/Joint.gd")
const SHAFT := Vector2(8.,-7.62)
const CORE := 10.37
const RUN := 4.8
@export var level := 1
var plan: Dictionary
var k
var height: float
var hall: Rect2
var house
var rooms := {}
var palette := {}
var portals := []
var fire_door_count := 0

func construct(world) -> void:
	house = world
	height = 2.8 if level<0 else (3.8 if level==4 else 3.4)
	plan = Data.PLAN[level]
	palette = SurfaceLibrary.floor_set(level)
	k = Kit.new(self,palette)
	for id in plan.rooms:
		var r := Data.rect(plan.rooms[id])
		hall = r if not hall.has_area() else hall.merge(r)
		rooms[id] = r
		_floor(r,id)
	_edges()
	_stairs()
	_well()
	if level==4:
		_roof()
	if level==-2:
		_maze()
		k.box(Vector3(hall.get_center().x,-1.36,0),Vector3(24,.18,20),"stone")
	k.flush(42.)

func _subtract(rects: Array,hole: Rect2) -> Array:
	var result := []
	for r in rects:
		if not r.intersects(hole):
			result.append(r)
			continue
		var cut: Rect2 = r.intersection(hole)
		for a in [Rect2(r.position.x,r.position.y,cut.position.x-r.position.x,r.size.y),
			Rect2(cut.end.x,r.position.y,r.end.x-cut.end.x,r.size.y),
			Rect2(cut.position.x,r.position.y,cut.size.x,cut.position.y-r.position.y),
			Rect2(cut.position.x,cut.end.y,cut.size.x,r.end.y-cut.end.y)]:
			if a.has_area():
				result.append(a)
	return result

func _floor(rect: Rect2,id: String) -> void:
	var pieces := [rect]
	if level!=-2:
		for side in [-1,1]:
			pieces = _subtract(pieces,Rect2(side*CORE-.98,-2.4,1.96,4.8))
	pieces = _subtract(pieces,Rect2(SHAFT.x-.94,SHAFT.y-.94,1.88,1.88))
	if id=="dock":
		pieces = _subtract(pieces,Rect2(-12.,-9.86,7.28,2.73))
	var top := "floor"
	if id in ["bath","kitchen","pantry"]:
		top = "tile"
	if id in ["fire","dining"]:
		top = "second_wall"
	for r in pieces:
		var p := Vector3(r.get_center().x,-.106,r.get_center().y)
		var d := Vector3(r.size.x,.212,r.size.y)
		k.solid(p,d)
		k.box(p+Vector3.UP*.016,d-Vector3.UP*.032,top)
		k.box(p-Vector3.UP*.092,Vector3(d.x,.027,d.z),"ceiling" if level>1 else "stone")
		k.occlude(p,d)
	# Fascia over the small offsets of the storey above.
	if level!=4:
		for s in [-1,1]:
			if id==plan.rooms.keys()[0]:
				k.box(Vector3(0,height-.15,s*9.85),Vector3(24,.21,1.36),"ceiling")

func _edges() -> void:
	var ids := rooms.keys()
	for i in ids.size():
		var a: Rect2 = rooms[ids[i]]
		for j in range(i+1,ids.size()):
			var b: Rect2 = rooms[ids[j]]
			var across := is_equal_approx(a.end.y,b.position.y) or is_equal_approx(b.end.y,a.position.y)
			var along := is_equal_approx(a.end.x,b.position.x) or is_equal_approx(b.end.x,a.position.x)
			if not across and not along:
				continue
			var axis := 0 if across else 1
			var lo := maxf(a.position[axis],b.position[axis])
			var hi := minf(a.end[axis],b.end[axis])
			if hi-lo<.1:
				continue
			var slots := []
			for gap in plan.gaps:
				if ids[i] in [gap[0],gap[1]] and ids[j] in [gap[0],gap[1]]:
					slots.append(gap)
			_wall(across,maxf(a.position[1-axis],b.position[1-axis]),lo,hi,slots)
	for z in [hall.position.y,hall.end.y]:
		var cuts := []
		if level==1 and z>0:
			cuts = [["foyer","street",-5.8,"exit"]]
		if level==-1 and z<0:
			cuts = [["garage","tunnel",-.6,"gate"]]
		_wall(true,z,-12.,12.,cuts)
	for x in [-12.,12.]:
		var exits := [["dock","canal",-8.47,"gate"]] if level==-2 and x<0 else []
		_wall(false,x,hall.position.y,hall.end.y,exits)

func _wall(across: bool,fixed: float,lo: float,hi: float,gaps: Array) -> void:
	for g in gaps:
		if g.size()>3 and g[3]=="join":
			return
	var angle := 0. if across else -PI/2
	k.at(Vector3(0,0,fixed) if across else Vector3(fixed,0,0),angle)
	gaps.sort_custom(func(a,b):return a[2]<b[2])
	var cursor := lo
	for gap in gaps:
		var key: String = gap[3] if gap.size()>3 else ""
		var width := .9 if key=="low" else ((2.72 if level==-2 else 3.65) if key=="gate" else 1.15)
		var h := 1.0 if key=="low" else 2.25
		var x: float = gap[2]
		_span(cursor,x-width*.5)
		_span(x-width*.5,x+width*.5,h)
		cursor = x+width*.5
		var point: Vector3 = k.frame*Vector3(x,0,0)
		var data := {"pair":[gap[0],gap[1]],"center":point,"axis":across,"key":key}
		portals.append(data)
		if key=="low":
			k.box(Vector3(x,1.06,0),Vector3(1.1,.12,.32),"rust")
			for s in [-1,1]:
				k.box(Vector3(x+s*.51,.51,0),Vector3(.12,1.02,.29),"steel")
		elif key=="gate":
			_gate(x,width,gap[1])
		else:
			var door := Door.instantiate()
			door.transform = k.frame*Transform3D(Basis.IDENTITY,Vector3(x,0,0))
			door.metal = level<0
			door.grille = level==-2 and (gap[0].begins_with("vault") or gap[1].begins_with("vault"))
			door.lock_id = "hammer" if key=="exit" else key
			door.title = "Главный выход" if key=="exit" else Data.room_name(gap[0])+" / "+Data.room_name(gap[1])
			add_child(door)
			data["door"] = door
			if gap[0]=="fire" or gap[1]=="fire":
				fire_door_count += 1
			if key=="exit":
				door.add_to_group("main_exit")
				k.cable(Vector3(x+.44,1.1,-.2),Vector3(x+1.12,2.58,-.2),.62,.023,"pipe_red")
				k.box(Vector3(x+.88,1.63,-.17),Vector3(.21,.32,.13),"steel")
				var lens = k.marker("Indicator",Vector3(x+.88,1.69,-.245),"indicator")
				var diode := Kit.new(lens)
				diode.oval(Vector3.ZERO,Vector3(.033,.033,.014),"ember")
				diode.flush()
	_span(cursor,hi)
	k.at(Vector3.ZERO)

func _span(lo: float,hi: float,bottom := 0.) -> void:
	if hi-lo<=.001:
		return
	var top := height-.18
	if level==4:
		var v: Vector3 = k.frame*Vector3((lo+hi)*.5,0,0)
		top = maxf(bottom+.06,3.8-absf(v.z)*.22)
	var p := Vector3((lo+hi)/2,(top+bottom)/2,0)
	var d := Vector3(hi-lo,top-bottom,.205)
	k.block(p,d,"wall")
	if d.x>.48:
		k.occlude(p,d)
	if bottom==0.:
		var trim := "walnut" if level>0 else "stone"
		k.box(Vector3(p.x,.099,0),Vector3(d.x,.198,.263),trim)
		k.box(Vector3(p.x,.212,0),Vector3(d.x,.034,.285),trim)
		if level in [1,2,3]:
			k.box(Vector3(p.x,.63,0),Vector3(d.x,.82,.215),"door")
			k.box(Vector3(p.x,1.065,0),Vector3(d.x,.082,.257),"walnut")
			k.box(Vector3(p.x,1.111,0),Vector3(d.x,.012,.261),"brass")
			for i in int(d.x/.61):
				k.box(Vector3(lo+.31+i*.61,.63,0),Vector3(.045,.828,.237),"walnut")
	k.box(Vector3(p.x,top-.074,0),Vector3(d.x,.134,.295),"walnut" if level>0 else "steel")

func _stairs() -> void:
	var sign_z := 1. # Stacked flights leave the arrival landing clear at -Z.
	for s in [-1,1]:
		var x: float = s*CORE
		var material := "oak" if s<0 and level>=1 else ("stone" if s<0 else "steel")
		for side in [-1,1]:
			var edge: float = x+side*1.017
			if level==1 or level<0:
				k.block(Vector3(edge,(height-.2)/2,0),Vector3(.085,height-.2,4.81),"wall")
			else:
				k.solid(Vector3(edge,1.0,0),Vector3(.084,2.,4.8))
				k.box(Vector3(edge,.985,0),Vector3(.11,.091,4.8),material)
				for i in 21:
					var z := -2.37+i*.237
					k.cylinder(Vector3(edge,.48,z),.031,.96,material)
					k.oval(Vector3(edge,.66,z),Vector3(.05,.12,.05),"brass" if i%5==0 else material)
		if level in [4,-2]:
			k.block(Vector3(x,.485,(1. if level==4 else -1.)*2.445),Vector3(1.95,.97,.095),material)
		if level==4:
			continue
		var dz := -sign_z*RUN
		var slope := atan2(height,RUN)
		var length := Vector2(height,RUN).length()
		var angles := Vector3(sign_z*slope,0,0)
		var normal := Basis.from_euler(angles)*Vector3.UP
		var mid := Vector3(x,height*.5,0)
		k.solid(mid-normal*.061,Vector3(1.96,.122,length),angles)
		k.box(mid-normal*.109,Vector3(1.951,.085,length),material,angles)
		var count := 19 if level>0 else 17
		for i in count:
			var v := (i+.5)/count
			var p := Vector3(x,v*height-.048,sign_z*2.4+dz*v)
			k.box(p,Vector3(1.93,.115,RUN/count+.013),material)
			k.box(p+Vector3(0,.049,sign_z*RUN/count*.48),Vector3(1.935,.026,.034),"brass" if level>0 else "rust")
			k.box(p+Vector3(0,-.083,sign_z*RUN/count*.36),Vector3(1.92,.17,.052),material)
		for side in [-1,1]:
			var a := Vector3(x+side*.86,.93,sign_z*2.4)
			var b := Vector3(a.x,.93+height,-sign_z*2.4)
			k.bar(a,b,.046,material)
			for n in 12:
				var p := a.lerp(b,n/11.)
				k.cylinder(p-Vector3.UP*.47,.023,.94,material)
		if level==3 and s>0:
			_hatch(x)
		if level==-1:
			var entry := Door.instantiate()
			entry.position = Vector3(x,0,3.12)
			entry.metal = true
			entry.title = "Винный погреб" if s<0 else "Котельная"
			add_child(entry)
			for edge in [-1,1]:
				k.block(Vector3(x+edge*.81,1.27,3.12),Vector3(.47,2.54,.18),"wall")
			k.block(Vector3(x,2.414,3.12),Vector3(1.16,.33,.18),"wall")
	k.at(Vector3.ZERO)

func _hatch(x: float) -> void:
	var h := Joint.new()
	h.name = "AtticHatch"
	h.title = "Чердачный люк"
	h.position = Vector3(x-.957,height-.05,0)
	h.swing = Vector3(0,0,1.52)
	h.collider(Vector3(.957,0,0),Vector3(1.914,.1,4.76))
	add_child(h)
	h.add_to_group("hatches")
	var v := Kit.new(h)
	for i in 8:
		v.box(Vector3(.12+i*.239,0,0),Vector3(.232,.1,4.76),"oak")
	for z in [-.67,.67]:
		v.box(Vector3(.95,.055,z),Vector3(1.86,.023,.091),"steel")
	v.ring(Vector3(1.7,.091,0),.089,.018,"brass",Vector3(PI/2,0,0))
	v.flush()

func _well() -> void:
	k.at(Vector3(SHAFT.x,0,SHAFT.y))
	for i in 24:
		var a := TAU*i/24.
		var dir := Vector3(sin(a),0,cos(a))
		var low := 2.46 if level==-2 else -.22
		var top := 2.57 if level==4 else height
		k.box(dir*.923+Vector3.UP*(low+top)*.5,Vector3(.255,top-low,.16),"moss",Vector3(0,a,0))
		if level==-2:
			k.box(dir*.88+Vector3.UP*.39,Vector3(.221,.78,.226),"stone",Vector3(0,a,0))
			k.box(dir*.89+Vector3.UP*.811,Vector3(.227,.13,.286),"b2_wall",Vector3(0,a,0))
	for a in [0.,PI/2,PI,PI*1.5]:
		var d := Vector3(sin(a),0,cos(a))
		var high := .865 if level==-2 else 2.35
		k.solid(d*.878+Vector3.UP*high*.5,Vector3(1.92,high,.14),Vector3(0,a,0))
	k.at(Vector3.ZERO)

func _roof() -> void:
	for s in [-1,1]:
		var rot := Vector3(s*.21655,0,0)
		var center := Vector3(0,2.79,4.95*s)
		var basis := Basis.from_euler(rot)
		var roof := [Rect2(-12.2,-5.09,24.4,10.18)]
		if s<0:
			roof = _subtract(roof,Rect2(SHAFT.x-.94,(SHAFT.y-center.z)/cos(rot.x)-.96,1.88,1.92))
		for piece in roof:
			var local := Vector3(piece.get_center().x,0,piece.get_center().y)
			k.block(center+basis*local,Vector3(piece.size.x,.136,piece.size.y),"attic_wall",rot)
		for i in 15:
			var x := i*1.64-11.48
			if s<0 and absf(x-SHAFT.x)<1.:
				continue
			k.box(Vector3(x,2.62,s*4.92),Vector3(.133,.195,10.14),"walnut",rot)
		for z in [2.,5.,8.]:
			if s<0 and z==8.:
				for x in [-2.5,10.5]:
					k.box(Vector3(x,3.52-z*.22,s*z),Vector3(19. if x<0 else 3.,.18,.145),"oak")
			else:
				k.box(Vector3(0,3.52-z*.22,s*z),Vector3(24,.18,.145),"oak")
	k.block(Vector3(0,1.63,-8.924),Vector3(24,1.24,1.35),"oak")

func _maze() -> void:
	# Five longitudinal lanes connected by cross passages. South and north halls complete the loops.
	for x in [-5.325,-1.775,1.775,5.325]:
		for z in [-1.57,1.57]:
			var d := Vector3(1.15,2.61,.76)
			var p := Vector3(x,1.30,z)
			k.block(p,d,"b2_wall")
			k.occlude(p,d)
			for s in [-1,1]:
				k.box(p+Vector3(s*.53,0,.4),Vector3(.127,2.57,.14),"oak")
			k.label("%02d" % int((x+5.33)/3.55+1+(4 if z<0 else 0)),p+Vector3(0,.11,.395),.005)
	for x in [-3.55,0.,3.55]:
		var z := 1.57 if x==0. else -1.57
		k.block(Vector3(x,1.3,z),Vector3(2.42,2.6,.76),"moss")
		for n in 7:
			k.cylinder(Vector3(x-.86+n*.286,1.4,z+.429),.025,1.34,"rust")
		k.box(Vector3(x,1.43,z+.39),Vector3(1.86,1.27,.05),"black")
	for s in [-1,1]:
		var path := [Vector3(s*.1,2.34,3.46),Vector3(7.08*s,2.34,3.46),Vector3(7.08*s,2.34,-5.7)]
		for j in 2:
			var mat := "pipe_red" if s<0 else "pipe_blue"
			k.bar(path[j],path[j+1],.079,mat)
			for i in 11:
				var p: Vector3 = path[j].lerp(path[j+1],i/11.)
				k.cylinder(p+Vector3.UP*.12,.028,.25,"steel")
		k.label("ПРИЧАЛ" if s<0 else "КОЛОДЕЦ",Vector3(7.08*s,2.398,-4.495),.003,Color("d97159") if s<0 else Color("609bd8"))

func _gate(x: float,width: float,id: String) -> void:
	var canal := id=="canal"
	var outward := 1. if canal else -1.
	var h := Joint.new()
	h.name = "Sluice" if canal else "Shutter"
	h.title = "Шлюз" if canal else "Гаражные ворота"
	h.lock_id = "mechanism"
	h.swing = Vector3.ZERO
	h.travel = Vector3.UP*2.35
	h.transform = k.frame*Transform3D(Basis.IDENTITY,Vector3(x,0,0))
	h.collider(Vector3(0,1.02,0),Vector3(width,2.50,.14))
	add_child(h)
	h.add_to_group("gates")
	var gate := Kit.new(h)
	gate.box(Vector3(0,1.02,0),Vector3(width,2.50,.14),"steel")
	for i in range(-2,16):
		gate.box(Vector3(0,.071+i*.14,-.095*outward),Vector3(width-.014,.119,.084),"verdigris")
	for s in [-1,1]:
		var edge: float = s*width*.5
		k.cylinder(Vector3(x+edge,1.12,-.18*outward),.066,2.23,"rust")
		gate.box(Vector3(edge*.71,1.,-.14*outward),Vector3(.1,2.45,.035),"rust")
		for i in 8:
			gate.oval(Vector3(edge*.71,.086+i*.292,-.162*outward),Vector3.ONE*.025,"steel")
	gate.flush()
	k.marker(id,Vector3(x,0,-.37*outward),"endpoints")
	var depth := 15.
	if canal:
		k.pool(Vector3(x,-.217,depth*.5),Vector2(width,depth+.2))
	else:
		k.block(Vector3(x,-.11,-depth*.5),Vector3(width,.22,depth),"stone")
	for side in [-1,1]:
		k.block(Vector3(x+side*(width*.5+.12),.76,outward*depth*.5),Vector3(.24,2.36,depth),"moss")
		k.bar(Vector3(x+side*width*.46,1.7,0),Vector3(x+side*width*.46,1.7,outward*depth),.067,"rust")
	for i in 15:
		var a := PI*i/15.
		var b := PI*(i+1)/15.
		var v := Vector3(cos(a)*width*.5,1.84+sin(a)*.64,0)
		var w := Vector3(cos(b)*width*.5,1.84+sin(b)*.64,0)
		var mid := Vector3(x,0,outward*depth*.5)+(v+w)*.5
		var rot := Vector3(0,0,Vector2(w.x-v.x,w.y-v.y).angle())
		k.box(mid,Vector3(w.distance_to(v)+.032,.126,depth),"stone",rot)
		for j in 6:
			k.box(mid+Vector3(0,-.063,outward*(j*2.5+.25-depth*.5)),Vector3(w.distance_to(v)+.022,.134,.15),"rust",rot)
	k.block(Vector3(x,1.,outward*depth),Vector3(width,3.,.18),"black")

# Running a floor scene directly in the editor opens a walkable preview
# with the other floors in place so the staircases still have landings.
func _ready() -> void:
	if get_tree().current_scene==self:
		_preview.call_deferred()

func _preview() -> void:
	var start := {-2:Vector2(-3.88,-5.6),-1:Vector2(2.62,-8.51),1:Vector2(-8.1,-5.58),2:Vector2(-1.98,-5.04),3:Vector2(-4.31,-5.02),4:Vector2(2.971,-6.47)}
	var face := {-2:.987,-1:2.44,1:0.,2:.23,3:.61,4:.17}
	var packed: PackedScene = load("res://house/HouseRoot.tscn")
	var game := packed.instantiate()
	var p := game.get_node("Player")
	p.position = Vector3(start[level].x,Data.Y[level]+.012,start[level].y)
	p.rotation.y = face[level]
	get_tree().root.add_child(game)
	get_tree().current_scene = game
	queue_free()
