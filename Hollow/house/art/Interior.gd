extends "res://house/art/Kit.gd"
const Parts := preload("res://house/art/Kit.gd")
const Joint := preload("res://house/interactive/Joint.gd")
const SIDE := Vector3(PI/2,0,0)
const LONG := Vector3(0,0,PI/2)

func joint(id: String,p: Vector3,d: Vector3,offset: Vector3,turn: Vector3,slide := Vector3.ZERO,lock := ""):
	var j := Joint.new()
	j.name = "MovingPart"
	j.title = id
	j.lock_id = lock
	j.swing = turn
	j.travel = slide
	j.transform = frame*Transform3D(Basis.IDENTITY,p)
	j.collider(offset,d)
	root.add_child(j,true)
	var part := Parts.new(j)
	return part

func foot(x: float,z: float,h: float,m: String) -> void:
	cylinder(Vector3(x,.5*h,z),.052,h,m,Vector3.ZERO,1.43)
	for y in [.08,h*.7]:
		oval(Vector3(x,y,z),Vector3(.073,.057,.073),m)
		ring(Vector3(x,y+.039,z),.052,.008,"brass")

func chimney() -> void:
	var hearth := "stone"
	solid(Vector3(0,1.32,-.13),Vector3(3.21,2.64,.8))
	box(Vector3(0,1.54,-.205),Vector3(2.84,3.04,.55),hearth)
	box(Vector3(0,.71,.108),Vector3(1.97,1.38,.13),"soot")
	for i in 8:
		for j in 5:
			box(Vector3((j-2.)*.356+(i%2)*.10,.175+i*.139,.178),Vector3(.345,.128,.03),"rubber")
	for s in [-1,1]:
		for i in 6:
			box(Vector3(s*1.226,.19+i*.224,.163),Vector3(.51,.216,.571),hearth,Vector3(0,.009*sin(i),0))
		for y in [.141,1.25]:
			box(Vector3(s*1.21,y,.19),Vector3(.66,.159,.701),hearth)
		cylinder(Vector3(s*1.22,.72,.47),.117,.99,"walnut")
		for y in [.23,.34,1.12,1.21]:
			cylinder(Vector3(s*1.22,y,.47),.151,.066,"gold" if y==.34 else "ebony")
		for i in 7:
			cylinder(Vector3(s*1.22+.108*sin((i-3)*.43),.72,.47+.108*cos((i-3)*.43)),.018,.85,"oak")
	for i in 13:
		var a := (i-6)*.154
		box(Vector3(sin(a)*1.12,.91+.49*cos(a),.318),Vector3(.186,.288,.292),hearth,Vector3(0,0,-a*.59))
	for i in 4:
		box(Vector3(0,1.43+i*.072,.173),Vector3(3.1+i*.122,.077,.83+i*.059),"ebony" if i%2==0 else "walnut")
	box(Vector3(0,.061,.425),Vector3(3.29,.128,1.31),"stone")
	for i in 31:
		oval(Vector3(rng.randf_range(-.74,.74),.17,rng.randf_range(.27,.79)),Vector3(.094,.057,.081),"ember" if i%4==0 else "soot")
	for i in 6:
		var p := Vector3((i-2.5)*.216,.256,.72)
		bar(p,p+Vector3((2.5-i)*.098,.298,.25-.6),.089,"walnut")
		bar(p,p+Vector3(0,.014,.025),.067,"oak")
	for x in [-.79,.79]:
		cylinder(Vector3(x,.345,.9),.037,.51,"soot")
		oval(Vector3(x,.62,.9),Vector3.ONE*.064,"brass")
	for y in [.225,.431]:
		bar(Vector3(-.8,y,.897),Vector3(.8,y,.897),.022,"soot")
	for i in 15:
		cylinder(Vector3((i-7)*.10,.321,.892),.013,.217,"soot")
	for x in [-1.23,1.23]:
		candle(Vector3(x,1.693,.25))
		candle(Vector3(x*.85,1.693,.32))
	for i in 8:
		bar(Vector3(1.75+i%3*.195,.137+floori(i/3.)*.186,.088),Vector3(1.75+i%3*.195,.137+floori(i/3.)*.186,.61),.093,"oak")
	bar(Vector3(-1.73,0,.7),Vector3(-1.91,1.14,.28),.018,"steel")
	ring(Vector3(-1.921,1.2,.27),.068,.011,"steel",SIDE)
	marker("hearth",Vector3(0,.51,.73),"endpoints")

