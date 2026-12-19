// Real surface response for the tower, the hall and the cabin: reflections from pictures taken in the game (tools/shoot_probes), metal, lamp highlights.
// Needs look.gdshaderinc first.
uniform sampler2D env : filter_linear_mipmap, repeat_enable; // all directions around one spot; level 0 = mirror, level 6 = fully rough

vec3 probe(vec3 d, float rough) {
	float l = rough * 6.0;
	float edge = 0.5 * exp2(l) / 256.0;
	return textureLod(env, vec2(atan(d.x, -d.z) / TAU + 0.5, clamp(0.5 - asin(clamp(d.y, -1.0, 1.0)) / PI, edge, 1.0 - edge)), l).rgb;
}

// How much is mirrored for this roughness and angle (Karis' fit, no lookup picture needed).
vec3 mirrored(vec3 f0, float rough, float nv) {
	vec4 r = rough * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
	float a = min(r.x * r.x, exp2(-9.28 * nv)) * r.x + r.y;
	vec2 ab = vec2(-1.04, 1.04) * a + r.zw;
	return f0 * ab.x + ab.y;
}

// Tiny bumps far away would sparkle in a headset: widen the highlight where the normal changes fast.
float calm(float rough, vec3 n) {
	vec3 x = dFdx(n);
	vec3 y = dFdy(n);
	float a = rough * rough;
	return pow(clamp(a * a + min(0.5 * (dot(x, x) + dot(y, y)), 0.2), 0.0004, 1.0), 0.25);
}

float glint(vec3 n, vec3 v, vec3 l, float rough) {
	vec3 h = normalize(v + l);
	float a = rough * rough;
	float a2 = a * a;
	float nh = max(dot(n, h), 0.0);
	float lh = max(dot(l, h), 0.05);
	float d = nh * nh * (a2 - 1.0) + 1.0;
	return min(a2 / (4.0 * d * d * lh * lh * (rough + 0.5)), 60.0); // per pi, like the light values here; capped, so no pixel ever explodes
}

// Floodlights up the middle of each leg, 13 m apart, shining upwards: a pool of light at each, dark again before the next one.
void flood(vec3 p, vec3 n, vec3 v, float rough, inout vec3 dif, inout vec3 spec) {
	float i0 = max(floor((p.y - 2.0) / 13.0), 0.0);
	for (float k = 0.0; k < 2.0; k++) {
		float y = 2.0 + 13.0 * (i0 - k);
		if (y < 0.0) break;
		float r = 55.0 * exp(-y / 60.0);
		vec3 d = vec3(r * clamp(p.x / (0.4 * r), -1.0, 1.0), y, r * clamp(p.z / (0.4 * r), -1.0, 1.0)) - p;
		float m2 = dot(d, d);
		d /= sqrt(m2 + 0.0001);
		float beam = smoothstep(0.02, 0.55, -d.y) * smoothstep(22.0, 3.0, p.y - y);
		float e = 200.0 / (m2 + 28.0) * beam * max(dot(n, d) * 0.96 + 0.04, 0.0);
		e /= 1.0 + e * 0.45;                  // no burnt-out spots right at a lamp
		dif += e;
		spec += e * glint(n, v, d, max(rough, 0.3));
	}
}

// Soft random patches, 0..1.
float hash3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float patches(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

// Sky light on matte paint: less pink than the sky looks, cooler away from the glow.
vec3 sky_fill(vec3 n) {
	vec3 c = probe(n, 1.0);
	return mix(c, dot(c, vec3(0.3, 0.5, 0.2)) * vec3(0.94, 0.97, 1.16), 0.62);
}

// Lamp posts on the first and second floor: warm light on what stands just above the deck.
float deck(vec3 p, vec3 n) {
	float h = p.y > 100.0 ? p.y - 114.0 : p.y - 56.5;
	return smoothstep(-0.6, 0.0, h) * clamp(1.0 - h / 7.0, 0.0, 1.0) * (0.55 + 0.45 * n.y);
}

// The cabin picture (cabin.res) seen from anywhere in the cabin: follow the ray to the wall, floor or ceiling it reaches, and look at that spot from where the picture
// was taken (scripts/lift.gd SPOT, 1.45 m up). Without this, reflections of the lamps and frames slide over the glass as the head moves. cab = cabin_pos.
global uniform float new_look;
vec3 probe_box(vec3 p, vec3 r, vec3 cab, float rough) {
	if (new_look < 0.5) return probe(r, rough);      // before 18 Dec
	vec3 lo = cab + vec3(-2.22, -0.02, -1.48), hi = cab + vec3(2.15, 2.2, 2.04);      // measured walls; the glass lies on them
	p = clamp(p, lo + 0.02, hi - 0.02);
	vec3 rr = vec3(abs(r.x) < 1e-4 ? 1e-4 : r.x, abs(r.y) < 1e-4 ? 1e-4 : r.y, abs(r.z) < 1e-4 ? 1e-4 : r.z);
	vec3 a = (hi - p) / rr, b = (lo - p) / rr; vec3 f = max(a, b);
	float t = max(min(min(f.x, f.y), f.z), 0.0);
	return probe(normalize(p + r * t - (cab + vec3(0.0, 1.45, 0.15))), rough);
}
