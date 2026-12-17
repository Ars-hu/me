extends "res://house/art/Interior.gd"
const ITEMS := ["hammer","cutter","fuse","master_key","locker","desk_key","lockpick","code","battery","spark","fuel","ignition","motor","wheel","crank","gear","chain","matches","lighter","doll"]
const TITLES := ["Молоток","Кусачки","Предохранитель","Мастер-ключ","Ключ от шкафчика","Ключ стола","Отмычка","Записка","Аккумулятор","Свеча зажигания","Бензин","Ключ машины","Мотор","Штурвал","Рукоять","Шестерня","Цепь","Спички","Зажигалка","Кукла"]

func item(id: String) -> void:
	match id:
		"hammer":
			bar(Vector3(0,-.179,0),Vector3(0,.122,0),.018,"oak",.79)
			for i in 12:
				cylinder(Vector3(0,-.178+i*.01,0),.019,.009,"leather")
			box(Vector3(0,.121,0),Vector3(.09,.048,.045),"steel")
			bar(Vector3(-.043,.121,0),Vector3(-.075,.121,0),.017,"steel",1.3)
			for s in [-1,1]:
				bar(Vector3(.037,.129,s*.014),Vector3(.096,.096,s*.021),.014,"steel",.23)
		"cutter":
			for s in [-1,1]:
				bar(Vector3(s*.056,-.144,0),Vector3(s*.028,-.033,0),.017,"pipe_red")
				bar(Vector3(s*.028,-.042,0),Vector3(-s*.024,.064,0),.012,"steel")
				beam(Vector3(-s*.024,.064,0),Vector3(-s*.008,.103,0),.014,.024,"steel")
			cylinder(Vector3.ZERO,.023,.039,"brass",SIDE)
		"fuse","spark":
			cylinder(Vector3.ZERO,.015,.089,"ivory")
			for i in 11:
				ring(Vector3(0,-.069+i*.004,0),.017,.002,"steel")
			for s in [-1,1]:
				cylinder(Vector3(0,s*.044,0),.019,.012,"brass")
			cylinder(Vector3(0,.062,0),.007,.03,"steel")
			if id=="spark":
				bar(Vector3(.014,-.068,0),Vector3(0,-.082,0),.003,"steel")
		"master_key","desk_key","locker","ignition":
			var m := "brass" if id=="master_key" else "steel"
			ring(Vector3(0,.063,0),.035,.007,m,SIDE)
			cylinder(Vector3(0,-.016,0),.008,.109,m)
			for i in 3:
				box(Vector3(.012,-.066+i*.014,0),Vector3(.037-i*.006,.009,.012),m)
			if id=="ignition":
				box(Vector3(0,.044,0),Vector3(.066,.06,.021),"rubber")
				oval(Vector3(0,.046,.013),Vector3(.019,.011,.003),"steel")
			else:
				for s in [-1,1]:
					ring(Vector3(s*.024,.077,0),.016,.004,m,SIDE)
				cylinder(Vector3.ZERO,.013,.016,"pipe_red" if id=="desk_key" else "gold")
		"lockpick":
			bar(Vector3(0,-.091,0),Vector3.ZERO,.012,"rubber")
			bar(Vector3.ZERO,Vector3(.009,.096,0),.003,"steel")
			bar(Vector3(.009,.096,0),Vector3(.021,.11,0),.003,"steel")
		"code":
			box(Vector3.ZERO,Vector3(.159,.211,.005),"page")
			for i in 9:
				box(Vector3(-.011,.087-i*.019,.004),Vector3(.112+.017*cos(i),.002,.002),"walnut")
			label("17 / 04",Vector3(0,-.062,.006),.00046,Color.BLACK)
		"battery":
			box(Vector3.ZERO,Vector3(.32,.204,.196),"rubber")
			box(Vector3(0,.102,0),Vector3(.337,.023,.211),"ebony")
			for s in [-1,1]:
				cylinder(Vector3(s*.123,.124,.05),.022,.032,"pipe_red" if s>0 else "steel")
				bar(Vector3(s*.087,.108,0),Vector3(s*.087,.193,0),.008,"rubber")
			bar(Vector3(-.087,.193,0),Vector3(.087,.193,0),.012,"rubber")
			box(Vector3(0,.006,.099),Vector3(.251,.116,.005),"linen")
			label("− 12V +",Vector3(0,.006,.104),.00068,Color.BLACK)
		"fuel":
			box(Vector3.ZERO,Vector3(.311,.379,.158),"pipe_red")
			for s in [-1,1]:
				cylinder(Vector3(s*.151,0,0),.079,.382,"pipe_red")
				beam(Vector3(-.115,.115*s,.08),Vector3(.115,-.115*s,.08),.018,.012,"rust")
				bar(Vector3(.084*s,.192,0),Vector3(.084*s,.267,0),.021,"pipe_red")
			bar(Vector3(-.09,.267,0),Vector3(.09,.267,0),.021,"pipe_red")
			cylinder(Vector3(-.164,.211,0),.046,.048,"soot",Vector3(0,0,.24))
		"motor":
			engine(Vector3(0,-.14,0))
		"wheel","gear":
			ring(Vector3.ZERO,.172,.024,"oak" if id=="wheel" else "steel",SIDE)
			cylinder(Vector3.ZERO,.046,.065,"brass",SIDE)
			for i in 8:
				bar(Vector3.ZERO,Vector3(sin(i*PI/4)*.169,cos(i*PI/4)*.169,0),.012,"steel")
			if id=="gear":
				for i in 24:
					box(Vector3(sin(i*PI/12)*.198,cos(i*PI/12)*.198,0),Vector3(.027,.043,.039),"rust",Vector3(0,0,-i*PI/12))
		"crank":
			bar(Vector3(-.074,-.105,0),Vector3(.074,.105,0),.017,"rust")
			for s in [-1,1]:
				bar(Vector3(s*.074,s*.105,0),Vector3(s*.074,s*.105,s*.108),.022,"oak" if s>0 else "steel")
		"chain":
			for i in 16:
				ring(Vector3(.119*sin(i*PI/8),.118*cos(i*PI/8),0),.028,.006,"steel",Vector3(PI/2 if i%2 else 0,0,-i*PI/8))
		"matches":
			box(Vector3.ZERO,Vector3(.084,.137,.036),"red")
			box(Vector3(0,.013,.019),Vector3(.059,.073,.003),"page")
			for i in 7:
				bar(Vector3((i-3)*.009,.061,0),Vector3((i-3)*.009,.101,0),.003,"oak")
				oval(Vector3((i-3)*.009,.104,0),Vector3(.004,.008,.004),"blood")
		"lighter":
			box(Vector3.ZERO,Vector3(.054,.092,.026),"brass")
			cylinder(Vector3(.013,.052,0),.013,.028,"steel",SIDE)
			box(Vector3(-.012,.055,0),Vector3(.024,.022,.023),"steel")
			box(Vector3(.051,.042,0),Vector3(.053,.033,.026),"brass",Vector3(0,0,-.49))
		"doll":
			doll()

