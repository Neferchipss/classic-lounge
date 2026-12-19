shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// Lanterns (mode 0) and the small buildings (mode 1).
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
uniform sampler2D photo : filter_linear_mipmap_anisotropic, repeat_disable;
uniform int mode = 0;
varying vec3 wpos; varying vec3 n; varying vec3 part;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); part = COLOR.rgb; }
void fragment() {
	float up = n.y * 0.5 + 0.5;
	if (mode == 0) {
		vec3 iron = vec3(0.13, 0.135, 0.15) * (0.5 + 0.8 * up) + vec3(0.30, 0.16, 0.05) * pow(1.0 - abs(dot(n, normalize(CAMERA_POSITION_WORLD - wpos))), 2.0);
		ALBEDO = photo_out(mix(iron, vec3(1.0, 0.80, 0.46), smoothstep(0.3, 0.6, part.r)), wpos);
	} else {
		vec3 c = vec3(0.17, 0.175, 0.19);
		if (part.r > 0.5) c = texture(photo, UV).rgb;
		else if (part.g > 0.5) {
			vec2 b = vec2(UV.x / 1.7, UV.y); vec2 f = fract(b);
			float win = step(0.2, f.x) * step(f.x, 0.8) * step(1.1, UV.y) * step(UV.y, 3.0);
			float r = fract(sin(floor(b.x) * 12.99 + wpos.y * 0.0 + floor(MODEL_MATRIX[3].x) * 3.1) * 43758.5);
			float bar = max(step(abs(f.x - 0.5), 0.012), step(abs(UV.y - 2.2), 0.03));
			c = mix(vec3(0.205, 0.195, 0.19) * (0.6 + 0.25 * smoothstep(0.0, 1.2, UV.y) + 0.15 * step(0.12, abs(UV.y - 3.4))), mix(vec3(0.10, 0.11, 0.14), vec3(0.95, 0.66, 0.34) * (0.6 + 0.4 * UV.y / 3.0), step(0.62, r)) * (1.0 - 0.8 * bar), win);
		}
		ALBEDO = photo_out(c, wpos);
	}
}
