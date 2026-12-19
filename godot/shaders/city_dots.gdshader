shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://shaders/look.gdshaderinc"
// City dots. Their colour is a finished photo, so the game's ACES step is undone here first (else the photo gets a camera look twice).
uniform float grow = 1.5;
uniform float behind = 0.0; // metres further away than it is: a layer of big dots under the sharp ones closes the gaps (only for tools/bake_views)
uniform float undo_aces : hint_range(0.0, 1.0) = 1.0;
uniform float sky_match : hint_range(0.0, 1.0) = 0.0; // leans the baked blue-hour light towards our sky: warm on the sunset side, violet-blue behind
uniform vec3 warm = vec3(1.30, 0.97, 0.82);
uniform vec3 cool = vec3(0.90, 0.95, 1.22);
uniform float sunset_yaw = -30.0; // degrees from the river, minus = left
global uniform float sky_turn;
global uniform float sky_light;
global uniform samplerCube view; global uniform float view_mix; // the 360 degree picture that takes over when the lift stands still (scripts/backdrop.gd)
uniform samplerCube pic_a : filter_linear_mipmap; uniform samplerCube pic_b : filter_linear_mipmap; // headset ride: sharp pictures of the city taken at two heights of the lift (Backdrop.ride)
uniform vec3 pic_a_at; uniform vec3 pic_b_at; uniform float pic_k = 0.0;
uniform float pics : hint_range(0.0, 1.0) = 0.0; // 1 = every dot is a small window onto those pictures, 0 = one plain colour
varying flat vec3 col; varying flat vec3 here; varying flat vec3 px; varying flat vec3 py;
const mat3 ODT_INV = mat3(vec3(0.643038, 0.059269, 0.005962), vec3(0.311187, 0.931436, 0.063929), vec3(0.045775, 0.009295, 0.930118));
const mat3 RRT_INV = mat3(vec3(1.764741, -0.147028, -0.036337), vec3(-0.675778, 1.160252, -0.162436), vec3(-0.088963, -0.013224, 1.198773));
float fit(float v) { return (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.432951) + 0.238081); }
vec3 before_aces(vec3 c) {
	vec3 y = clamp(ODT_INV * (c * fit(1.8)), vec3(0.0), vec3(0.97));
	vec3 a = 1.0 - 0.983729 * y; vec3 b = 0.0245786 - 0.432951 * y;
	return max(RRT_INV * ((-b + sqrt(b * b + 4.0 * a * (0.000090537 + 0.238081 * y))) / (2.0 * a)) / 1.8, vec3(0.0));
}
void vertex() {
	col = COLOR.rgb;
	col = mix(col / 12.92, pow((col + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), col));
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	float lamp = smoothstep(0.15, 0.45, col.r - col.b * 0.8); // street lamps and windows keep their own colour
	float az = radians(sunset_yaw) + sky_turn; vec2 d = normalize(VERTEX.xz + vec2(0.001));
	vec3 t = mix(cool, warm, smoothstep(-0.8, 0.9, dot(d, vec2(sin(az), -cos(az)))));
	vec3 g = col * t; g *= lum / max(dot(g, vec3(0.2126, 0.7152, 0.0722)), 1e-5); // only the colour moves, not the brightness
	col = mix(col, g, sky_match * (1.0 - lamp));
	col *= 1.0 + lamp * 2.4 * (1.0 - sky_light); // later in the evening the lamps carry the city
	vec3 fin = mix(col, before_aces(col), undo_aces);
	if (view_mix > 0.0 && pics < 0.5) { vec3 w = textureLod(view, (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD, 1.0).rgb; fin = mix(fin, before_aces(mix(w / 12.92, pow((w + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), w))), view_mix); }
	col = to_screen(fin);
	vec4 p = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (behind > 0.0) { vec4 e = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); float l = length(e.xyz); e.xyz *= (l + behind) / l; p = PROJECTION_MATRIX * e; }
	POSITION = p;
	float metres = exp2(COLOR.a * 12.0 - 6.0);
	POINT_SIZE = clamp(metres * grow * VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1]) / max(p.w, 0.1), 1.0, 160.0);
	here = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wide = POINT_SIZE * max(p.w, 0.1) / (VIEWPORT_SIZE.y * 0.5 * abs(PROJECTION_MATRIX[1][1])); // metres across, at the dot
	px = INV_VIEW_MATRIX[0].xyz * wide; py = INV_VIEW_MATRIX[1].xyz * wide;
}
vec3 finished(vec3 w) { return to_screen(before_aces(mix(w / 12.92, pow((w + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), w)))); }
void fragment() {
	ALBEDO = col;
	if (pics > 0.5) {
		vec3 at = here + px * (POINT_COORD.x - 0.5) - py * (POINT_COORD.y - 0.5);
		vec3 w = mix(textureLod(pic_a, at - pic_a_at, 0.0).rgb, textureLod(pic_b, at - pic_b_at, 0.0).rgb, pic_k);
		if (view_mix > 0.0) w = mix(w, textureLod(view, at - CAMERA_POSITION_WORLD, 0.0).rgb, view_mix);
		ALBEDO = finished(w);
	}
}
