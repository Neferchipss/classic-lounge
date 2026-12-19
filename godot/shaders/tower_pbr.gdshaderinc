#include "res://shaders/look.gdshaderinc"
#include "res://shaders/surface.gdshaderinc"
// Textured tower: colour, normal and packed (shade, roughness, metal) pictures. COLOR.a = how open the spot is (big shade, from scripts/tower_to_godot.py).
uniform sampler2D bc : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0); // a = how far this plain colour replaces the picture
uniform float gain = 1.0;
uniform float lamps = 1.0;      // the tower's own gold lighting, 0 = off
uniform float flat_rough = 0.0; // above 0: no pictures at all, this roughness
uniform float rough_mul = 1.0;  // below 1 = glossier than the picture says
uniform float metal = 0.0;
uniform float self_light = 0.0; // above 0: the light is stored in the vertex colour (lift shafts), nothing else lights it
uniform float emit = 0.0;
uniform float bump = 1.0;
uniform vec3 paint_mul = vec3(1.0); // moves the paint colour of the picture (1,1,1 = as it is)
uniform float facade = 0.0;     // 1 = big red walls (first-floor restaurant) get frames and lit windows
uniform float rust = 0.0;       // rust where dirt sits
uniform float grime = 1.0;      // dirt in sheltered spots and uneven paint over metres
global uniform float sky_turn;   // see sky.gdshader
global uniform float tower_gold; // 1 = the evening lighting as seen from outside (the opening), 0 = plain iron with pools of lamp light (the ride)
vec3 turned(vec3 d) { float c = cos(sky_turn); float s = sin(sky_turn); return vec3(d.x * c + d.z * s, d.y, d.z * c - d.x * s); }
#ifdef LIGHT
#include "res://shaders/photo.gdshaderinc"
#include "res://shaders/view.gdshaderinc"
uniform float stay = 0.0; // 1 = this part stays real when the far world becomes a picture
varying vec3 lit; varying vec3 shine; varying vec3 to;
void vertex() {
	vec3 p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 v = normalize(CAMERA_POSITION_WORLD - p);
	vec3 n = normalize(MODEL_NORMAL_MATRIX * NORMAL); if (dot(n, v) < 0.0) n = -n;
	to = -v;
	float open = COLOR.a; float rough = flat_rough > 0.0 ? flat_rough : 0.62;
	vec3 gold = vec3(1.0, 0.62, 0.27) * lamps;
	vec3 dif = vec3(0.0); vec3 spec = vec3(0.0);
	if (self_light <= 0.0 && lamps > 0.0) flood(p, n, v, rough, dif, spec);
	float shade = open * open * 0.85;
	vec3 l = sky_fill(turned(n)) * 1.75 * shade + vec3(0.62, 0.30, 0.17) * max(dot(turned(n), normalize(SUN + vec3(0.0, 0.12, 0.0))), 0.0) * shade * 0.9
		+ gold * (dif * mix(open, 1.0, 0.3) + 0.015 * shade) * 0.85 + vec3(1.0, 0.66, 0.34) * (deck(p, n) * 0.55 * shade);
	vec3 in_ = normalize(vec3(-p.x, -6.0 - p.y * 0.06, -p.z)); float inner = max(dot(n, in_), 0.0);
	l += gold * tower_gold * (dif * 1.6 + 0.16 + 0.75 * inner * inner) * mix(0.45, 1.0, open) * 0.85;
	if (self_light > 0.0) l = COLOR.rgb * self_light;
	l *= mix(1.0, 0.92, grime) * mix(vec3(1.0), vec3(0.47, 0.45, 0.43), clamp((1.0 - open) * 1.25, 0.0, 1.0) * grime * 0.8);
	lit = l; shine = probe(turned(reflect(-v, n)), rough) * mirrored(vec3(0.04), rough, max(dot(n, v), 0.05)) * shade;
}
void fragment() {
	vec3 paint = as_light(tint.rgb); vec3 a = self_light > 0.0 ? paint : paint * COLOR.rgb;
	if (flat_rough <= 0.0) a = mix(as_light(texture(bc, UV).rgb) * (self_light > 0.0 ? paint : COLOR.rgb), a, tint.a) * paint_mul;
	ALBEDO = to_screen(a * gain * lit * (1.0 - metal * 0.5) + shine + paint * emit);
	float k = view_mix * (1.0 - stay);
	if (k > 0.0) ALBEDO = mix(ALBEDO, photo_back(view_at(to)), k);
}
#else
varying vec3 wpos;
varying vec3 wn;
varying vec3 wt;
varying vec3 wb;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = MODEL_NORMAL_MATRIX * NORMAL;
	wt = MODEL_NORMAL_MATRIX * TANGENT;
	wb = MODEL_NORMAL_MATRIX * BINORMAL;
}
void fragment() {
	vec3 v = normalize(CAMERA_POSITION_WORLD - wpos);
	vec3 n = normalize(wn);
	float side = dot(n, v) < 0.0 ? -1.0 : 1.0;
	vec3 paint = as_light(tint.rgb);
	vec3 a = paint * COLOR.rgb;
	vec3 s = vec3(1.0, flat_rough, metal);
	float open = COLOR.a;
	vec3 kept = COLOR.rgb;
	float frieze = smoothstep(50.2, 51.0, wpos.y) * smoothstep(56.4, 55.6, wpos.y) * step(32.5, max(abs(wpos.x), abs(wpos.z))) * min(tower_gold, 1.0); // the plate band under the first floor: its stored shade is black, in the evening it is lit
	open = max(open, 0.7 * frieze);
	if (self_light > 0.0) a = paint;
	if (flat_rough <= 0.0) {
		a = mix(as_light(texture(bc, UV).rgb) * (self_light > 0.0 ? paint : COLOR.rgb), a, tint.a);
		s = texture(orm, UV).rgb;
		s.b = max(s.b, metal);
		vec2 t = (texture(nrm, UV).xy * 2.0 - 1.0) * bump;
		n = normalize(n * sqrt(max(1.0 - dot(t, t), 0.05)) + wt * t.x + wb * t.y);
		a *= paint_mul;
		float patchy = (texture(orm, vec2(wpos.x + wpos.z, wpos.y * 0.45) * 0.11).g - 0.55) * 3.0;
		float big = patches(wpos * vec3(0.45, 0.22, 0.45));                        // some parts were painted earlier than others
		float run = patches(wpos * vec3(5.0, 0.35, 5.0));                          // rain runs down
		float dirt = clamp((1.0 - open) * 1.25 + patchy * 0.35 + (run - 0.5) * 0.55 - 0.10, 0.0, 1.0) * grime;
		a *= mix(1.0, 0.76 + 0.48 * big, grime) * mix(vec3(1.0), vec3(0.34, 0.31, 0.29), dirt * 0.8);
		a = mix(a, vec3(0.105, 0.040, 0.016), rust * smoothstep(0.62, 0.92, run * 0.6 + dirt * 0.5 + (0.9 - s.r) * 0.5));
		s.g = clamp(s.g * rough_mul + patchy * 0.07 * grime + dirt * 0.22, 0.12, 1.0);
	}
	vec3 inside = vec3(0.0);
	if (facade > 0.0 && abs(n.y) < 0.5 && kept.r > kept.g * 2.5) {
		float along = abs(n.x) > abs(n.z) ? wpos.z : wpos.x;
		vec2 q = vec2(along / 1.5, (wpos.y - 57.05) / 2.9);
		vec2 w = max(fwidth(q), vec2(0.0001));
		vec2 e = abs(fract(q - 0.5) - 0.5) * vec2(1.5, 2.9) ;                  // metres to the nearest frame line
		vec2 bar = 1.0 - smoothstep(vec2(0.05, 0.11), vec2(0.06, 0.13) + w * vec2(1.5, 2.9), e);
		float frame = clamp(max(bar.x, bar.y), 0.0, 1.0);
		float lit = hash3(vec3(floor(q), 3.0));
		float depth = 0.45 + 0.55 * fract(q.y);                                // ceiling lamps: brighter towards the top
		inside = vec3(1.0, 0.50, 0.17) * (0.022 + 0.040 * lit) * depth * depth * (1.0 - frame);
		a = mix(vec3(0.012, 0.012, 0.016), a * 0.8, frame);
		s.g = mix(0.08, 0.5, frame);
	}
	if (facade > 0.0 && n.y > 0.5 && kept.r > kept.g * 2.5) {              // the restaurant's roof: grey-brown sheet metal with seams
		float seam = abs(fract(wpos.x / 0.9) - 0.5) * 0.9;
		float line = 1.0 - smoothstep(0.02, 0.03 + max(fwidth(wpos.x), 0.0001), seam);
		a = vec3(dot(a, vec3(0.4, 0.4, 0.2))) * vec3(1.0, 0.86, 0.76) * (1.0 - 0.45 * line);
	}
	n *= side;
	a *= gain;
	float rough = calm(s.g, n);
	vec3 gold = vec3(1.0, 0.62, 0.27) * lamps;
	vec3 dif = vec3(0.0);
	vec3 spec = vec3(0.0);
	if (self_light <= 0.0) flood(wpos, n, v, rough, dif, spec);
	float shade = open * open * s.r;
	float key = max(dot(turned(n), normalize(SUN + vec3(0.0, 0.12, 0.0))), 0.0); // the glow on the horizon gives the faces that look at it a warm edge
	vec3 light = sky_fill(turned(n)) * 1.75 * shade + vec3(0.62, 0.30, 0.17) * key * shade * 0.9 + gold * (dif * mix(open, 1.0, 0.3) + 0.015 * shade) * s.r + vec3(1.0, 0.66, 0.34) * (deck(wpos, n) * 0.55 * shade);
	if (tower_gold > 0.0) {                                                 // lamps inside the iron shine up and out: inner sides glow, outer faces catch the rest
		vec3 in_ = normalize(vec3(-wpos.x, -6.0 - wpos.y * 0.06, -wpos.z));
		float inner = max(dot(n, in_), 0.0);
		float uneven = 0.65 + 0.7 * patches(wpos * vec3(0.16, 0.10, 0.16));
		light += gold * tower_gold * (dif * 1.6 + (0.16 + 0.75 * inner * inner) * uneven) * mix(0.45, 1.0, open) * s.r;
		light += gold * tower_gold * frieze * 0.42 * smoothstep(57.5, 50.5, wpos.y);
	}
	light *= 1.0 - 0.62 * min(tower_gold, 1.0) * smoothstep(58.5, 60.0, wpos.y) * step(wpos.y, 70.0) * step(30.5, max(abs(wpos.x), abs(wpos.z))); // the thin roof round the first floor stays quiet
	if (self_light > 0.0) { light = kept * self_light * s.r; shade = clamp(dot(kept, vec3(3.0)), 0.0, 0.6); }
	vec3 f0 = mix(vec3(0.04), a, s.b);
	vec3 shine = probe(turned(reflect(-v, n)), rough) * mirrored(f0, rough, max(dot(n, v), 0.001)) * shade + gold * spec * f0 * open;
	ALBEDO = to_screen(haze(a * (1.0 - s.b) * light + shine + paint * emit + inside, wpos, CAMERA_POSITION_WORLD, 0.00012));
}
#endif
