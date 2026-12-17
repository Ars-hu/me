shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D normal_tex : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform float thickness = 1.0;
void vertex(){ POSITION = vec4(VERTEX.xy,1.,1.); }
void fragment(){
	vec2 uv = SCREEN_UV;
	vec2 step_uv = vec2(thickness)/VIEWPORT_SIZE;
	float d = textureLod(depth_tex,uv,0.).r;
	vec3 n = textureLod(normal_tex,uv,0.).rgb;
	float edge = 0.;
	for(int j=0;j<4;j++){
		vec2 p = uv+step_uv*vec2(j==0 ? -1. : (j==1 ? 1. : 0.),j==2 ? -1. : (j==3 ? 1. : 0.));
		float nd = textureLod(depth_tex,p,0.).r;
		vec3 nn = textureLod(normal_tex,p,0.).rgb;
		edge=max(edge,max(smoothstep(.038,.095,abs(d-nd)/max(d,.0001)),smoothstep(.25,.55,length(n-nn))));
	}
	ALBEDO = vec3(.001);
	ALPHA = edge*.92;
}
