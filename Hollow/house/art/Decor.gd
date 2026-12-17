extends "res://house/models/Models.gd"

func picture(p: Vector3,yaw: float,w := 1.28,h := .963,kind := "portrait") -> void:
	at(p,yaw)
	picture_local(w,h,kind)

func picture_local(w: float,h: float,kind: String) -> void:
	box(Vector3.ZERO,Vector3(w,h,.048),"ebony")
	for i in 3:
		var r := i*.037
		var m := "brass" if i==1 else "walnut"
		for s in [-1,1]:
			box(Vector3(s*(w/2-r),0,.035+i*.006),Vector3(.041,h-2*r+.038,.054),m)
			box(Vector3(0,s*(h/2-r),.035+i*.006),Vector3(w-2*r,.041,.054),m)
	if kind=="mirror":
		box(Vector3(0,0,.045),Vector3(w-.143,h-.135,.031),"glass")
		for i in 7:
			bar(Vector3(.073,.168,.067),Vector3(cos(i*.94)*w*.367,sin(i*.94)*h*.37,.067),.004,"soot")
		return
	if kind=="drawing":
		box(Vector3(0,0,.045),Vector3(w-.146,h-.135,.031),"page")
		for i in 3:
			var x := (i-1)*.178
			var y := .098 if i!=1 else .018
			ring(Vector3(x,y,.069),.055,.006,"blood",SIDE)
			bar(Vector3(x,y-.05,.068),Vector3(x,y-.165,.068),.005,"ebony")
			for s in [-1,1]:
				bar(Vector3(x,y-.16,.068),Vector3(x+s*.052,y-.216,.068),.005,"ebony")
				bar(Vector3(x,y-.085,.068),Vector3(x+s*.075,y-.136,.068),.005,"ebony")
		return
	box(Vector3(0,0,.039),Vector3(w-.126,h-.122,.026),"leather")
	var people := 3 if kind=="family" else 1
	for i in people:
		var x := (i-1)*.228*w if people==3 else 0.
		var y := h*(.112 if i!=1 else -.028)
		var u := minf(w,h)*(.83 if i!=1 else .62)
		oval(Vector3(x,-h*.189,.063),Vector3(u*.235,u*.195,.008),"black")
		oval(Vector3(x,y,.069),Vector3(.154*u,.197*u,.014),"ebony")
		oval(Vector3(x,y-.023*u,.085),Vector3(.108*u,.151*u,.012),"skin")
		oval(Vector3(x,y+.103*u,.096),Vector3(.12*u,.053*u,.008),"black",Vector3(0,0,.204))
		for s in [-1,1]:
			oval(Vector3(x+s*.043*u,y+.013*u,.098),Vector3(.027*u,.013*u,.005),"black")
			oval(Vector3(x+s*.042*u,y+.015*u,.103),Vector3(.006*u,.006*u,.002),"bone")
			beam(Vector3(x+s*.074*u,y-.151*u,.098),Vector3(x,y-.218*u,.098),.041*u,.006,"linen")
		oval(Vector3(x,y-.087*u,.101),Vector3(.04*u,.009*u,.003),"blood")
		for j in 3:
			bar(Vector3(x-.1*u,y+.033*j,.107),Vector3(x+.092*u,y-.083+.021*j,.107),.003,"ebony")

func window(w := 1.7) -> void:
	box(Vector3.ZERO,Vector3(w,1.934,.056),"ebony")
	for i in 4:
		for j in 3:
			box(Vector3((i-1.5)*w*.229,(j-1)*.592,.039),Vector3(w*.213,.56,.028),"glass" if (i+j)%3!=0 else "navy")
	box(Vector3(0,-.974,.076),Vector3(w+.24,.123,.27),"oak")
	bar(Vector3(-w*.74,1.091,.111),Vector3(w*.74,1.091,.111),.023,"brass")
	for s in [-1,1]:
		for i in 9:
			var x: float = s*(w*.342+i*.06)
			ring(Vector3(x,1.056,.111),.051,.009,"brass",SIDE)
			oval(Vector3(x,-.188,.162+.032*cos(i*2.7)),Vector3(.059,1.276,.065),"red" if i%2==0 else "leather")
		bar(Vector3(s*w*.346,-.527,.202),Vector3(s*(w*.342+.45),-.476,.239),.024,"brass")

