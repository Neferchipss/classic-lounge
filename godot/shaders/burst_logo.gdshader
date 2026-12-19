shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
#include "res://shaders/close_up.gdshaderinc"
// The logo made of the two drinks. Every letter comes out of the splash as a drop, stretches into its shape and turns from wet colour to white enamel. The plate is a pool that spreads, with bubbles rising in it.
uniform float plate = 0.0;
uniform float drop = 0.0;		// 1 = this is a round drop (its own little ball), 0 = a letter
uniform float wet = 0.0;		// letters: 1 = still covered in the drink, 0 = white
uniform float side = 0.0;		// which drink: 0 = ruby, 1 = gold
uniform float pool = 1.0;		// plate: how far the liquid has spread, 0 to 1
uniform float since = 0.0;
varying vec3 at; varying vec3 nn; varying vec3 wpos; varying vec3 wn;
const vec3 RUBY = vec3(0.36, 0.004, 0.022); const vec3 GOLD = vec3(0.60, 0.27, 0.016);
float hash1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }		// no sine: that one jumps between cells
float grain(vec2 q) { vec2 i = floor(q), f = fract(q); f = f * f * (3.0 - 2.0 * f); return mix(mix(hash1(i), hash1(i + vec2(1, 0)), f.x), mix(hash1(i + vec2(0, 1)), hash1(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	vec3 p = VERTEX, n = NORMAL;
	if (plate < 0.5 && drop > 0.0) {
		p *= 1.0 + 0.09 * sin(n.x * 4.0 + since * 17.0 + side * 2.0) * sin(n.y * 3.0 - since * 13.0);		// wobbles as it flies
	}
	VERTEX = p; NORMAL = n;
	at = p; nn = n; wpos = (MODEL_MATRIX * vec4(p, 1.0)).xyz; wn = (MODEL_MATRIX * vec4(n, 0.0)).xyz;
}
// small bubbles rising: ring of light round a darker middle
float bubbles(vec2 p, float size, float speed, float seed) {
	vec2 g = vec2(p.x, p.y - since * speed) / size; vec2 i = floor(g); float h = hash1(i + seed); if (h < 0.55) return 0.0;
	vec2 c = vec2(0.3 + 0.4 * hash1(i + seed + 3.1), 0.3 + 0.4 * hash1(i + seed + 7.7)); float r = 0.10 + 0.14 * hash1(i + seed + 5.3);
	float d = length(fract(g) - c) / r; return (smoothstep(1.15, 0.92, d) * smoothstep(0.45, 0.95, d) + 0.9 * smoothstep(0.35, 0.10, length(fract(g) - c - vec2(-0.3, 0.35) * r) / r)) * (h - 0.4);
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos), n = normalize(wn);
	float front = smoothstep(0.5, 1.0, nn.z), rim = 0.0; vec3 base; float gloss = 0.08;
	if (plate > 0.5) {
		float far = length(at.xy * vec2(1.0, 1.9)) + (grain(at.xy * 14.0 + since * 0.8) - 0.5) * 0.10 * (1.0 - smoothstep(0.85, 1.0, pool));		// the edge of the pool runs ahead in tongues
		float edge = pool * 0.46 - far; if (edge < 0.0) discard;
		rim = smoothstep(0.012, 0.0, edge) * step(pool, 0.995);
		vec2 w = at.xy * vec2(5.0, 9.0); float flow = grain(w + vec2(grain(w * 1.3 + since * 0.22), grain(w * 1.1 - since * 0.17)) * 2.4);
		base = mix(GOLD * 0.80, RUBY, smoothstep(-0.30, -0.02, at.x + (flow - 0.5) * 0.30));
		base *= 0.72 + 0.5 * flow;
		base += mix(vec3(1.0, 0.72, 0.30), vec3(1.0, 0.30, 0.28), smoothstep(-0.2, 0.1, at.x)) * (bubbles(at.xy, 0.030, 0.012, 1.0) + 0.7 * bubbles(at.xy, 0.016, 0.008, 9.0)) * 0.35 * front;
		n = normalize(n + vec3(dFdx(flow), dFdy(flow), 0.0) * 1.2 * front + vec3(0.0, 1.0, 0.0) * rim * 0.8);
	} else {
		float line = wet * 1.5 - 0.25 + (grain(at.xy * 30.0) - 0.5) * 0.25; float y = clamp(at.y / 0.13 + 0.5, 0.0, 1.0);		// the drink runs off downwards
		float cover = smoothstep(line + 0.06, line - 0.06, y); if (wet <= 0.0) cover = 0.0;
		base = mix(vec3(1.05, 1.02, 0.98), mix(RUBY, GOLD, side) * 1.1, max(cover, drop));
		gloss = mix(0.08, 0.03, cover);
	}
	float nv = clamp(dot(n, v), 0.30, 1.0);
	vec3 wall = base * mix(vec3(0.30, 0.24, 0.23), vec3(0.35), plate) * (0.8 + 0.6 * nn.y);
	vec3 c = mix(wall, base, max(front, drop));
	if (drop > 0.5) c = base * (0.22 + 0.55 * nv * nv) + base * 1.5 * smoothstep(0.1, -0.9, n.y) * (1.0 - nv * 0.6);		// deep in the middle, light gathers low down
	float f = 0.04 + 0.96 * pow(1.0 - nv, 5.0); float liquid = max(plate, max(drop, wet));
	c += probe(reflect(-v, n), gloss) * mix(mix(0.10, f * 0.5 + 0.02, front), f + 0.10, liquid * 0.8);
	c += vec3(0.9, 0.95, 1.0) * pow(max(dot(reflect(-v, n), normalize(vec3(0.1, 0.9, 0.35))), 0.0), 50.0) * 0.8 * liquid;
	float sweep = (at.x + at.y * 0.5) * mix(6.0, 1.6, plate) - (since - 1.9) * 1.5;
	c += vec3(0.95, 0.97, 1.0) * (exp(-sweep * sweep * 22.0) * mix(0.28, 0.0, max(plate, drop)) * step(0.1, since) + base * rim * 1.2);
	ALBEDO = to_screen(c);
}
