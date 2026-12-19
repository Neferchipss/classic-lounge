// The 360 degree picture of the far world (scripts/backdrop.gd). Needs look.gdshaderinc first.
global uniform samplerCube view;
global uniform float view_mix; // 0 = the real world, 1 = the picture
vec3 view_at(vec3 dir) { return texture(view, dir).rgb; }
