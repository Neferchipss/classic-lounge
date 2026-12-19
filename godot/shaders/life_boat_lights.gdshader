shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
// A tour boat as only what is seen of it at dusk from the tower: its row of warm saloon windows and a few deck lamps. VERTEX = the lamp, UV = its corner.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
varying float glow; varying vec2 q; varying vec3 wpos;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wpos = p;
	vec3 to_eye = CAMERA_POSITION_WORLD - p; float d = length(to_eye); to_eye /= d;
	float size = max(1.6, d * 0.0022);
	float flick = 0.85 + 0.15 * sin(life_t * 2.3 + p.x * 1.7 + p.z * 0.9);
	glow = life_on * COLOR.r * pow(min(1.6 / size, 1.0), 1.1) * flick * mix(1.0, 0.7, smoothstep(300.0, 1500.0, d));
	vec3 side = normalize(cross(to_eye, vec3(0, 1, 0))); vec3 upv = cross(side, to_eye);
	vec3 at = mix(CAMERA_POSITION_WORLD, p + (side * UV.x + upv * UV.y) * size, 0.97);
	VERTEX = (VIEW_MATRIX * vec4(at, 1.0)).xyz; q = UV;
}
void fragment() {
	if (life_seen_px(wpos) < 0.5) discard;
	float a = max(1.0 - dot(q, q), 0.0); a = a * a * a;
	ALBEDO = to_screen(vec3(1.0, 0.66, 0.34) * glow * a);
}