func doll() -> void:
	oval(Vector3(0,.148,-.016),Vector3(.115,.131,.104),"ebony")
	oval(Vector3(0,.139,.029),Vector3(.107,.114,.092),"ivory")
	cylinder(Vector3(0,-.04,0),.131,.217,"red",Vector3.ZERO,.41)
	ring(Vector3(0,-.14,0),.13,.011,"linen")
	ring(Vector3(0,.044,0),.064,.016,"ivory")
	for i in 3:
		oval(Vector3(0,.013-i*.042,.074+i*.013),Vector3.ONE*.008,"brass")
	for s in [-1,1]:
		oval(Vector3(.095*s,.019,0),Vector3(.042,.05,.05),"red")
		bar(Vector3(.094*s,.024,0),Vector3(.159*s,-.104,.044),.025,"porcelain",.76)
		oval(Vector3(.158*s,-.113,.047),Vector3(.019,.029,.021),"porcelain")
		bar(Vector3(.057*s,-.094,0),Vector3(.072*s,-.253,.037),.031,"ivory")
		oval(Vector3(.072*s,-.25,.056),Vector3(.039,.035,.067),"leather")
		oval(Vector3(.041*s,.15,.111),Vector3(.023,.026,.014),"black")
		if s<0:
			oval(Vector3(.041*s,.151,.121),Vector3(.013,.016,.009),"glass")
			oval(Vector3(.041*s,.154,.129),Vector3.ONE*.004,"eye")
		for i in 5:
			oval(Vector3(s*(.087+.021*sin(i)),.228-i*.042,.053),Vector3(.024,.055,.021),"walnut")
	for i in 7:
		oval(Vector3((i-3)*.026,.226,.083),Vector3(.025,.037,.026),"walnut",Vector3(0,0,-.25))
	oval(Vector3(0,.101,.116),Vector3(.019,.006,.005),"blood")
	bar(Vector3(.043,.129,.114),Vector3(.061,.108,.107),.003,"soot")
	bar(Vector3(.061,.108,.107),Vector3(.058,.079,.087),.003,"soot")

