shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;
uniform bool flame = false;
uniform float gain = 1.;
void vertex(){
	vec3 sc = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	VERTEX *= sc;
}
void fragment(){
	vec2 v = UV*2.-1.;
	if(flame){
		v.x += sin(TIME*9.+v.y*4.+COLOR.r*8.)*.19*(1.-UV.y);
		v.x *= 1.65-UV.y;
	}
	float a = 1.-smoothstep(.06,1.,dot(v,v));
	ALBEDO = COLOR.rgb * gain * (flame ? vec3(1.,.51+.39*a,.17+.18*a) : vec3(1.));
	ALPHA = COLOR.a * a;
}
