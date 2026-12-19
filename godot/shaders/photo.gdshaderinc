// Colours taken from our pictures are finished photos. This leans them to our sky and undoes the game's ACES, same as city_dots.gdshader, so dots and geometry match.
const mat3 ODT_INV = mat3(vec3(0.643038, 0.059269, 0.005962), vec3(0.311187, 0.931436, 0.063929), vec3(0.045775, 0.009295, 0.930118));
const mat3 RRT_INV = mat3(vec3(1.764741, -0.147028, -0.036337), vec3(-0.675778, 1.160252, -0.162436), vec3(-0.088963, -0.013224, 1.198773));
float fit(float v) { return (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.432951) + 0.238081); }
vec3 before_aces(vec3 c) {
	vec3 y = clamp(ODT_INV * (c * fit(1.8)), vec3(0.0), vec3(0.97));
	vec3 a = 1.0 - 0.983729 * y; vec3 b = 0.0245786 - 0.432951 * y;
	return max(RRT_INV * ((-b + sqrt(b * b + 4.0 * a * (0.000090537 + 0.238081 * y))) / (2.0 * a)) / 1.8, vec3(0.0));
}
vec3 to_linear(vec3 c) { return mix(c / 12.92, pow((max(c, vec3(0.0)) + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 photo_back(vec3 c) { return to_screen(before_aces(to_linear(c))); } // a finished picture of the game, shown as it is
// c = picture colour (0..1 as stored in the file), at = where it is in the world
vec3 photo_out(vec3 c, vec3 at) {
	vec3 col = to_linear(min(c, vec3(1.0)));
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	float lamp = smoothstep(0.15, 0.45, col.r - col.b * 0.8);
	vec2 d = normalize(at.xz + vec2(0.001));
	vec3 g = col * mix(vec3(0.90, 0.95, 1.22), vec3(1.30, 0.97, 0.82), smoothstep(-0.8, 0.9, dot(d, vec2(-0.5, -0.8660254))));
	g *= lum / max(dot(g, vec3(0.2126, 0.7152, 0.0722)), 1e-5);
	col = mix(col, g, 1.0 - lamp);
	return to_screen(before_aces(col));      // needs look.gdshaderinc
}