func pursuer() -> void:
	# The Listener. A mourning veil, sutured sockets and a split ceramic jaw.
	for s in [-1,1]:
		var leg := Node3D.new()
		leg.name = "LegLeft" if s<0 else "LegRight"
		leg.position = Vector3(s*.125,.85,0)
		root.add_child(leg)
		var lower := Parts.new(leg)
		lower.bar(Vector3(.017*s,-.71,.012),Vector3(-.014*s,.012,0),.057,"skin",1.44)
		lower.oval(Vector3(.018*s,-.762,.07),Vector3(.095,.086,.173),"ebony")
		lower.flush()
	cylinder(Vector3(0,.689,0),.392,.912,"black",Vector3.ZERO,.48)
	for i in 31:
		var theta := TAU*i/31
		var d := Vector3(cos(theta),0,sin(theta))
		bar(d*.374+Vector3.UP*(.121+.133*abs(sin(i*6.37))),d*.159+Vector3.UP*1.168,.047,"leather" if i%6==0 else "black",.43)
	oval(Vector3(0,1.305,-.021),Vector3(.261,.417,.178),"black",Vector3(.23,0,0))
	for h in [1.01,1.063,1.102]:
		ring(Vector3(0,h,-.052),.192,.018,"leather")
	for i in 6:
		oval(Vector3(.006,1.143+i*.074,.131+i*.011),Vector3.ONE*.015,"brass")
	for s in [-1,1]:
		var shoulder := Vector3(s*.242,1.543,.042)
		var elbow := Vector3(s*.368,1.124,.005)
		var hand := Vector3(s*.461,.821,.302)
		var arm := Node3D.new()
		arm.name = "ArmLeft" if s<0 else "ArmRight"
		arm.position = shoulder
		root.add_child(arm)
		var limb := Parts.new(arm)
		limb.at(-shoulder)
		limb.oval(shoulder,Vector3(.136,.148,.154),"leather")
		limb.bar(shoulder,elbow,.121,"black",.65)
		limb.oval(elbow,Vector3.ONE*.073,"cloth")
		limb.bar(elbow,hand,.067,"skin",.52)
		for j in 5:
			limb.bar(elbow+Vector3(.017*j-.032,0,.05),hand+Vector3(.008*j-.016,0,.024),.006,"blood")
		limb.oval(hand,Vector3(.059,.098,.047),"skin")
		for i in 5:
			var a := hand+Vector3(s*(i-2)*.025,-.04,.03)
			var b := a+Vector3(.013*s*(i-2),-.127+.013*abs(i-2),.045)
			var c := b+Vector3(-s*.027,-.051,-.017)
			limb.bar(a,b,.016,"skin",.72)
			limb.bar(b,c,.012,"bone",.74)
			limb.bar(c,c+Vector3(-s*.019,-.02,-.026),.009,"soot",.034)
		limb.flush()
		beam(Vector3(0,1.403,.193),shoulder+Vector3(0,.076,.113),.041,.051,"linen")
	bar(Vector3(0,1.486,.06),Vector3(0,1.802,.252),.095,"skin",.73)
	var skull := Node3D.new()
	skull.name = "Skull"
	skull.transform = frame*Transform3D(Basis.from_euler(Vector3(.086,.042,-.13)),Vector3(0,1.854,.226))
	root.add_child(skull)
	var f = Parts.new(skull)
	f.oval(Vector3(0,.018,-.033),Vector3(.173,.21,.189),"ebony")
	f.oval(Vector3(0,.003,.03),Vector3(.137,.186,.126),"skin")
	f.oval(Vector3(0,-.107,.046),Vector3(.105,.142,.094),"bone")
	f.oval(Vector3(0,-.121,.131),Vector3(.082,.102,.049),"black")
	f.oval(Vector3(0,-.009,.154),Vector3(.024,.058,.032),"bone",Vector3(-.312,0,0))
	for s in [-1,1]:
		f.oval(Vector3(s*.066,.041,.134),Vector3(.061,.041,.024),"black",Vector3(0,0,-s*.235))
		f.oval(Vector3(s*.063,.041,.157),Vector3(.029,.013,.007),"eye")
		f.oval(Vector3(s*.089,-.026,.113),Vector3(.047,.04,.027),"skin")
		for i in 5:
			var x: float = s*(.024+i*.018)
			f.bar(Vector3(x,.071,.15),Vector3(x+.009*s,.015,.164),.004,"leather")
			f.bar(Vector3(x,-.045,.154),Vector3(x*.92,-.081-i*.015,.138),.003,"blood")
		for j in 16:
			var a := Vector3(s*(.057+j*.006),.196-j*.006,.126-j*.011)
			var b := Vector3(s*(.144+.019*sin(j)),.036,.105-j*.013)
			f.bar(a,b,.013,"ebony")
			f.bar(b,Vector3(s*(.163+.056*sin(j)),rng.randf_range(-.624,-.214),.152-.013*j),.014,"black",.08)
	for j in 11:
		var x := (j-5)*.012
		f.bar(Vector3(x,-.045-.024*abs(j-5)/5.,.168),Vector3(x,-.084+.009*sin(j*4.),.179),.007,"ivory",.34)
		f.bar(Vector3(x,-.193+.016*abs(j-5)/5.,.156),Vector3(x,-.158+.012*sin(j),.177),.007,"ivory",.29)
	f.marker("eyes",Vector3(0,0,.59),"face_camera")
	f.flush(32.)

