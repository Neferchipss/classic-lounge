shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/close_up.gdshaderinc"
// The drink fills the bowl up to a flat surface that stays level and swings a little (set by the game).
uniform vec3 stain : source_color = vec3(0.9, 0.7, 0.3);	// colour left after 4 cm of drink
uniform float level = 0.14;					// surface height on the glass axis, metres
uniform vec3 surface_up = vec3(0.0, 1.0, 0.0);		// in the glass's own space
uniform float own_light = 0.10;				// light scattered inside
varying vec3 p;
varying vec3 wpos;
varying vec3 wn;
void vertex() {
	p = VERTEX;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
float bead(vec2 q, float speed, float seed) {
	q.y -= TIME * speed;
	vec2 c = floor(q);
	vec3 r = fract(sin(vec3(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)), dot(c, vec2(419.2, 371.9))) + seed) * 43758.5453);
	float d = length(fract(q) - 0.25 - 0.5 * r.xy);
	float s = 0.05 + 0.11 * r.z;
	return step(0.62, fract(r.z * 7.31)) * (smoothstep(s, s * 0.75, d) - 0.75 * smoothstep(s * 0.8, s * 0.4, d));
}
void fragment() {
	vec3 up = normalize(surface_up);
	float under = dot(vec3(0.0, level, 0.0) - p, up);
	if (under < 0.0) discard;
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	bool top = !FRONT_FACING;		// looking in from above we see the inside of the far wall: paint the surface there
	vec3 n = top ? normalize(mat3(MODEL_MATRIX) * up) : normalize(wn);
	if (dot(n, v) < 0.0) n = -n;
	float nv = max(dot(n, v), 0.001);
	float depth = top ? 0.035 : clamp(length(p.xz) * 2.0 * nv, 0.003, 0.09);
	vec3 keep = pow(max(as_light(stain), vec3(0.0005)), vec3(depth / 0.04));
	vec3 t = refract(-v, n, 0.75);
	vec3 room = probe_box(wpos, t, cabin_pos, 0.05);
	vec3 glow = probe(vec3(0.0, 1.0, 0.0), 1.0) + vec3(0.30, 0.17, 0.08);
	glow += (vec3(1.0, 0.55, 0.12) + vec3(1.0, 0.04, 0.05)) * toast_glow * 0.4;
	vec3 c = room * keep + as_light(stain) * glow * own_light;
	float f = (0.02 + 0.98 * pow(1.0 - nv, 5.0)) * (top ? 0.3 : 1.0);		// full sky reflection on top would turn crimson into purple
	float b = 0.0;
	if (!top) {
		vec2 q = vec2(atan(p.x, p.z), p.y);
		b = bead(q * vec2(14.0, 330.0), 2.0, 0.0) + bead(q * vec2(22.0, 520.0) + 3.7, 2.6, 5.0) * 0.8;
	}
	c += max(b, 0.0) * (as_light(stain) * 0.6 + 0.15) * glow * 1.6;
	c = mix(c, c * 1.5 + as_light(stain) * 0.1, smoothstep(0.0016, 0.0004, under));	// bright line where the drink meets the glass
	ALBEDO = to_screen(c * (1.0 - f) + probe_box(wpos, reflect(-v, n), cabin_pos, 0.03) * f);
}
