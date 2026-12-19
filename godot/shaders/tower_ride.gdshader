shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
// The tower from the lift in the headset browser: one picture and the light stored in the corners (tools/pack_ride_tower), nothing to work out.
#include "res://shaders/look.gdshaderinc"
#include "res://shaders/photo.gdshaderinc"
#include "res://shaders/view.gdshaderinc"
uniform sampler2D bc : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float gain = 1.0;
uniform float flat_rough = 0.0;
uniform float metal = 0.0;
uniform float emit = 0.0;
uniform vec3 paint_mul = vec3(1.0);
uniform float self_light = 0.0;
uniform float facade = 0.0; // 1 = has the first-floor restaurant: windows on its walls, seams on its roof (as in tower_pbr.gdshaderinc)
uniform float stay = 0.0; // 1 = this part stays real when the far world becomes a picture
varying vec3 lit; varying vec3 to; varying float kind;
float hash2(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5); }
void vertex() { kind = COLOR.a; lit = COLOR.rgb * COLOR.rgb * 4.4 * gain * (1.0 - metal * 0.5); to = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD; }
void fragment() {
	vec3 paint = as_light(tint.rgb); vec3 a = paint;
	if (flat_rough <= 0.0) a = mix(as_light(texture(bc, UV).rgb) * (self_light > 0.0 ? paint : vec3(1.0)), paint, tint.a) * paint_mul;
	vec3 c = a * lit + paint * emit;
	if (facade > 0.0) {
		vec3 p = to + CAMERA_POSITION_WORLD; vec3 nx = dFdx(p); vec3 ny = dFdy(p); vec3 n = abs(cross(nx, ny));
		if (kind < 0.25) {
			vec2 q = vec2((n.x > n.z ? p.z : p.x) / 1.5, (p.y - 57.05) / 2.9); vec2 w = vec2(n.x > n.z ? abs(nx.z) + abs(ny.z) : abs(nx.x) + abs(ny.x), abs(nx.y) + abs(ny.y));
			vec2 bar = 1.0 - smoothstep(vec2(0.05, 0.11), vec2(0.06, 0.13) + w, abs(fract(q - 0.5) - 0.5) * vec2(1.5, 2.9));
			float frame = max(bar.x, bar.y); float depth = 0.45 + 0.55 * fract(q.y);
			c = c * 0.8 * frame + (vec3(0.004, 0.004, 0.007) + vec3(1.0, 0.50, 0.17) * (0.022 + 0.040 * hash2(floor(q))) * depth * depth) * (1.0 - frame);
		} else if (kind < 0.75) {
			float seam = abs(fract(p.x / 0.9) - 0.5) * 0.9;
			c = vec3(dot(a, vec3(0.4, 0.4, 0.2))) * lit * 2.4 * (1.0 - 0.45 * (1.0 - smoothstep(0.02, 0.03 + abs(nx.x) + abs(ny.x), seam)));
		}
	}
	vec3 o = to_screen(c);
	float k = view_mix * (1.0 - stay);
	if (k > 0.0) o = mix(o, photo_back(view_at(to)), k);
	ALBEDO = o;
}
