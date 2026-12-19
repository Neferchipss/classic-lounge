// City life (scripts/life.gd): one clock, and one answer to "can the guest see this place?". Needs look.gdshaderinc first.
global uniform float life_t;            // seconds, runs all evening
global uniform float life_on;           // 0 = the guest stands where the far world is only a picture without depth (opening): moving things there are hidden
global uniform float life_test;         // 1 = the far world is the 360 picture from life_eye: test every place against its depth map
global uniform vec3 life_eye;
global uniform sampler2D life_far : filter_nearest, repeat_disable;     // log2 of how far Paris is, all round, seen from life_eye (scripts/ride_depth.py, Relief)
global uniform float lights_on;         // 0..1: how many windows of Paris are lit

const int LIFE_COLS = 1200; const int LIFE_ROWS = 205;
float life_row(float e) { return e >= 3.0 ? (30.0 - e) / 0.75 : e >= -30.0 ? 36.0 + (3.0 - e) / 0.3 : 146.0 - 30.0 - e; }

// 1 = nothing of Paris stands between the eye of the picture and this place. Only used while the far world is a picture.
float life_seen(vec3 p) {
	if (life_test < 0.5) return 1.0;
	vec3 v = p - life_eye; float d = length(v);
	float el = degrees(asin(clamp(v.y / d, -1.0, 1.0)));
	if (el > 30.0) return 1.0;
	int c = int(round((atan(v.x, -v.z) / TAU + 0.5) * float(LIFE_COLS))) % LIFE_COLS; int r = int(round(life_row(el)));
	float far = 1e9;
	for (int k = -1; k <= 1; k++) far = min(far, texelFetch(life_far, ivec2((c + k + LIFE_COLS) % LIFE_COLS, clamp(r, 0, LIFE_ROWS - 1)), 0).r);
	return 1.0 - smoothstep(0.03, 0.10, log2(d) - far);
}

// The same test for one pixel of a boat on the Seine. The photo's depth map is coarse along the quays, so "is something nearer?" alone cuts boats up.
// Instead: what the photo shows in this direction, where is it? Water (near the river level) never hides a boat; a bridge deck or a quay, nearer than the boat, does.
float life_seen_px(vec3 p) {
	if (life_test < 0.5) return 1.0;
	vec3 v = p - life_eye; float d = length(v); vec3 dir = v / d;
	float el = degrees(asin(clamp(dir.y, -1.0, 1.0))); if (el > 30.0) return 1.0;
	int c = int(round((atan(v.x, -v.z) / TAU + 0.5) * float(LIFE_COLS))) % LIFE_COLS; int r = clamp(int(round(life_row(el))), 0, LIFE_ROWS - 1);
	float f = texelFetch(life_far, ivec2(c, r), 0).r; vec3 q = life_eye + dir * exp2(f);
	return (q.y > -3.5 && log2(d) > f + 0.01) ? 0.0 : 1.0;      // the river is at -6.89 m
}

// Moves a far object 1.2 % of the way towards the eye (it shrinks by as much, too little to see), so the rough depth of the city surface does not swallow it.
vec3 life_closer(vec3 p, vec3 eye) { return mix(eye, p, 0.988); }

float life_hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
float life_hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float life_noise(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(life_hash2(i), life_hash2(i + vec2(1, 0)), f.x), mix(life_hash2(i + vec2(0, 1)), life_hash2(i + vec2(1, 1)), f.x), f.y); }

// A point along one of the paths of life_data.py: row = path, u = 0..1 along it.
vec3 life_at(sampler2D paths, float row, float u) {
	float x = clamp(u, 0.0, 1.0) * 1023.0; int i = int(floor(x)); int y = int(row + 0.5);
	return mix(texelFetch(paths, ivec2(i, y), 0).xyz, texelFetch(paths, ivec2(min(i + 1, 1023), y), 0).xyz, fract(x));
}
