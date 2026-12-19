shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
uniform sampler2D photo : source_color, filter_linear_mipmap_anisotropic;
uniform float paving = 0.0;
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 a = texture(photo, UV).rgb * 0.55;
	float l = length(wpos - CAMERA_POSITION_WORLD);
	if (paving > 0.5 && l < 60.0) { // real-size paving near the guest, the photo is too soft close up
		vec2 p = wpos.xz / vec2(1.2, 0.8); p.x += 0.5 * mod(floor(p.y), 2.0);
		vec2 g = abs(fract(p) - 0.5); vec2 w = fwidth(p);
		float joint = max(smoothstep(0.485 - w.x, 0.49, g.x), smoothstep(0.48 - w.y, 0.485, g.y)) * (1.0 - clamp(max(w.x, w.y) * 2.0, 0.0, 1.0));
		float r = fract(sin(dot(floor(p), vec2(12.99, 78.23))) * 43758.5453);
		vec3 s = vec3(0.40, 0.35, 0.31) * (0.85 + 0.3 * r) * (1.0 - 0.45 * joint);
		a = mix(s, a, smoothstep(18.0, 60.0, l));
	}
	ALBEDO = to_screen(haze(sunlit(a, vec3(0.0, 1.0, 0.0)), wpos, CAMERA_POSITION_WORLD, 0.0002));
}
