shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform int style = 0;
uniform float brightness = 1.;
uniform float grain = .18;
uniform float vhs = .0;
uniform float vignette = .48;
uniform float outline = .0;
uniform float sharp = .15;
uniform float threat = .0;
uniform float shock = .0;
uniform float neon = 1.;

float hash(vec2 p){
	vec3 p3=fract(vec3(p.xyx)*.1031);
	p3+=dot(p3,p3.yzx+33.33);
	return fract((p3.x+p3.y)*p3.z);
}
float luma(vec3 x){return dot(x,vec3(.2126,.7152,.0722));}
vec3 tap(vec2 p){return textureLod(scene,p,0.).rgb;}
float sobel(vec2 uv,vec2 d){
	float a = luma(tap(uv-d));
	float b = luma(tap(uv+vec2(0.,-d.y)));
	float c = luma(tap(uv+vec2(d.x,-d.y)));
	float e = luma(tap(uv+vec2(-d.x,0.)));
	float f = luma(tap(uv+vec2(d.x,0.)));
	float g = luma(tap(uv+vec2(-d.x,d.y)));
	float h = luma(tap(uv+vec2(0.,d.y)));
	float i = luma(tap(uv+d));
	vec2 gradient = vec2(c+2.*f+i-a-2.*e-g,g+2.*h+i-a-2.*b-c);
	return smoothstep(.22,.62,length(gradient));
}

void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 px = SCREEN_PIXEL_SIZE;
	float tick = floor(TIME*24.);
	float amt = vhs*(.48+threat*1.6)+shock*1.6;
	vec2 centered = uv-.5;
	float radius = dot(centered,centered);
	float row = hash(vec2(floor(uv.y*71.),tick));
	float tear = step(.95,row)*sin(row*83.+tick)*amt;
	uv.x += tear*.015+sin(uv.y*144.+tick)*amt*.00044;
	vec3 rgb = tap(uv);
	if(sharp>.001){
		vec3 mean = tap(uv+vec2(px.x,0.))+tap(uv-vec2(px.x,0.))+tap(uv+vec2(0.,px.y))+tap(uv-vec2(0.,px.y));
		rgb = max(vec3(0.),rgb+(rgb-mean*.25)*sharp*1.5);
	}
	if(amt>.0){
		vec2 split = centered*amt*(.002+radius*.017)+vec2(tear*.009,0.);
		rgb.r += tap(uv+split).r-tap(uv).r;
		rgb.b += tap(uv-split).b-tap(uv).b;
		rgb *= 1.-.078*amt*(.5+.5*cos(uv.y/px.y*PI));
	}
	float y=luma(rgb);
	if(style==0){
		rgb = mix(vec3(y),rgb,.70);
		rgb *= mix(vec3(.76,.93,1.015),vec3(1.05,1.,.92),smoothstep(.10,.74,y));
		rgb = max(vec3(0.),rgb-.012)*1.018;
	}else if(style==1){
		rgb = mix(vec3(y),rgb,.89)*vec3(.95,1.,1.046);
	}else if(style==2){
		rgb = rgb*vec3(1.04,1.,.95)+.027*(1.-y);
	}else if(style==3){
		rgb = floor(mix(vec3(y),rgb,1.23)*21.+.5)/21.;
	}else{
		vec3 cyan = vec3(.02,.91,1.);
		vec3 magenta = vec3(1.,.045,.50);
		vec3 duo = mix(cyan,magenta,smoothstep(-.12,.15,rgb.r-rgb.b)) * y;
		rgb = mix(rgb,duo,min(.65,.27*neon))+vec3(.017,.004,.046)*neon*(1.-y);
		rgb += max(rgb-.48,vec3(0.))*.28*neon;
	}
	if(outline>.001){rgb *= 1.-sobel(uv,px*outline)*.86;}
	float lift = max(brightness-1.,0.)*.055;
	rgb = pow(max(rgb+lift*(1.-rgb),vec3(0.)),vec3(pow(brightness,-.43)));
	rgb *= 1.-vignette*smoothstep(.055,.495,radius)*.95;
	if(grain>0.){
		float grit = hash(floor(uv/px)+vec2(tick*97.,tick))-.5;
		rgb += grit*grain*.19*(1.-smoothstep(.48,1.,y)*.8);
	}
	COLOR=vec4(clamp(rgb,0.,1.),1.);
}
