shader_type canvas_item;
render_mode unshaded;
// Grässtrån och blommor. Varje strå räknar ut sin plats från INSTANCE_ID, och böjer sig i vinden.
#include "res://shaders/inc.gdshaderinc"
uniform float count = 900.0;
uniform vec2 span = vec2(150.0, 160.0);
uniform vec2 tall = vec2(2.6, 5.0);
uniform float wind = 0.1;
uniform float road = 0.0;
uniform float flowers = 0.06;
varying flat vec3 tint;
varying flat float kind;
float h(float n) { return fract(sin(mod(n, 991.0) * 12.9898 + 3.1) * 43758.5453); }
void vertex() {
	float id = float(INSTANCE_ID);
	float k = id / count;
	float a = h(id * 1.31 + floor(id / 991.0) * 17.0);
	vec2 foot = vec2(a * (field.x + 8.0) - 4.0, mix(span.x, span.y, k));
	kind = step(1.0 - flowers, h(id * 2.7 + 5.0));
	float ht = mix(tall.x, tall.y, k) * (0.55 + 0.75 * h(id * 3.9));
	float up = 0.5 - VERTEX.y;                       // 1 i toppen
	float gust = sin(TIME * (2.0 + abs(wind) * 5.0) - foot.x * 0.07 + a * 1.5) * (0.12 + abs(wind) * 0.35);
	float lean = (h(id * 5.1) - 0.5) * 0.9 + wind * 1.3 + gust;
	float w = kind > 0.5 ? 2.4 : 1.0;
	vec2 v = vec2(VERTEX.x * w, -up * ht);
	v.x += lean * up * up * ht * 0.55;
	v.y += abs(lean) * up * ht * 0.12;
	VERTEX = v + foot;
	vec3 pal[3] = { vec3(1.0, 0.98, 0.94), vec3(1.0, 0.84, 0.22), vec3(0.62, 0.48, 0.98) };
	vec3 g = mix(vec3(0.20, 0.46, 0.12), vec3(0.50, 0.76, 0.24), h(id * 7.7));
	g = mix(g, vec3(0.90, 0.94, 1.0), snow * 0.6);
	vec2 q = foot / field;
	vec3 L = textureLod(light_tex, clamp(q, vec2(0.0), vec2(1.0)), 0.0).rgb;
	tint = (kind > 0.5 ? pal[INSTANCE_ID % 3] : g) * (amb + sun * 0.75 + L * 0.9);
	if (road > 0.5 && foot.y < 131.0) VERTEX = vec2(-50.0);
}
void fragment() {
	float up = 1.0 - UV.y;
	float x = abs(UV.x * 2.0 - 1.0);
	float blade = smoothstep(1.0, 0.75, x / max(1.0 - up * up, 0.02));
	vec3 c = tint * mix(0.55, 1.12, up);
	if (kind > 0.5) {
		vec2 q = vec2((UV.x - 0.5) * 2.4, (UV.y - 0.24) * 4.2);
		float r = length(q);
		float pet = 0.75 + 0.25 * cos(atan(q.y, q.x) * 5.0);
		float fl = smoothstep(pet + 0.12, pet - 0.05, r);
		float stem = smoothstep(0.13, 0.06, abs(UV.x - 0.5)) * step(0.24, UV.y);
		c = mix(vec3(0.24, 0.46, 0.14) * (amb + sun * 0.5), mix(tint, vec3(1.0, 0.75, 0.2) * (amb + sun * 0.6), smoothstep(0.34, 0.22, r)), fl);
		blade = max(fl, stem);
	}
	COLOR = vec4(c, blade);
}