func engine(p: Vector3) -> void:
	box(p+Vector3.UP*.174,Vector3(.49,.298,.387),"steel")
	for i in 7:
		box(p+Vector3.UP*(.047+i*.042),Vector3(.535,.017,.427),"soot")
	for s in [-1,1]:
		cylinder(p+Vector3(s*.137,.314,0),.104,.202,"steel",Vector3(0,0,-s*.39))
		cable(p+Vector3(s*.19,.39,0),p+Vector3(0,.291,.229),-.117,.017,"pipe_red")
	cylinder(p+Vector3(0,.181,.22),.116,.079,"rust",SIDE)
	ring(p+Vector3(0,.181,.267),.087,.013,"steel",SIDE)

func tire(p: Vector3) -> void:
	ring(p,.281,.111,"rubber",LONG)
	cylinder(p,.218,.193,"steel",LONG)
	for s in [-1,1]:
		cylinder(p+Vector3(s*.103,0,0),.174,.038,"soot",LONG)
		oval(p+Vector3(s*.127,0,0),Vector3(.05,.101,.101),"steel")
		for i in 8:
			var a := TAU*i/8.
			bar(p+Vector3(s*.123,0,0),p+Vector3(s*.12,sin(a)*.176,cos(a)*.176),.013,"steel")
	for i in 32:
		var a := TAU*i/32
		box(p+Vector3(0,cos(a)*.384,sin(a)*.384),Vector3(.141,.018,.042),"rubber",Vector3(a,0,0))

