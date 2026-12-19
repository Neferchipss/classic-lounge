shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
// Jets of the fountain of Warsaw. Each is a ribbon along its path, turned to the eye; the water runs up it in pulses and breaks into spray at the top.
// UV.x = along the jet, UV.y = side, UV2 = (width, phase), COLOR = (foot x, y, z, height).
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
varying float along; varying float side; varying vec2 wp; varying float far; varying vec3 wpos;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 to = normalize(CAMERA_POSITION_WORLD - p);
	vec3 up = vec3(0, 1, 0);
	float w = UV2.x * (0.55 + 0.45 * sin(UV.x * 3.14159)) * (1.0 + UV.x * 0.8);
	vec3 s = normalize(cross(to, up)) * w * UV.y * 0.5;
	float keep = life_on * life_seen(COLOR.xyz + vec3(0, 2, 0));
	wpos = p + s;
	VERTEX = (VIEW_MATRIX * vec4(life_closer(p + s * keep, CAMERA_POSITION_WORLD), 1.0)).xyz;
	along = UV.x; side = UV.y; wp = UV2; far = length(CAMERA_POSITION_WORLD - p) * keep;
}
void fragment() {
	float t = life_t;
	float n = life_noise(vec2(side * 2.0 + wp.y * 7.0, along * 9.0 - t * 3.2)) * 0.6 + life_noise(vec2(side * 5.0, along * 22.0 - t * 6.0)) * 0.4;
	float core = 1.0 - smoothstep(0.0, 1.0, abs(side) * (0.8 + 0.6 * n));
	float pulse = 0.82 + 0.18 * sin(t * 1.3 + wp.y * 5.0);
	float top = smoothstep(0.55, 1.0, along) * 0.6;                      // spray falls apart at the top
	float a = core * (0.55 + 0.45 * n) * (1.0 - top * (1.0 - n)) * pulse * smoothstep(0.0, 0.04, along) * (1.0 - smoothstep(0.88, 1.0, along) * 0.8);
	vec3 lit = mix(vec3(0.95, 0.86, 0.72), vec3(1.0, 0.97, 0.9), n) * 0.85;  // lit from the basin by warm lamps
	ALBEDO = to_screen(haze(lit, wpos, CAMERA_POSITION_WORLD, 0.0011));
	ALPHA = clamp(a, 0.0, 1.0) * 0.32 * (0.7 + 0.3 * n) * step(1.0, far);      // faint moving spray over the photo's own jets, never a solid shape
}
