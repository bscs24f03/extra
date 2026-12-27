shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;

void fragment() {
	vec2 p = UV*2.0-1.0;
	float edge = length(p)+0.065*sin(p.x*13.0+sin(p.y*9.0))+0.04*cos(p.y*17.0);
	if (edge>0.98) { discard; }
	vec3 ray = reflect(normalize(VERTEX), NORMAL);
	vec3 reflection = vec3(0.47,0.61,0.69);
	float distance_along = 0.08;
	for (int i=0; i<16; i++) {
		float stride = 0.09+float(i)*0.065;
		distance_along += stride;
		vec3 q = VERTEX+ray*distance_along;
		vec4 clip = PROJECTION_MATRIX*vec4(q,1.0);
		if (clip.w<0.01) { break; }
		vec2 uv = clip.xy/clip.w*0.5+0.5;
		vec2 border = min(uv,1.0-uv);
		if (min(border.x,border.y)<0.0) { break; }
		float z = texture(depth_map,uv).r;
		#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		z = z*2.0-1.0;
		#endif
		vec4 hit = INV_PROJECTION_MATRIX*vec4(uv*2.0-1.0,z,1.0);
		float delta = hit.z/hit.w-q.z;
		if (delta>0.0 && delta<stride+0.12) {
			reflection = mix(reflection,texture(scene,uv).rgb,smoothstep(0.0,0.09,min(border.x,border.y)));
			break;
		}
	}
	float grazing = pow(1.0-clamp(dot(VIEW,NORMAL),0.0,1.0),3.0);
	ALBEDO = mix(texture(scene,SCREEN_UV).rgb*0.56,reflection,0.25+0.65*grazing);
	ALPHA = 1.0-smoothstep(0.65,0.98,edge);
}
