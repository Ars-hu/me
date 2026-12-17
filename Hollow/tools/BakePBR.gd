extends SceneTree
# Offline texture bakery. All noise layers wrap. Height is in texel units.
const SIZE := 512
const SETS := {
	"attic_wall":["wood","493426","977558",0.86],
	"attic_floor":["wood","362821","75513a",0.72],
	"third_wall":["paper","3a2326","894e46",0.83],
	"third_floor":["parquet","4c2b21","ab744c",0.50],
	"second_wall":["panels","241714","69402b",0.45],
	"second_floor":["carpet","1c2422","45604c",0.94],
	"first_wall":["plaster","71644f","c5b898",0.85],
	"first_floor":["check","25292a","bfb49e",0.35],
	"b1_wall":["brick","48281c","93523d",0.74],
	"b1_floor":["cement","494641","868784",0.51],
	"b2_wall":["stone","293031","63635a",0.69],
	"b2_floor":["slab","252b2a","777e76",0.35],
	"ceiling":["plaster","46433b","857a6d",0.91],
	"door":["panels","301c16","986846",0.50],
	"oak":["wood","4c2b1d","a2754b",0.57],
	"steel":["metal","31393b","798480",0.37],
	"verdigris":["metal","182727","547770",0.52],
	"rust":["metal","552813","bb6a39",0.67],
	"brass":["metal","644228","c2a15c",0.38],
	"cloth":["cloth","625949","bfab8c",0.98],
	"porcelain":["china","ab9984","f4e3c9",0.24],
	"water":["water","0b1517","23403e",0.11],
	"tile":["tile","334538","92a087",0.4],
	"leather":["leather","231512","683f2b",0.49]
}
var fields: Array[PackedByteArray] = []

func _initialize() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 16823
	noise.fractal_octaves = 5
	noise.fractal_gain = 0.58
	for f in [0.008,0.041,0.22,0.65,0.015]:
		noise.frequency = f
		if f == 0.015:
			noise.noise_type = FastNoiseLite.TYPE_CELLULAR
			noise.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
			noise.fractal_octaves = 1
		fields.append(noise.get_seamless_image(SIZE,SIZE,false,false,0.16).get_data())
	var id := 0
	for key in SETS:
		id += 1
		_bake(key,id)
		print("Baked ",key)
	quit()

