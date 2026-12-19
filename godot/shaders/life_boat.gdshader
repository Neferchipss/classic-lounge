shader_type spatial;
render_mode unshaded, cull_back, fog_disabled, shadows_disabled;
// Tour boat (scripts/life.gd), as the Seine boats look at dusk: white hull, a glass saloon with a glass roof, lit warm from inside.
// Vertex alpha 0.5 = the saloon (walls and roof are glass), 0 = hull and wheelhouse.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
varying vec3 wpos; varying float kind; varying vec3 lpos;
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz;
	float keep = life_on * life_seen(o + vec3(0, 2, 0));
	lpos = VERTEX; kind = COLOR.a;
	wpos = (MODEL_MATRIX * vec4(VERTEX * keep, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(mix(CAMERA_POSITION_WORLD, wpos, 0.97), 1.0);      // 3 % nearer: the ride surface is coarse along the quays and would cover the hull
}
void fragment() {
	if (life_seen_px(wpos + vec3(0, 0.5, 0)) < 0.5) discard;      // from the last stop: behind a bridge or a quay in the picture
	vec3 n = mat3(INV_VIEW_MATRIX) * normalize(NORMAL);
	vec3 c = sunlit(vec3(0.62, 0.62, 0.64), n) + vec3(0.9, 0.55, 0.28) * 0.06;            // white paint in the dusk, the quay lamps on it
	if (lpos.y < 0.0) c *= 0.35;                                                              // waterline: dark
	float inside_lit = 0.0;
	if (kind > 0.3 && kind < 0.7) {
		vec2 g = abs(n.y) > 0.5 ? vec2(lpos.x / 1.8, lpos.z / 2.2) : vec2(lpos.y / 2.4, lpos.z / 2.2);
		float frame = max(step(0.42, abs(fract(g.x) - 0.5)), step(0.45, abs(fract(g.y) - 0.5)));      // thin frames between the panes
		float row = life_hash(floor(lpos.z / 2.2) + 7.0 * floor(lpos.x));
		vec3 inside = vec3(1.0, 0.70, 0.40) * (0.50 + 0.30 * row) * (abs(n.y) > 0.5 ? 0.85 : 1.0);
		vec3 sky = sky_colour(reflect(normalize(wpos - CAMERA_POSITION_WORLD), n)) * 0.25;
		c = mix(inside + sky, c * 0.8, frame);
	}
	ALBEDO = to_screen(haze(c, wpos, CAMERA_POSITION_WORLD, 0.0011));
}
