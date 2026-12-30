shader_type canvas_item;
render_mode unshaded;
// Dammen (sea 0): plan spegling, main.gd ritar trädgården en gång till upp och ned. Havet i duellen (sea 1)
// speglar bara himlen och solen.
#include "res://shaders/inc.gdshaderinc"
uniform float sea = 0.0;
uniform vec3 top = vec3(0.2, 0.5, 0.9);
uniform vec3 hor = vec3(0.7, 0.85, 1.0);
uniform vec3 disc = vec3(1.0, 0.9, 0.5);
uniform float gloom = 0.0;
uniform float wind = 0.1;
uniform float rain = 0.0;
uniform vec4 rings[4];                // x, y, ålder, styrka
uniform sampler2D mirror_tex : filter_linear, repeat_disable;
uniform sampler2D water_n : filter_linear_mipmap, repeat_enable;
vec2 ring(vec2 d, float r, float w, float a) {
	float l = length(d) + 0.001;
	return d / l * sin((l - r) * 2.2) * smoothstep(w, 0.0, abs(l - r)) * a;
}
void fragment() {
	vec2 suv = SCREEN_UV;
	vec2 p = game(suv);
	float v = UV.y;
	float persp = mix(2.6, 1.0, v);
	vec2 q = vec2((p.x - 160.0) * mix(1.35, 1.0, v), (1.0 - v) * -34.0 + p.y * 1.4);
	float amp = 0.35 + abs(wind) * 0.9 + rain * 0.4;
	vec2 n = texture(water_n, q / vec2(64.0, 30.0) + vec2(TIME * 0.02 * sign(wind + 0.01), TIME * 0.013)).rg * 2.0 - 1.0;
	n += texture(water_n, q / vec2(27.0, 15.0) - vec2(TIME * 0.017, -TIME * 0.021)).rg * 2.0 - 1.0;
	n *= amp * (1.0 - snow * 0.8);
	if (sea < 0.5) {
		for (int i = 0; i < 4; i++)
			if (rings[i].w > 0.0) n += ring((p - rings[i].xy) * vec2(1.0, 3.2), rings[i].z * 26.0, 7.0, rings[i].w * exp(-rings[i].z * 1.6) * 1.3);
		if (rain > 0.0)
			for (int i = 0; i < 2; i++) {
				vec2 g = p * vec2(1.0, 3.0) / 13.0 + float(i) * vec2(0.37, 0.61);
				vec2 cell = floor(g);
				float h = fract(sin(dot(cell, vec2(41.3, 289.1)) + float(i) * 7.0) * 43758.5);
				float age = fract(TIME * 0.9 + h);
				float h2 = fract(sin(dot(cell, vec2(12.9, 78.2)) + floor(TIME * 0.9 + h)) * 43758.5);
				n += ring((fract(g) - vec2(0.3 + 0.4 * h2, 0.3 + 0.4 * h)) * 13.0, age * 4.5, 1.6, (1.0 - age) * rain * 1.2);
			}
	}
	vec3 L = texture(light_tex, suv).rgb;
	vec3 sky = mix(hor, top, clamp(v * 0.75 + n.y * 0.25, 0.0, 1.0));
	vec3 refl = sky;
	if (sea < 0.5) {
		vec2 muv = vec2(suv.x + n.x * 0.010 * (0.4 + v), clamp(v + n.y * 0.07 * (0.35 + v), 0.0, 1.0));
		float blur = 0.004 + 0.03 * v + snow * 0.05;
		vec4 m = texture(mirror_tex, muv) * 0.4 + texture(mirror_tex, muv + vec2(blur * 0.06, blur)) * 0.3 + texture(mirror_tex, muv - vec2(blur * 0.06, blur)) * 0.3;
		refl = sky * (1.0 - m.a) + m.rgb * (amb + sun * 0.55 + L * 0.7);
	}
	vec3 deep = mix(vec3(0.05, 0.17, 0.20), vec3(0.07, 0.24, 0.36), sea) * (amb + sun * 0.4);
	vec3 col = mix(deep, refl, mix(0.86, 0.60, v));
	// solgatan
	float gl = exp(-pow((p.x - sunp.x + n.x * 14.0) / (7.0 + 14.0 * v), 2.0)) * smoothstep(0.1, 0.75, n.y + n.x * 0.4 + 0.30);
	col += disc * gl * (1.0 - gloom) * 0.55;
	col += L * smoothstep(0.35, 0.8, n.y) * 0.8;
	col = mix(col, vec3(0.80, 0.88, 0.95) * (amb + sun * 0.4), snow * 0.45);             // is
	if (sea < 0.5) {
		float shore = 1.2 + texture(water_n, vec2(p.x / 40.0, 0.3)).r * 2.4;
		float d = p.y - 161.0 - shore;
		vec2 st = vec2(p.x / 5.0 + 0.5 * step(0.0, sin(p.x)), 0.0);
		float stone = 0.45 + 0.35 * texture(water_n, vec2(floor(p.x / 4.3) * 0.137, 0.5)).g + 0.2 * smoothstep(0.0, 0.35, abs(fract(p.x / 4.3) - 0.5) * -1.0 + 0.5);
		vec3 rock = vec3(0.62, 0.60, 0.57) * stone * smoothstep(0.0, 0.16, fract(p.x / 4.3)) * (amb + sun * 0.7 + L);
		col = mix(rock, col * mix(0.5, 1.0, smoothstep(0.0, 2.2, d)), smoothstep(-0.25, 0.25, d));
	}
	COLOR = vec4(col, 1.0);
}
