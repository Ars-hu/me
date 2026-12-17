extends SpotLight3D

# Irregular reflector, concentric Fresnel rings, vignetting and lens dirt.
static func cookie(resolution := 512) -> ImageTexture:
	var img := Image.create(resolution,resolution,false,Image.FORMAT_RGBA8)
	var noise := FastNoiseLite.new()
	noise.seed = 2793
	noise.frequency = 0.036
	for y in resolution:
		for x in resolution:
			var p := Vector2(x,y)*2.0/resolution-Vector2.ONE
			var a := p.angle()
			var n := noise.get_noise_2d(x,y)
			var r := p.length()*(1.0+0.009*sin(7*a)+0.014*cos(3*a))+n*0.012
			var core := 0.72*exp(-r*r*5.4)
			var ring := 0.19*exp(-pow((r-0.64)/0.046,2.0))
			var spill := (0.25+0.06*cos(49*r+sin(a*4)))*(1.0-smoothstep(0.67,0.98,r))
			var intensity := clampf((core+spill+ring)*(0.94+0.09*n),0,1)
			img.set_pixel(x,y,Color(intensity,intensity,intensity,1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func _ready() -> void:
	light_projector = cookie()