func _bake(key: String, seed_id: int) -> void:
	var spec: Array = SETS[key]
	var kind: String = spec[0]
	var dark := Color.from_string(spec[1],Color.BLACK)
	var pale := Color.from_string(spec[2],Color.WHITE)
	var base := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var rough := Image.create(SIZE,SIZE,false,Image.FORMAT_L8)
	var normal := Image.create(SIZE,SIZE,false,Image.FORMAT_RGB8)
	var ao := Image.create(SIZE,SIZE,false,Image.FORMAT_L8)
	var heights := PackedFloat32Array()
	heights.resize(SIZE*SIZE)
	var stone := kind in ["brick","stone","slab","check","tile","cement"]
	var lumber := kind in ["wood","parquet","panels"]
	var fabric := kind in ["cloth","carpet","paper"]
	var seams := Vector2(4,4)
	match kind:
		"brick": seams = Vector2(5,12)
		"stone": seams = Vector2(4,7)
		"slab": seams = Vector2(3,4)
		"check","tile": seams = Vector2(6,6)
		"cement": seams = Vector2(2,2)
		"wood": seams = Vector2(9,1)
		"parquet": seams = Vector2(16,3)
		"panels": seams = Vector2(4,2)
	for y in SIZE:
		for x in SIZE:
			var idx := x+y*SIZE
			var sx := (x+137*seed_id)%SIZE
			var sy := (y+73*seed_id)%SIZE
			var i := sx+sy*SIZE
			var cloud := fields[0][i]/255.0
			var mid := fields[1][i]/255.0
			var grain := fields[2][i]/255.0-0.5
			var dust := fields[3][i]/255.0-0.5
			var streak := fields[1][(sx*3)%SIZE+sy*SIZE]/255.0
			var chip := fields[4][(sx+int(mid*9))%SIZE+((sy+int(grain*4)+SIZE)%SIZE)*SIZE]/255.0
			var crack := (1.0-smoothstep(0.012,0.052,chip))*smoothstep(0.24,0.54,mid)
			var wet := smoothstep(0.54,0.75,cloud+0.14*mid+0.08*grain)
			var mold := smoothstep(0.57,0.81,0.51*cloud+0.31*mid+0.18*streak+0.27*grain)
			var value := 0.25+mid*0.41+0.31*cloud+grain*0.30
			var h := 0.8*mid+0.41*grain+0.33*dust
			var r: float = spec[3]+grain*0.24+0.24*(mid-0.5)
			var shade := 1.0
			var uv := Vector2(x,y)/float(SIZE)
			if lumber or stone:
				var p := uv*seams
				if kind == "brick" or kind == "stone":
					p.x += 0.5*(int(p.y)%2)
				if lumber:
					p.y += 0.5*(int(p.x)%2)
				var dx := absf(fposmod(p.x+0.5,1.0)-0.5)*SIZE/seams.x
				var dy := absf(fposmod(p.y+0.5,1.0)-0.5)*SIZE/seams.y
				var distance := minf(dx,dy)+grain*3.1+(mid-0.5)*2.8
				var gap := 1.0-smoothstep(0.5,3.8 if stone else 2.0,distance)
				var variation := fposmod(sin(floor(p.x)*78.233+floor(p.y)*12.9898+seed_id)*43758.54,1.0)
				value += (variation-0.5)*0.43
				shade *= 1.0-gap*0.63
				h += variation*0.52-gap*2.7
				if lumber:
					var veins := sin(uv.x*TAU*81.0+(streak-0.5)*6.0+mid*4.0+cloud*14.0)
					value += veins*0.105+(streak-0.5)*0.51
					h += veins*0.11
					if kind == "panels":
						h += 2.3*smoothstep(6,10,distance)-1.4*smoothstep(13,17,distance)
						shade *= 0.74+smoothstep(4,10,distance)*0.26
				elif kind in ["check","tile"]:
					if kind == "check":
						value = 0.12+value*0.16+0.73*float((int(p.x)+int(p.y))%2)
					h = h*0.36-gap
					r += gap*0.45
				else:
					h += 1.8*mid+0.38*grain
					r -= wet*0.39
				if stone:
					h -= crack*1.0
					shade *= 1.0-0.62*crack
			elif fabric:
				var weave := sin(x*PI*0.5)*cos(y*PI*0.5)
				h = weave*0.20+0.38*grain
				value += weave*0.09
				if kind == "paper":
					var pin := sin(uv.x*TAU*16)
					value += 0.24*signf(pin)+0.085*cos(uv.x*TAU*64)
					shade *= 1.0-0.35*smoothstep(0.61,0.74,cloud+grain*0.2)
				if kind != "cloth":
					var damask := absf(sin(uv.x*TAU*8)+cos(uv.y*TAU*8)+0.35*sin(uv.y*TAU*24))
					value += 0.23*(1.0-smoothstep(0.03,0.18,damask))
			elif kind == "metal":
				var oxide := smoothstep(0.55,0.74,mid*0.4+cloud*0.4+streak*0.2+grain*0.38)
				var scratch := smoothstep(0.73,0.9,streak+grain*0.22)
				h = h*(0.2+oxide)-scratch*0.36
				r += oxide*0.32-scratch*0.21
				value += scratch*0.3-0.35*oxide
				mold = oxide
			elif kind == "water":
				h = mid*0.64+cloud*1.36+grain*0.08
				r = 0.09+0.06*mid
				mold = 0.0
			else:
				var line := crack if kind != "leather" else 1.0-smoothstep(0.005,0.16,chip)
				h = h*(0.093 if kind=="china" else 0.72)-line*0.7
				shade *= 1.0-0.71*line
				r += line*0.31
			var paint := dark.lerp(pale,clampf(value,0.0,1.0))
			var stain := Color("853c19") if kind=="metal" else Color("313426")
			paint = paint.lerp(stain,mold*0.76)
			paint *= shade*(0.88+grain*0.19+dust*0.19+streak*0.19)
			heights[idx] = h
			base.set_pixel(x,y,paint)
			rough.set_pixel(x,y,Color(clampf(r,0.065,1.0),0,0))
	for y in SIZE:
		for x in SIZE:
			var i := y*SIZE+x
			var l := heights[y*SIZE+(x+SIZE-1)%SIZE]
			var rt := heights[y*SIZE+(x+1)%SIZE]
			var up := heights[((y+SIZE-1)%SIZE)*SIZE+x]
			var down := heights[((y+1)%SIZE)*SIZE+x]
			var n := Vector3(l-rt,down-up,2.0).normalized()*0.5+Vector3.ONE*0.5
			var cavity := maxf(0,(l+rt+up+down)*0.25-heights[i])
			for offset in [4,10]:
				var ring := heights[y*SIZE+(x+SIZE-offset)%SIZE]+heights[y*SIZE+(x+offset)%SIZE]
				ring += heights[((y+SIZE-offset)%SIZE)*SIZE+x]+heights[((y+offset)%SIZE)*SIZE+x]
				cavity += maxf(0,ring*0.25-heights[i])*0.47
			normal.set_pixel(x,y,Color(n.x,n.y,n.z))
			ao.set_pixel(x,y,Color(clampf(1.0-0.42*cavity,0.16,1.0),0,0))
	var path := "res://assets/pbr/"+key+"/"
	DirAccess.make_dir_recursive_absolute(path)
	for pair in [["albedo",base],["normal",normal],["roughness",rough],["ao",ao]]:
		var err: Error = pair[1].save_png(path+pair[0]+".png")
		if err != OK:
			push_error(error_string(err))
			quit(1)
