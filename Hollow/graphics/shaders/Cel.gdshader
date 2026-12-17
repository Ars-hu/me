shader_type spatial;
render_mode specular_disabled;
#include "res://graphics/shaders/Surface.gdshaderinc"

void light(){
	float nl = max(dot(NORMAL,LIGHT),0.);
	float band = floor(nl*3.999)/3.;
	float rim = smoothstep(.62,.75,1.-max(0.,dot(NORMAL,VIEW)));
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*ATTENUATION*(.09+.92*band+.18*rim)/PI;
	vec3 h = normalize(LIGHT+VIEW);
	float reflection = step(mix(.99,.88,ROUGHNESS),dot(NORMAL,h));
	SPECULAR_LIGHT += reflection*(1.-ROUGHNESS)*LIGHT_COLOR*ATTENUATION*.17;
}
