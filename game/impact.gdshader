shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float age : hint_range(0.0, 1.0) = 0.0;

// Face the camera at the world-space contact, keeping the burst on the wall.
void vertex() {
	MODELVIEW_MATRIX = mat4(vec4(1.,0.,0.,0.), vec4(0.,1.,0.,0.), vec4(0.,0.,1.,0.), MODELVIEW_MATRIX[3]);
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	float radius = length(p);
	float sector = atan(p.y,p.x+0.0001)*9.0;
	float spokes = pow(max(0.0,cos(sector+sin(3.0*sector/9.0))),7.0);
	float wave = age*(0.82+0.14*sin(5.0*sector/9.0));
	float sparks = spokes*(1.0-smoothstep(0.02,0.20,abs(radius-wave)));
	float core = (1.0-smoothstep(0.0,0.53,radius))*(1.0-smoothstep(0.05,0.7,age));
	ALBEDO = mix(vec3(1.0,0.38,0.055),vec3(1.0,0.97,0.69),core);
	ALPHA = clamp(1.8*core+sparks*(1.0-age*age),0.0,1.0);
}