func candle(p: Vector3) -> void:
	cylinder(p+Vector3.UP*.021,.079,.04,"brass")
	cylinder(p+Vector3.UP*.141,.041,.251,"wax")
	oval(p+Vector3.UP*.307,Vector3(.019,.059,.02),"flame")

func chair(easy := false,rock := false) -> void:
	var w := .4 if easy else .245
	var cover := "leather" if easy else "walnut"
	for s in [-1,1]:
		for f in [-1,1]:
			foot(s*w,f*w*.87,.43,"ebony")
		if rock:
			for i in 10:
				var z := (i-5)*.115
				beam(Vector3(s*w,.041+z*z*.47,z),Vector3(s*w,.041+pow(z+.115,2)*.47,z+.115),.067,.064,"oak")
		bar(Vector3(s*w,.39,-w),Vector3(s*w,1.18,-w-.13),.04,"walnut")
		if easy or rock:
			cylinder(Vector3(s*w,.59,w*.85),.044,.42,"walnut")
			oval(Vector3(s*w,.76,0),Vector3(.128 if easy else .051,.108 if easy else .04,w+.13),cover)
	box(Vector3(0,.428,0),Vector3(w*2+.047,.086,w*2),"walnut")
	if easy:
		oval(Vector3(0,.549,0),Vector3(.472,.158,.487),cover)
		oval(Vector3(0,.914,-.404),Vector3(.52,.61,.161),cover,Vector3(-.16,0,0))
		for i in 4:
			for j in 3:
				oval(Vector3((j-1)*.208,.829+i*.141,-.25-.021*i),Vector3.ONE*.025,"brass")
		for s in [-1,1]:
			oval(Vector3(s*.416,1.111,-.30),Vector3(.106,.35,.203),cover)
			for i in 10:
				oval(Vector3(s*.41,.759,.518-i*.102),Vector3.ONE*.017,"brass")
	else:
		for i in 5:
			bar(Vector3((i-2)*.08,.48,-w),Vector3((i-2)*.092,1.105,-w-.11),.014,"oak")
		box(Vector3(0,1.118,-w-.109),Vector3(.57,.154,.074),"walnut")
	solid(Vector3(0,.579,0),Vector3(w*2.08,1.136,w*1.97))

func table(w := 2.4,d := 1.15,desk := false) -> void:
	for x in [-1,1]:
		for z in [-1,1]:
			var p := Vector3(x*(w/2-.157),.492,z*(d/2-.141))
			foot(p.x,p.z,.984,"walnut")
			solid(p,Vector3(.145,.988,.145))
	box(Vector3(0,1.03,0),Vector3(w,.101,d),"oak")
	box(Vector3(0,.977,0),Vector3(w-.043,.039,d-.055),"walnut")
	solid(Vector3(0,1.017,0),Vector3(w,.13,d))
	if desk:
		for s in [-1,1]:
			var x: float = s*(w/2-.48)
			box(Vector3(x,.52,-.126),Vector3(.685,.86,d-.37),"ebony")
			solid(Vector3(x,.52,-.126),Vector3(.685,.86,d-.37))
			for j in 2:
				drawer(x,.342+j*.384,d*.5,.663,.348,"desk_key" if j==0 and s==1 else "")
		box(Vector3(0,1.089,0),Vector3(1.19,.018,.749),"leather")
		book(Vector3(-.14,1.131,.135),.29,.044,.229,"green")
		lamp(Vector3(-.884,1.082,-.21),.457,"shade")
		cylinder(Vector3(.354,1.181,.19),.061,.193,"brass")
		for i in 3:
			bar(Vector3(.35,1.22,.19),Vector3(.29+i*.083,1.439,.173),.008,"ebony")
	else:
		marker("under_table",Vector3(0,.35,0),"hide_spots")
		for s in [-1,1]:
			for i in 4:
				var x := (i-1.5)*w*.222
				plate(Vector3(x,1.093,s*d*.322))
				bar(Vector3(x+.23,1.095,s*d*.32-.105),Vector3(x+.23,1.095,s*d*.32+.105),.011,"steel")
		candle(Vector3(0,1.086,0))

