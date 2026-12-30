// Delas av alla ytor. Koordinater: spelets (320 x 180), p = SCREEN_UV * field - vec2(ox, 0).
uniform vec2 field = vec2(320.0, 180.0);
uniform float ox = 0.0;
uniform vec3 amb = vec3(0.7);
uniform vec3 sun = vec3(0.6);
uniform vec2 sunp = vec2(160.0, 20.0);
uniform float snow = 0.0;
uniform float wet = 0.0;
uniform sampler2D light_tex : filter_linear, repeat_disable;   // lamporna
uniform sampler2D occ_tex : filter_linear, repeat_disable;     // r = hus och träd, g = figurer och studsmattor

vec2 game(vec2 suv) { return suv * field - vec2(ox, 0.0); }
vec3 sundir(vec2 p) { vec2 d = sunp - p; d /= length(d) + 30.0; return normalize(vec3(d.x, -d.y, 0.75)); }
float lum(vec2 uv) { return dot(texture(light_tex, uv).rgb, vec3(0.35, 0.45, 0.2)); }
vec2 toward_lamp(vec2 uv) {
	vec2 px = 4.0 / field;
	vec2 g = vec2(lum(uv + vec2(px.x, 0.0)) - lum(uv - vec2(px.x, 0.0)), lum(uv - vec2(0.0, px.y)) - lum(uv + vec2(0.0, px.y)));
	return g / (length(g) + 0.02);
}
// Diffust och blankt ljus från solen och lamporna på en yta med normal n (y uppåt).
vec3 shade(vec3 base, vec3 n, float ao, float rough, vec3 L, vec2 lamp, vec2 p) {
	vec3 s = sundir(p);
	float d = max(dot(n, s), 0.0);
	float h = pow(max(dot(n, normalize(s + vec3(0.0, 0.0, 1.0))), 0.0), mix(60.0, 6.0, rough));
	vec3 c = base * ao * (amb + sun * d + L * max(0.8 + dot(n.xy, lamp) * 0.9, 0.0));
	return c + (sun + L * 0.6) * h * (1.0 - rough) * 0.35;
}
