shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never, blend_premul_alpha;
#include "res://shaders/close_up.gdshaderinc"
// Thin bowl = nearly nothing except at a slant. Solid stem, foot and rim bend the room like a lens.
uniform float bowl_from = 0.085;	// height where the solid stem ends and the thin bowl starts
uniform float bowl_to = 0.16;
varying vec3 wpos;
varying vec3 wn;
varying float h;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	h = VERTEX.y;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 n = normalize(wn);
	n *= dot(n, v) < 0.0 ? -1.0 : 1.0;
	float nv = max(dot(n, v), 0.001);
	float f = 0.04 + 0.96 * pow(1.0 - nv, 5.0);
	float solid = 1.0 - smoothstep(bowl_from - 0.002, bowl_from + 0.007, h);
	float rim = smoothstep(bowl_to - 0.0018, bowl_to - 0.0008, h);
	vec3 through = probe_box(wpos, refract(-v, n, 0.66), cabin_pos, 0.04) * vec3(0.90, 0.95, 0.94);
	float lens = max(solid * mix(0.55, 0.92, 1.0 - nv), max(rim * 0.55, pow(1.0 - nv, 3.0) * 0.55));
	vec3 spec = vec3(0.0);
	for (int i = 0; i < 4; i++) {
		vec3 to, c;
		lamp(i, wpos, to, c);
		spec += c * glint(n, v, to, 0.12) * max(dot(n, to), 0.0);
	}
	vec3 s = probe_box(wpos, reflect(-v, n), cabin_pos, 0.02) * f + spec * 0.05;
	float a = clamp(lens * (1.0 - f) + f, 0.0, 1.0);
	ALPHA = a;
	ALBEDO = to_screen((through * lens * (1.0 - f) + s) / max(a, 0.001)) * a;		// the browser mixes layers after the colour conversion, so convert the full colour first
}
