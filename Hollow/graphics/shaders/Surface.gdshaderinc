uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cavity_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.);
uniform float span = 2.4;
uniform float metal = 0.0;
uniform float normal_gain = 1.0;
uniform float moisture = 0.0;
uniform bool world_uv = true;
uniform bool liquid = false;
uniform int quality = 3;
uniform int style = 0;
uniform vec3 lamp : source_color = vec3(0.);
uniform float neon = 1.;
varying vec3 world_p;
varying vec3 world_n;

void vertex(){
	world_p = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	world_n = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	if(liquid){
		VERTEX.y += 0.013*sin(world_p.x*5.+TIME*1.7)+0.009*cos(world_p.z*8.-TIME);
	}
}

void fragment(){
	vec3 n = normalize(world_n);
	vec3 an = abs(n);
	vec3 tangent = vec3(sign(n.z),0.,0.);
	if(an.y >= max(an.x,an.z)){
		tangent = vec3(1.,0.,0.);
	} else if(an.x>an.z){
		tangent = vec3(0.,0.,-sign(n.x));
	}
	vec2 tc = UV;
	if(world_uv){
		vec3 bit = normalize(cross(n,tangent));
		tangent = normalize(cross(bit,n));
		vec3 axis = an.y>=max(an.x,an.z) ? vec3(0.,sign(n.y),0.) : (an.x>an.z ? vec3(sign(n.x),0.,0.) : vec3(0.,0.,sign(n.z)));
		vec3 side = an.y>=max(an.x,an.z) ? vec3(1.,0.,0.) : (an.x>an.z ? vec3(0.,0.,-sign(n.x)) : vec3(sign(n.z),0.,0.));
		tc = vec2(dot(world_p,side),-dot(world_p,cross(axis,side)))/span;
		TANGENT = mat3(VIEW_MATRIX)*tangent;
		BINORMAL = mat3(VIEW_MATRIX)*bit;
	}
	if(liquid){ tc += TIME*vec2(.023,-.035); }
	vec3 albedo = texture(base_map,tc).rgb*tint*COLOR.rgb;
	float ao = texture(cavity_map,tc).r;
	float rough = texture(rough_map,tc).r;
	vec2 bump = texture(relief_map,tc).xy*2.-1.;
	if(liquid){
		bump += texture(relief_map,tc.yx*1.3+vec2(TIME*.08,0.)).xy*2.-1.;
	}
	// Broad, uneven damp patches break up the repeating tile grid.
	float wet = moisture;
	if(quality>=2){
		float patchiness = texture(rough_map,tc*.37+vec2(.24,.13)).r;
		wet *= 1.-smoothstep(.20,.64,patchiness+rough*.13);
	}
	if(style==4){ wet = min(1.,wet*1.13+.075); }
	vec3 color = albedo*(1.-wet*.34)*mix(.66,1.,ao);
	if(style==3){color = floor(sqrt(color)*10.+.5)/10.;color*=color;}
	ALBEDO = color;
	ROUGHNESS = clamp(mix(rough,.085,wet),.065,1.);
	METALLIC = metal * (1.-.52*smoothstep(.55,.95,rough));
	AO = ao;
	AO_LIGHT_AFFECT = .48;
	NORMAL_MAP = vec3(bump*.5+.5,1.);
	NORMAL_MAP_DEPTH = normal_gain*(style==3 ? .32 : 1.)*(1.-.65*wet)*(quality==0 ? 0. : 1.);
	EMISSION = lamp * (style==4 ? 2.45*neon : 2.6);
}
