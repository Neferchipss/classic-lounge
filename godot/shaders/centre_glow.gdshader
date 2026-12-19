shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
// Soft light around each lantern, always turned to the guest.
void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec3 f = normalize(CAMERA_POSITION_WORLD - at); vec3 r = normalize(cross(vec3(0.0, 1.0, 0.0), f)); vec3 u = cross(f, r);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at + f * 0.3 + r * VERTEX.x + u * VERTEX.y, 1.0);
}
void fragment() {
	float d = length(UV - 0.5) * 2.0; float a = pow(max(1.0 - d, 0.0), 3.0);
	ALBEDO = vec3(1.0, 0.50, 0.15) * a * 0.55;
}
