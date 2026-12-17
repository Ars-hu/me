shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;
uniform float phase;
float hash(vec2 p) {
	return fract(sin(dot(mod(p,512.),vec2(71.37,19.81)))*137.41);
}
float noise(vec2 p) {
	vec2 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 i=floor(p);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 st=vec2(2.*UV.x-1.,1.-UV.y);
	float t=TIME*2.85+phase;
	float x=st.x+.14*st.y*sin(7.*st.y+t*2.)+.07*sin(18.*st.y+t);
	vec2 p=vec2(7.*x,4.*st.y-t);
	float plume=.64*noise(p)+.25*noise(2.06*p+7.)+.11*noise(4.1*p);
	float heat=plume-st.y*.89-.42*x*x+.04;
	ALBEDO=mix(vec3(2.3,.12,.006),vec3(3.2,1.58,.27),smoothstep(.15,.55,heat));
	ALPHA=.88*smoothstep(.04,.31,heat)*smoothstep(0.,.16,st.y)*(1.-smoothstep(.58,1.,abs(st.x)));
}
