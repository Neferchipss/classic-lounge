shader_type spatial;
render_mode unshaded, world_vertex_coords, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Head and tail lamps of the cars, turned to the eye and never smaller than a few pixels, so far traffic reads as moving lights, not flicker.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
uniform sampler2D paths : filter_nearest, repeat_disable;
varying float glow; varying vec3 tint; varying vec2 q;
void vertex() {
	float L = INSTANCE_CUSTOM.w; float u = fract(INSTANCE_CUSTOM.y + life_t * INSTANCE_CUSTOM.z / L);
	vec3 p = life_at(paths, INSTANCE_CUSTOM.x, u); vec3 n = life_at(paths, INSTANCE_CUSTOM.x, u + 3.0 / L);
	vec3 f = n - p; f.y *= 0.3; f = length(f) > 0.001 ? normalize(f) : vec3(0, 0, -1);
	vec3 r = normalize(cross(f, vec3(0, 1, 0))); vec3 up = cross(r, f);
	vec3 at = p + r * VERTEX.x + up * VERTEX.y - f * VERTEX.z;
	vec3 to_eye = CAMERA_POSITION_WORLD - at; float d = length(to_eye); to_eye /= d;
	bool head = COLOR.a > 0.5;
	float facing = dot(head ? f : -f, to_eye);                     // lamps shine forwards (head) or backwards (tail)
	float keep = smoothstep(0.0, 6.0 / L, u) * smoothstep(1.0, 1.0 - 6.0 / L, u) * life_on * life_seen(p + vec3(0, 1, 0));
	float px = d * 0.0011;                                          // about 2 pixels in the headset
	float size = max(head ? 0.16 : 0.12, px);
	glow = keep * smoothstep(-0.2, 0.6, facing) * (head ? 1.6 : 0.9) * pow(min(0.16 / size, 1.0), 1.2) * 1.0 * mix(1.0, 0.6, smoothstep(300.0, 1500.0, d));
	tint = head ? vec3(1.0, 0.86, 0.62) : vec3(1.0, 0.07, 0.04);
	vec3 side = normalize(cross(to_eye, vec3(0, 1, 0))); vec3 upv = cross(side, to_eye);
	VERTEX = life_closer(at + (side * UV.x + upv * UV.y) * size, CAMERA_POSITION_WORLD); q = UV;
}
void fragment() {
	float a = max(1.0 - dot(q, q), 0.0); a *= a;
	ALBEDO = to_screen(tint * glow * a);
}
