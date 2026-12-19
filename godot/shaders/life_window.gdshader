shader_type spatial;
render_mode unshaded, skip_vertex_transform, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Lit windows of Paris. INSTANCE_CUSTOM.x = how dark it must be before this one comes on (lights_on), .y = random. Kept at least about 2 pixels big; smaller and dimmer far away.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/life.gdshaderinc"
varying float glow; varying vec2 q; varying vec3 tint;
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0, 0, 0, 1)).xyz;
	vec3 to = CAMERA_POSITION_WORLD - at; float d = length(to);
	float on = smoothstep(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.x + 0.015, lights_on);
	vec3 face = normalize(MODEL_MATRIX[2].xyz);
	float grow = max(1.0, d * 0.0013 / 0.6);
	glow = on * life_on * life_seen(at) * smoothstep(0.0, 0.25, dot(face, to / d)) * 0.55 / (grow * grow) * (0.75 + 0.5 * INSTANCE_CUSTOM.y);
	tint = COLOR.rgb; q = UV * 2.0 - 1.0;
	vec3 w = at + (MODEL_MATRIX[0].xyz * VERTEX.x + MODEL_MATRIX[1].xyz * VERTEX.y) * grow;
	VERTEX = (VIEW_MATRIX * vec4(life_closer(w, CAMERA_POSITION_WORLD), 1.0)).xyz;
}
void fragment() {
	vec2 a = max(1.0 - q * q, 0.0);
	ALBEDO = to_screen(tint * glow * a.x * a.y * 1.3);
}