func car() -> void:
	var wheels := Node3D.new()
	wheels.name = "Wheels"
	root.add_child(wheels)
	solid(Vector3(0,.41,0),Vector3(1.81,.76,4.264))
	solid(Vector3(0,1.08,-.17),Vector3(1.65,.762,1.99))
	box(Vector3(0,.546,0),Vector3(1.867,.352,4.287),"car")
	box(Vector3(0,.788,0),Vector3(1.642,.161,4.105),"car")
	box(Vector3(0,1.474,-.17),Vector3(1.614,.12,1.917),"car")
	oval(Vector3(0,1.501,-.17),Vector3(.813,.117,1.053),"car")
	for s in [-1,1]:
		var x: float = .911*s
		for z in [-1.368,1.358]:
			var axle := Marker3D.new()
			axle.position = Vector3(x,.391,z)
			wheels.add_child(axle)
			var rim = get_script().new(axle)
			rim.local_uv = true
			rim.tire(Vector3.ZERO)
			rim.flush(26.)
			oval(Vector3(x*.899,.813,z),Vector3(.236,.192,.753),"car")
			ring(Vector3(x,.435,z),.427,.027,"steel",LONG)
		for f in [-1,1]:
			var p := Vector3(.791*s,1.451,-.17+.906*f)
			bar(p,Vector3(.908*s,.864,-.17+1.303*f),.059,"car")
			oval(Vector3(.721*s,.702,2.073*f),Vector3(.231,.231,.158),"car")
			cylinder(Vector3(.713*s,.758,2.202*f),.139,.067,"steel",SIDE)
			oval(Vector3(.713*s,.758,2.242*f),Vector3(.112,.111,.047),"ivory" if f>0 else "pipe_red")
		box(Vector3(.9*s,1.161,-.171),Vector3(.066,.622,.073),"steel")
		bar(Vector3(.98*s,.48,-2.047),Vector3(.98*s,.48,2.047),.03,"steel")
		for j in 2:
			var z := .844-j*1.024
			var offset := Vector3(0,.0,-.485)
			var q = joint("Дверь машины",Vector3(.961*s,.741,z),Vector3(.071,.621,.984),offset,Vector3(0,-s*1.135,0))
			if j==0 and s==1:
				q.root.name = "Driver"
				q.root.title = "Водительская дверь"
			q.box(offset,Vector3(.074,.531,.991),"car")
			q.box(Vector3(0,.479,-.491),Vector3(.029,.423,.872),"glass")
			for e in [0,-.976]:
				q.cylinder(Vector3(0,.466,e),.023,.455,"steel")
			q.bar(Vector3(s*.066,.133,-.877),Vector3(s*.066,.133,-.701),.023,"steel")
			q.flush()
		oval(Vector3(x,.93,-.31),Vector3(.164,.126,.184),"rubber")
		oval(Vector3(s*.467,.96,-.407),Vector3(.338,.424,.134),"leather")
		cylinder(Vector3(s*.946,.784,-1.794),.109,.061,"steel",LONG)
		box(Vector3(0,.411,s*2.166),Vector3(2.044,.138,.134),"steel")
		box(Vector3(0,1.179,-.17+s*1.104),Vector3(1.614,.657,.041),"glass",Vector3(-s*.635,0,0))
	for i in 13:
		box(Vector3((i-6)*.065,.719,2.152),Vector3(.029,.321,.084),"steel")
	box(Vector3(0,.387,2.245),Vector3(.613,.157,.028),"ivory")
	label("К 07  13",Vector3(0,.387,2.267),.00155,Color.BLACK)
	engine(Vector3(0,.55,1.53))
	ring(Vector3(.482,1.148,.568),.182,.022,"ebony",SIDE)
	for i in 3:
		bar(Vector3(.482,1.148,.568),Vector3(.482+.169*cos(i*TAU/3),1.148+.169*sin(i*TAU/3),.568),.016,"steel")
	bar(Vector3(.482,1.148,.568),Vector3(.482,1.043,.858),.037,"steel")
	var trunk := marker("trunk",Vector3(0,.937,-1.58),"loot")
	for f in [-1,1]:
		var offset := Vector3(0,0,.531*f)
		var q = joint("Капот" if f>0 else "Багажник",Vector3(0,1.023,1.04*f),Vector3(1.427,.069,1.049),offset,Vector3(-f*1.31,0,0))
		if f>0:
			q.root.name = "Hood"
		if f<0:
			trunk.set_meta("guards",[q.root])
		q.box(offset,Vector3(1.431,.079,1.068),"car")
		q.box(offset+Vector3.UP*.045,Vector3(.064,.021,1.065),"steel")
		for i in 8:
			q.box(Vector3(.366,.043,(.15+i*.045)*f),Vector3(.338,.026,.02),"soot")
		q.flush()
	marker("car",Vector3(.8,1.099,1.28),"endpoints")
	marker("exhaust",Vector3(-.521,.288,-2.37),"smoke_ports")

