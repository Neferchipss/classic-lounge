// Shared dusk look. Everything outside the cabin is lit here, with no real lights, so it stays cheap on Quest.
// The sun is already down: SUN = direction towards the middle of the glow, 35 degrees left of the river view, 5 degrees up.
const float GLOW_YAW = -0.6109;
const vec3 SUN = vec3(-0.5714, 0.0872, -0.8160);
const vec3 SUN_COL = vec3(0.34, 0.13, 0.07);

// Soft copy of the sky HDRI (measured from it) for haze, water and reflections.
vec3 sky_colour(vec3 d) {
	float h = clamp(d.y, 0.0, 1.0);
	vec3 a = mix(vec3(0.850, 0.060, 0.050), vec3(0.985, 0.330, 0.070), smoothstep(0.015, 0.12, h));
	a = mix(a, vec3(0.940, 0.400, 0.320), smoothstep(0.12, 0.24, h));
	a = mix(a, vec3(0.197, 0.175, 0.553), smoothstep(0.20, 0.43, h));
	a = mix(a, vec3(0.032, 0.093, 0.454), smoothstep(0.40, 0.58, h));
	vec3 b = mix(vec3(0.028, 0.054, 0.225), vec3(0.015, 0.065, 0.300), smoothstep(0.05, 0.35, h));
	vec3 c = mix(b, a, smoothstep(-0.85, 0.85, dot(normalize(d.xz + vec2(0.0001)), normalize(SUN.xz))));
	return mix(c, vec3(0.0, 0.018, 0.137), smoothstep(0.45, 1.0, h));
}

vec3 face_normal(vec3 wpos, vec3 to_cam) {
	vec3 n = normalize(cross(dFdx(wpos), dFdy(wpos)));
	return dot(n, to_cam) < 0.0 ? -n : n;
}

vec3 sunlit(vec3 albedo, vec3 n) {
	vec3 amb = mix(vec3(0.075, 0.08, 0.125), vec3(0.135, 0.16, 0.255), n.y * 0.5 + 0.5);
	float g = dot(n, SUN) * 0.5 + 0.5;
	return albedo * (amb + SUN_COL * g * g);
}

vec3 haze(vec3 c, vec3 wpos, vec3 cam, float dens) {
	vec3 d = wpos - cam;
	float l = length(d);
	vec3 dir = d / max(l, 0.001);
	dir.y = max(dir.y, 0.015);
	float k = 1.0 - exp(-l * dens * 0.55);
	return mix(c, mix(vec3(0.10, 0.07, 0.20), sky_colour(normalize(dir)), 0.45) * mix(0.22, 0.75, k * k), k); // dim and cool close by, glowing only far away
}

// Measured with tools/tone_test and tools/colour_test: the browser (Compatibility) renderer does apply ACES, but leaves out both colour conversions.
// Material colours and source_color pictures arrive unconverted there: pass them through as_light() first, and the result through to_screen().
vec3 as_light(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
#else
	return c;
#endif
}

vec3 to_screen(vec3 c) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return mix(c * 12.92, 1.055 * pow(max(c, vec3(0.0001)), vec3(1.0 / 2.4)) - 0.055, step(vec3(0.0031308), c));
#else
	return c;
#endif
}