func crate(w := .83,suit := false) -> void:
	var h := .37 if suit else w*.872
	var m := "leather" if suit else "oak"
	block(Vector3(0,h*.5,0),Vector3(w,h,w*.753),m)
	for s in [-1,1]:
		box(Vector3(s*w*.369,h*.5,0),Vector3(.066,h+.024,w*.782),"rust" if suit else "walnut")
		box(Vector3(0,h-.078,s*w*.382),Vector3(w,.081,.035),"brass" if suit else "ebony")
	if suit:
		bar(Vector3(-.129,h*.52,w*.432),Vector3(.129,h*.52,w*.432),.023,"brass")
	else:
		beam(Vector3(-w*.5,.071,w*.407),Vector3(w*.5,h-.068,w*.407),.074,.039,"walnut")
	marker("crate",Vector3(0,h+.062,0),"loot")

func cooker() -> void:
	block(Vector3(0,.521,0),Vector3(1.34,1.04,.924),"ivory")
	box(Vector3(0,.416,.477),Vector3(1.1,.539,.041),"soot")
	box(Vector3(0,.442,.505),Vector3(.91,.354,.018),"glass")
	bar(Vector3(-.45,.743,.546),Vector3(.45,.743,.546),.027,"steel")
	for i in 5:
		cylinder(Vector3((i-2)*.24,.906,.496),.063,.093,"soot",SIDE)
	for x in [-1,1]:
		for z in [-1,1]:
			cylinder(Vector3(x*.315,1.057,z*.236),.14,.033,"soot")
			ring(Vector3(x*.315,1.078,z*.236),.165,.019,"steel")
	cylinder(Vector3(.313,1.19,-.231),.192,.229,"rust")
	oval(Vector3(.313,1.312,-.231),Vector3(.211,.038,.211),"steel")

func bath(basin := false) -> void:
	var length := .778 if basin else 1.86
	var y := 1.04 if basin else .683
	var m := "steel" if basin else "ivory"
	solid(Vector3(0,y/2,0),Vector3(length+.17,y,.83))
	for s in [-1,1]:
		for f in [-1,1]:
			cylinder(Vector3(length*s*.38,.189,f*.263),.069,.321,"rust")
	if basin:
		box(Vector3(0,.462,0),Vector3(1.,.924,.781),"oak")
	oval(Vector3(0,y-.332,0),Vector3(length*.56,.21,.431),m)
	for i in 32:
		var a := i*TAU/32
		var p := Vector3(length*.501*sin(a),y-.188,.412*cos(a))
		var b := Vector3(length*.501*sin(a+.197),y-.188,.412*cos(a+.197))
		bar(p-Vector3.UP*.206,p+Vector3.UP*.173,.114,m,1.14)
		bar(p+Vector3.UP*.163,b+Vector3.UP*.163,.054,"rust" if i%13==0 else "ivory")
	oval(Vector3(0,y-.132,0),Vector3(length*.45,.042,.333),"water")
	var end := Vector3(length*.39,y+.221,-.254)
	bar(end,end-Vector3.UP*.31,.023,"steel")
	bar(end,end+Vector3(0,0,.23),.022,"steel")
	cylinder(end+Vector3(0,-.036,.227),.028,.084,"brass")

func switchbox() -> void:
	box(Vector3.ZERO,Vector3(.908,1.152,.254),"steel")
	box(Vector3(0,0,.13),Vector3(.803,1.041,.039),"soot")
	for i in 6:
		cable(Vector3((i-2.5)*.117,.431,.184),Vector3(.238-i*.092,-.414,.185+i*.008),.153,.014,"pipe_red" if i%2 else "pipe_blue")
		box(Vector3((i-2.5)*.117,.341,.198),Vector3(.083,.131,.071),"ivory")
	box(Vector3(0,-.03,.22),Vector3(.54,.321,.123),"verdigris")
	var lever := marker("panel",Vector3(0,-.11,.272),"endpoints")
	var handle := Parts.new(lever)
	for s in [-1,1]:
		handle.bar(Vector3(s*.183,0,0),Vector3(s*.183,.247,.2),.021,"brass")
	handle.bar(Vector3(-.223,.247,.2),Vector3(.223,.247,.2),.046,"pipe_red")
	handle.flush()
	label("220 В",Vector3(0,-.47,.276),.0026)