func plate(p: Vector3) -> void:
	cylinder(p,.144,.021,"ivory",Vector3.ZERO,1.28)
	ring(p+Vector3.UP*.017,.171,.006,"brass")

func lamp(p: Vector3,h: float,m := "wax") -> void:
	cylinder(p+Vector3.UP*.03,.173,.06,"brass",Vector3.ZERO,.71)
	cylinder(p+Vector3.UP*h*.5,.019,h,"brass")
	oval(p+Vector3.UP*h*.71,Vector3(.061,.154,.061),"brass")
	cylinder(p+Vector3.UP*h,.287,.298,m,Vector3.ZERO,.58)
	ring(p+Vector3.UP*(h-.147),.287,.014,"gold")
	ring(p+Vector3.UP*(h+.147),.17,.011,"brass")
	oval(p+Vector3.UP*(h+.19),Vector3.ONE*.046,"brass")

func drawer(x: float,y: float,z: float,w: float,h: float,lock := "") -> void:
	var q = joint("Ящик",Vector3(x,y,z),Vector3(w,h,.074),Vector3.ZERO,Vector3.ZERO,Vector3(0,0,.43),lock)
	q.box(Vector3.ZERO,Vector3(w,h,.071),"oak")
	q.box(Vector3(0,0,.043),Vector3(w-.084,h-.061,.028),"walnut")
	q.box(Vector3(0,-h*.46,-.244),Vector3(w,.037,.493),"ebony")
	for s in [-1,1]:
		q.box(Vector3(s*(w/2-.017),0,-.254),Vector3(.034,h,.51),"oak")
		q.oval(Vector3(s*.086,.027,.077),Vector3(.024,.024,.044),"brass")
	q.bar(Vector3(-.094,.027,.114),Vector3(.094,.027,.114),.017,"brass")
	if lock!="":
		q.oval(Vector3(0,-.043,.061),Vector3(.044,.045,.013),"gold")
		q.oval(Vector3(0,-.043,.078),Vector3(.011,.024,.009),"black")
	q.marker("drawer",Vector3(0,-.012,-.19),"loot").set_meta("guards",[q.root])
	q.flush(13.)

func dresser(w := 1.49,count := 3) -> void:
	var h := count*.271+.204
	box(Vector3(0,h*.5,-.28),Vector3(w,h,.069),"ebony")
	for s in [-1,1]:
		box(Vector3(s*(w*.5-.041),h*.5,0),Vector3(.081,h,.64),"walnut")
		for j in [-1,1]:
			oval(Vector3(s*(w*.5-.118),.084,j*.231),Vector3(.081,.088,.082),"walnut")
	for y in [.144,h]:
		box(Vector3(0,y,0),Vector3(w+.088,.086,.693),"oak")
	solid(Vector3(0,h*.5,-.032),Vector3(w,h,.537))
	for i in count:
		drawer(0,.321+i*.271,.319,w-.182,.25)

