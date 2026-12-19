shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/close_up.gdshaderinc"
// Nail lacquer and the gold bangle: a deep colour under a hard, clear shine.
uniform vec3 paint : source_color = vec3(0.6, 0.01, 0.04);
uniform float rough = 0.08;
uniform float metal = 0.0;
uniform float there = 1.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize(mat3(INV_VIEW_MATRIX) * NORMAL), v = normalize(CAMERA_POSITION_WORLD - wpos);
	if (dot(n, v) < 0.0) n = -n;
	vec3 base = as_light(paint), dif = probe(n, 1.0) * 1.1, spec = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec3 to, c; lamp(i, wpos, to, c);
		float nl = max(dot(n, to), 0.0);
		dif += c * nl; spec += c * nl * glint(n, v, to, max(rough, 0.12));
	}
	vec3 f0 = mix(vec3(0.05), base, metal);
	vec3 s = probe(reflect(-v, n), rough) * mirrored(f0, rough, max(dot(n, v), 0.001)) + spec * f0;
	ALBEDO = to_screen(base * dif * (1.0 - metal) * 0.8 + s);
	if (there < 0.999 && there <= fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))))) discard;
}