func gramophone() -> void:
	box(Vector3(0,.072,0),Vector3(.551,.144,.492),"walnut")
	cylinder(Vector3(0,.16,.026),.216,.024,"rubber")
	cylinder(Vector3(0,.174,.026),.054,.011,"brass")
	bar(Vector3(.196,.14,-.207),Vector3(.196,.431,-.207),.033,"brass")
	bar(Vector3(.196,.379,-.167),Vector3(.083,.674,-.07),.054,"brass",2.5)
	var p := Vector3(.083,.674,-.07)
	var b := p+Vector3(-.142,.177,.308)
	bar(p,b,.126,"brass",2.47)
	bar(b,b+Vector3(-.006,.007,.012),.293,"walnut")
	for i in 12:
		bar(p,b+Vector3(.26*cos(i*PI/6),.228*sin(i*PI/6),.08*cos(i*PI/6)-.114*sin(i*PI/6)),.008,"gold")

func bike() -> void:
	for s in [-1,1]:
		var p := Vector3(.617*s,.368,0)
		ring(p,.349,.029,"rubber",SIDE)
		ring(p,.313,.012,"steel",SIDE)
		for j in 14:
			bar(p,p+Vector3(.322*cos(j*TAU/14),.322*sin(j*TAU/14),0),.005,"steel")
		bar(p,Vector3(0,.313,0),.025,"rust")
		bar(p,Vector3(.45*s,.874,0),.019,"verdigris")
		bar(Vector3(.45*s,.874,0),Vector3(0,.313,0),.023,"rust")
	bar(Vector3(-.446,.877,0),Vector3(.459,.877,0),.026,"rust")
	oval(Vector3(-.461,.926,0),Vector3(.148,.059,.121),"leather")
	bar(Vector3(.441,.862,0),Vector3(.409,1.201,0),.024,"steel")
	bar(Vector3(.405,1.201,-.287),Vector3(.405,1.201,.287),.024,"steel")
	ring(Vector3(0,.315,0),.107,.018,"rust",SIDE)

func drum() -> void:
	cylinder(Vector3(0,.534,0),.349,1.068,"verdigris")
	for y in [.027,.316,.745,1.053]:
		ring(Vector3(0,y,0),.348,.023,"rust")
	cylinder(Vector3(.214,1.081,0),.052,.049,"steel")
	solid(Vector3(0,.536,0),Vector3(.636,1.071,.636))

func boiler() -> void:
	solid(Vector3(0,1.221,0),Vector3(1.968,2.44,1.99))
	cylinder(Vector3(0,1.227,0),1.031,2.016,"rust")
	oval(Vector3(0,2.216,0),Vector3(1.031,.312,1.031),"steel")
	for h in [.296,.951,2.11]:
		ring(Vector3(0,h,0),1.032,.053,"steel")
		for i in 24:
			oval(Vector3(1.076*sin(i*PI/12),h,1.076*cos(i*PI/12)),Vector3.ONE*.023,"brass")
	for s in [-1,1]:
		var p := Vector3(s*.397,1.722,1.012)
		cylinder(p,.218,.204,"brass",SIDE)
		cylinder(p+Vector3.BACK*.104,.183,.027,"ivory",SIDE)
		bar(p+Vector3.BACK*.126,p+Vector3(.08*s,.106,.131),.012,"black")
		for i in 12:
			var a := i*PI/6
			oval(p+Vector3(.145*sin(a),.145*cos(a),.126),Vector3.ONE*.009,"black")
		cylinder(Vector3(s*.824,1.198,.843),.089,2.3,"steel")
	cylinder(Vector3(0,.644,1.065),.345,.135,"soot",SIDE)
	ring(Vector3(0,.644,1.144),.285,.028,"brass",SIDE)
	for j in 8:
		bar(Vector3(0,.644,1.163),Vector3(.232*sin(j*PI/4),.644+.232*cos(j*PI/4),1.163),.013,"pipe_red")

func chandelier() -> void:
	cylinder(Vector3(0,.617,0),.063,1.11,"brass")
	for i in 8:
		var v := Vector3(sin(i*PI/4),0,cos(i*PI/4))
		bar(Vector3(0,.355,0),v*.522+Vector3.UP*.12,.028,"brass")
		candle(v*.521+Vector3.UP*.117)
	ring(Vector3(0,.122,0),.518,.023,"brass")