func boat() -> void:
	# Curved chine and narrowing bow follow a shared sequence of cross-sections.
	for i in 26:
		var t := i/25.
		var z := -1.984+t*4.
		var half := .824*(1.-pow(t,4)*.956)
		var lift := .32*pow(t,3)
		box(Vector3(0,.16+lift,z),Vector3(half*1.69,.13,.198),"oak")
		for s in [-1,1]:
			for j in 5:
				box(Vector3(s*half*(.81+.053*j),.203+lift+.092*j,z),Vector3(.091,.118,.185),"verdigris" if j<4 else "ivory",Vector3(0,0,-s*.249))
			if i>0:
				var u := (i-1)/25.
				bar(Vector3(s*.85*(1.-pow(u,4)*.956),.666+.32*pow(u,3),z-.16),Vector3(s*half*1.033,.666+lift,z),.038,"walnut")
	for z in [-1.24,-.097,.87]:
		box(Vector3(0,.498,z),Vector3(1.46,.079,.378),"oak")
		for s in [-1,1]:
			cylinder(Vector3(s*.609,.323,z),.042,.328,"steel")
	box(Vector3(0,.393,-1.979),Vector3(1.65,.528,.086),"oak")
	box(Vector3(.385,.766,.811),Vector3(.651,.495,.398),"ivory")
	if not root.has_meta("unrepaired"):
		ring(Vector3(.354,1.057,.564),.183,.02,"steel",SIDE)
		for i in 5:
			bar(Vector3(.354,1.057,.564),Vector3(.354+sin(i*TAU/5)*.175,1.057+cos(i*TAU/5)*.175,.564),.014,"steel")
		engine(Vector3(0,.635,-1.992))
	else:
		cylinder(Vector3(.354,1.022,.564),.036,.163,"rust",SIDE)
		box(Vector3(0,.676,-2.015),Vector3(.459,.121,.394),"rust")
	box(Vector3(0,.343,-2.16),Vector3(.222,.93,.144),"steel")
	for j in 3:
		oval(Vector3(.116*sin(j*TAU/3),-.028+.116*cos(j*TAU/3),-2.283),Vector3(.061,.139,.013),"brass",Vector3(0,0,-j*TAU/3))
	for i in 6:
		ring(Vector3(-.635,.678,.076),.271+i*.007,.013,"pipe_red" if i%2==0 else "wax",Vector3(0,0,1.33))
	solid(Vector3(0,.279,-.167),Vector3(1.42,.84,3.713))
	marker("boat",Vector3(.66,.993,-1.489),"endpoints")
	marker("outboard",Vector3(0,.869,-2.27),"smoke_ports")

func winch() -> void:
	for s in [-1,1]:
		box(Vector3(s*.904,1.161,0),Vector3(.153,2.322,.179),"oak")
		for h in [.88,1.65,2.15]:
			box(Vector3(s*.904,h,0),Vector3(.18,.068,.207),"rust")
	box(Vector3(0,2.27,0),Vector3(2.21,.161,.201),"walnut")
	cylinder(Vector3(0,1.928,0),.112,2.174,"oak",LONG)
	for i in 22:
		ring(Vector3((i-11)*.033,1.93,0),.133,.018,"linen",LONG)
	var pail := Node3D.new()
	pail.name = "Pail"
	pail.position = Vector3(.316,1.014,.127)
	root.add_child(pail)
	var b := Parts.new(pail)
	b.bar(Vector3(0,.924,0),Vector3(0,.172,0),.017,"linen")
	b.cylinder(Vector3.ZERO,.18,.366,"steel",Vector3.ZERO,1.27)
	b.ring(Vector3(0,.177,0),.229,.016,"rust")
	b.ring(Vector3(0,.176,0),.226,.012,"steel",SIDE)
	b.flush()
	cylinder(Vector3(-1.097,1.931,0),.216,.066,"rust",LONG)
	for j in 11:
		box(Vector3(-1.1,1.931+.209*cos(j*TAU/14),.209*sin(j*TAU/14)),Vector3(.07,.058,.052),"brass",Vector3(j*TAU/14,0,0))
	marker("well",Vector3(-1.154,1.69,.278),"endpoints")
