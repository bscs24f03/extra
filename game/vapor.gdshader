shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
varying vec3 local_point;
varying vec3 eye;
void vertex() {
	local_point = VERTEX;
	eye = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.0)).xyz;
}
void fragment() {
	vec3 dir = normalize(local_point-eye);
	vec3 p = local_point+dir*0.07;
	float density = 0.0;
	for (int i=0; i<12; i++) {
		float h = p.y+0.5;
		if (h<0.0 || h>1.0 || max(abs(p.x),abs(p.z))>0.5) { break; }
		float t = h*8.0-TIME*1.7;
		vec2 drift = vec2(sin(t),cos(t*1.3))*h*0.12;
		float r = length(p.xz-drift);
		float width = 0.07+h*0.29+0.025*sin(t*2.2);
		density += (1.0-smoothstep(0.0,width,r))*(1.0-h)*(0.8+0.2*cos(t*3.0));
		p += dir*0.09;
	}
	ALBEDO = vec3(0.86,0.93,0.96);
	ALPHA = 1.0-exp(-0.24*density);
}
