shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
uniform float time_offset = 0.0;
varying vec3 world;
void vertex(){
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	VERTEX.x += .007*sin(world.y*15.-TIME*3.1+time_offset);
}
void fragment(){
	float edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),1.56);
	float streak = .5+.5*sin(world.y*33.+sin(world.x*37.+TIME*2.7)-TIME*5.);
	ALBEDO = mix(vec3(.13,.49,.79), vec3(.79,1.06,1.25),edge);
	ALPHA = (.21+.68*edge)*(.77+.22*streak);
}