func cabinet(kind := "closet") -> void:
	var closet := kind=="closet"
	var fridge := kind=="fridge"
	var safe := kind=="safe"
	var w := 1.62 if closet else .93
	var h := .96 if safe else 2.239
	var d := 1.14 if closet else .77
	var m := "walnut" if closet else ("ivory" if fridge else "verdigris")
	for s in [-1,1]:
		block(Vector3(s*(w*.5-.042),h*.5,0),Vector3(.082,h,d),m)
		box(Vector3(0,h*.5+s*(h*.5-.049),0),Vector3(w+.08,.098,d+.07),m)
	block(Vector3(0,h*.5,-d*.5),Vector3(w,h,.065),m)
	var cache: Marker3D
	if closet:
		bar(Vector3(-.721,1.987,0),Vector3(.721,1.987,0),.02,"brass")
		for i in 5:
			ring(Vector3(i*.15-.36,1.92,-.008),.086,.008,"brass",SIDE)
			oval(Vector3(i*.156-.36,1.56,-.303),Vector3(.129,.372,.154),"green" if i%2==1 else "linen")
		marker("closet",Vector3(0,.54,0),"hide_spots")
		cache = marker(kind,Vector3(-.297,.214,.218),"loot")
	else:
		for i in 3:
			box(Vector3(0,h*(i+1)*.235,0),Vector3(w-.07,.035,d-.04),m)
		cache = marker(kind,Vector3(0,h*.574,.167),"loot")
	for i in (2 if closet else 1):
		var s := 1 if i==0 else -1
		var b := w*.5 if closet else w
		var off := Vector3(s*b*.5,0,0)
		var q = joint({"safe":"Сейф","closet":"Шкаф","fridge":"Холодильник","locker":"Шкафчик"}.get(kind,kind),Vector3(-s*w*.5,h*.5,d*.5),Vector3(b-.01,h-.12,.071),off,Vector3(0,-s*1.755,0),Vector3.ZERO,"code" if safe else ("locker" if kind=="locker" else ""))
		if i==0:
			cache.set_meta("guards",[q.root])
		q.box(off,Vector3(b-.02,h-.115,.071),m)
		if closet:
			q.box(off+Vector3(0,0,.042),Vector3(b-.14,h-.31,.045),"door")
			for y in [-.58,.58]:
				q.box(off+Vector3(0,y,.077),Vector3(b-.26,.642,.03),"oak")
		elif safe:
			q.ring(off+Vector3(0,0,.13),.182,.022,"brass",SIDE)
			for a in 6:
				q.bar(off+Vector3(0,0,.13),off+Vector3(cos(a*PI/3)*.18,sin(a*PI/3)*.18,.13),.016,"steel")
		else:
			for j in 6:
				q.box(off+Vector3(0,.73-j*.057,.046),Vector3(.46,.018,.018),"soot")
		q.cylinder(Vector3((b-.124)*s,0,.126),.024,.306,"brass")
		for y in [-.133,.133]:
			q.bar(Vector3((b-.124)*s,y,.044),Vector3((b-.124)*s,y,.125),.023,"brass")
		q.flush(18.)

func book(p: Vector3,w: float,h: float,d: float,m: String) -> void:
	box(p,Vector3(w,h,d),m)
	for y in [-.346,.313]:
		for side in [-1,1]:
			box(p+Vector3(0,y*h,side*.505*d),Vector3(w*.83,.011,.008),"gold")

func shelf(content := "books",width := 2.26) -> void:
	var m := "verdigris" if content=="tools" else "walnut"
	solid(Vector3(0,1.12,0),Vector3(width,2.24,.434))
	for s in [-1,1]:
		box(Vector3(s*(width*.5-.04),1.122,0),Vector3(.08,2.244,.501),m)
	if content!="books":
		box(Vector3(0,1.123,-.211),Vector3(width,2.2,.055),m)
	box(Vector3(0,2.251,0),Vector3(width+.12,.127,.582),"oak")
	for j in 6:
		var y := .101+j*.414
		box(Vector3(0,y,0),Vector3(width,.06,.501),m)
		if j==5:
			break
		var x := -width*.5+.113
		while x<width*.5-.195:
			if j==2 and abs(x)<.31:
				x+=.47
				continue
			match content:
				"books","archive":
					var w := rng.randf_range(.045,.126)
					var h := rng.randf_range(.242,.364)
					var color: String = ["red","leather","green","navy","page","ebony"][rng.randi_range(0,5)]
					book(Vector3(x+w*.5,y+.03+h/2,.016),w-.007,h,rng.randf_range(.283,.371),color if content=="books" else "linen")
					x+=w
				"china":
					for n in rng.randi_range(1,5):
						plate(Vector3(x+.117,y+.046+n*.031,.018))
					x+=.396
				"tools":
					box(Vector3(x+.079,y+.158,0),Vector3(.218,.264,.307),"rust")
					cylinder(Vector3(x+.078,y+.31,.051),.043,.06,"steel")
					x+=.272
				_:
					bottle(Vector3(x+.026,y+.03,.07),"jade" if j%2==0 else "glass")
					x+=.193
	marker("shelf",Vector3(0,1.081,.188),"loot")

func bottle(p: Vector3,m: String) -> void:
	cylinder(p+Vector3.UP*.103,.061,.206,m)
	cylinder(p+Vector3.UP*.223,.061,.043,m,Vector3.ZERO,.41)
	cylinder(p+Vector3.UP*.287,.024,.09,m)
	cylinder(p+Vector3.UP*.333,.029,.028,"brass")
	cylinder(p+Vector3.UP*.12,.063,.071,"linen")