func statue(id: String,pos: Vector3,yaw: float,scale := 1.) -> void:
	var origin := Node3D.new()
	origin.name = id.capitalize()
	origin.position = pos
	origin.rotation.y = yaw
	origin.scale = Vector3.ONE*scale
	root.add_child(origin,true)
	var alt := SurfaceLibrary.model(id)
	if alt:
		origin.add_child(alt)
		return
	var model := preload("res://house/models/Models.gd").new(origin)
	if id=="pursuer":
		model.pursuer()
	else:
		model.item(id)
	model.flush()

func medicine_cabinet(mirror: bool) -> void:
	var m := "ivory" if mirror else "walnut"
	for s in [-1,1]:
		box(Vector3(.449*s,0,0),Vector3(.059,.985,.319),m)
		box(Vector3(0,.464*s,0),Vector3(.93,.057,.319),m)
	box(Vector3(0,0,-.139),Vector3(.93,.97,.043),m)
	box(Vector3.ZERO,Vector3(.895,.031,.289),"oak")
	for i in 3:
		var x := -.26+i*.157
		var h := .151+i*.021
		cylinder(Vector3(x,.021+h*.5,0),.057,h,"jade" if mirror else "rust")
		cylinder(Vector3(x,.021+h*.5,0),.058,h*.52,"page")
		cylinder(Vector3(x,.026+h,0),.059,.024,"brass")
	var q = joint("Аптечка" if mirror else "Навесной шкаф",Vector3(-.46,0,.183),Vector3(.92,.966,.072),Vector3(.46,0,0),Vector3(0,-1.84,0))
	q.box(Vector3(.46,0,0),Vector3(.92,.974,.042),m)
	q.box(Vector3(.46,0,.025),Vector3(.813,.858,.022),"glass" if mirror else "door")
	if mirror:
		for i in 6:
			q.bar(Vector3(.624,-.07,.041),Vector3(.46+cos(i)*.391,sin(i)*.406,.041),.003,"soot")
	q.oval(Vector3(.884,-.243,.074),Vector3(.029,.031,.051),"brass")
	q.flush()
	marker("mirror" if mirror else "cupboard",Vector3(0,-.32,.022),"loot").set_meta("guards",[q.root])

func sconce() -> void:
	oval(Vector3.ZERO,Vector3(.084,.209,.041),"brass")
	bar(Vector3(0,-.086,0),Vector3(0,-.01,.247),.017,"brass")
	cylinder(Vector3(0,.033,.247),.041,.097,"brass")
	oval(Vector3(0,.144,.247),Vector3(.051,.094,.051),"flame")
	cylinder(Vector3(0,.178,.247),.151,.213,"wax",Vector3.ZERO,.63)
	for s in [-1,1]:
		ring(Vector3(0,.178+.106*s,.247),.153 if s<0 else .097,.008,"brass")

func bench_vise() -> void:
	cylinder(Vector3(0,.045,0),.152,.09,"verdigris")
	box(Vector3(0,.134,.078),Vector3(.216,.135,.361),"rust")
	for z in [-.034,.145]:
		box(Vector3(0,.226,z),Vector3(.235,.139,.103),"verdigris")
		box(Vector3(0,.282,z),Vector3(.248,.062,.107),"steel")
	cylinder(Vector3(0,.131,.312),.037,.203,"steel",SIDE)
	cylinder(Vector3(0,.131,.401),.012,.374,"brass",Vector3(0,0,.713))
	for s in [-1,1]:
		oval(Vector3(-.122*s,.131+.142*s,.401),Vector3.ONE*.021,"steel")

func jack() -> void:
	solid(Vector3(0,.221,0),Vector3(.58,.448,.33))
	for s in [-1,1]:
		box(Vector3(0,.239+s*.206,0),Vector3(.404,.049,.304),"rust")
		for side in [-1,1]:
			beam(Vector3(0,.239+s*.194,0),Vector3(side*.269,.239,0),.069,.115,"pipe_red")
		cylinder(Vector3(.269*s,.239,0),.048,.159,"brass",SIDE)
	cylinder(Vector3(.073,.239,0),.017,.811,"steel",LONG)
	ring(Vector3(.526,.239,0),.052,.014,"steel",SIDE)