func bed(canopy: bool,crib := false) -> void:
	var w := 1.97 if canopy else 1.24
	var h := 2.45 if canopy else 1.28
	for s in [-1,1]:
		for e in [-1,1]:
			var p := Vector3(s*w*.5,h*.5,e*1.121)
			cylinder(p,.048,h,"walnut" if canopy else "steel")
			oval(p+Vector3.UP*(h*.5+.049),Vector3(.082,.116,.082),"gold")
			solid(Vector3(p.x,.48,p.z),Vector3(.098,.96,.098))
		box(Vector3(0,1.103,s*1.121),Vector3(w,.082,.086),"oak")
		if canopy:
			box(Vector3(s*w*.5,2.45,0),Vector3(.137,.157,2.261),"walnut")
			box(Vector3(0,2.45,s*1.13),Vector3(w,.157,.137),"walnut")
			for j in 7:
				oval(Vector3(s*w*.49,1.291,-1.02+j*.059),Vector3(.07,1.159,.062),"red")
		else:
			for j in 10:
				cylinder(Vector3((j-4.5)*w*.089,.862,s*1.121),.013,.48,"steel")
			if crib:
				for j in 19:
					cylinder(Vector3(s*w*.5,.867,(j-9)*.117),.014,.528,"oak")
				box(Vector3(s*w*.5,1.133,0),Vector3(.076,.097,2.28),"oak")
	block(Vector3(0,.998,0),Vector3(w,.134,2.23),"walnut")
	box(Vector3(0,1.115,0),Vector3(w,.145,2.18),"linen")
	for i in 17:
		oval(Vector3((i-8)*w/17.,1.183,.319),Vector3(w*.069,.053+.019*sin(i),.847),"green" if canopy else "linen")
	oval(Vector3(0,1.218,-.74),Vector3(w*.395,.149,.335),"page")
	marker("bed",Vector3(0,.5,0),"hide_spots")

func carpet(w: float,d: float) -> void:
	box(Vector3(0,.009,0),Vector3(w,.018,d),"red")
	box(Vector3(0,.021,0),Vector3(w-.215,.009,d-.216),"second_floor")
	for s in [-1,1]:
		box(Vector3(s*(w/2-.16),.028,0),Vector3(.024,.004,d-.32),"wax")
		box(Vector3(0,.028,s*(d/2-.16)),Vector3(w-.32,.004,.024),"wax")
		for i in 32:
			box(Vector3((i-15.5)*w/32,.012,s*(d/2+.033)),Vector3(.017,.014,.095),"linen")
	for i in 3:
		box(Vector3(0,.029+i*.002,0),Vector3.ONE*0.+Vector3(.97-i*.205,.003,.97-i*.205),"red" if i%2==0 else "wax",Vector3(0,PI/4,0))

func clock() -> void:
	block(Vector3(0,1.068,0),Vector3(.626,2.136,.334),"walnut")
	box(Vector3(0,.921,.179),Vector3(.44,1.19,.052),"soot")
	for h in [.146,1.506,2.221]:
		box(Vector3(0,h,0),Vector3(.815,.126,.487),"oak")
	cylinder(Vector3(0,1.871,.218),.32,.08,"brass",SIDE)
	cylinder(Vector3(0,1.871,.266),.268,.021,"linen",SIDE)
	for i in 12:
		var a := i*TAU/12
		box(Vector3(sin(a)*.231,1.871+cos(a)*.231,.282),Vector3(.021,.048,.009),"black",Vector3(0,0,-a))
	bar(Vector3(0,1.871,.293),Vector3(-.12,1.94,.294),.015,"black")
	bar(Vector3(0,1.871,.294),Vector3(.09,1.69,.294),.011,"black")
	var pivot := Node3D.new()
	pivot.transform = frame*Transform3D(Basis.IDENTITY,Vector3(0,1.42,.235))
	root.add_child(pivot)
	var q = Parts.new(pivot)
	q.bar(Vector3.ZERO,Vector3.DOWN*.865,.013,"brass")
	q.cylinder(Vector3.DOWN*.86,.112,.042,"gold",SIDE)
	q.flush(16.)
	var t := pivot.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	pivot.rotation.z = -.141
	t.tween_property(pivot,"rotation:z",.141,.94)
	t.tween_property(pivot,"rotation:z",-.141,.94)
