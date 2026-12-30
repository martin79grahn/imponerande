shader_type canvas_item;
render_mode unshaded;
// Himlen: skymningston, sol och måne som lyser, blinkande stjärnor och moln i två lager som solen lyser genom.
#include "res://shaders/inc.gdshaderinc"
uniform vec3 top = vec3(0.2, 0.5, 0.9);
uniform vec3 hor = vec3(0.7, 0.85, 1.0);
uniform vec3 disc = vec3(1.0, 0.9, 0.5);
uniform float night = 0.0;
uniform float gloom = 0.0;
uniform float drift = 0.0;
uniform float is_sun = 1.0;
uniform float flash = 0.0;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
float dens(vec2 q) {
	float a = texture(noise_tex, q / vec2(330.0, 150.0) + vec2(drift * 0.6, 0.0)).r;
	float b = texture(noise_tex, q / vec2(120.0, 62.0) + vec2(drift * 1.3, 0.31)).r;
	float c = texture(noise_tex, q / vec2(44.0, 27.0) + vec2(drift * 2.2, 0.7)).r;
	return a * 0.58 + b * 0.30 + c * 0.16;
}
void fragment() {
	vec2 p = game(SCREEN_UV);
	float k = clamp(p.y / 126.0, 0.0, 1.0);
	vec3 col = mix(top, hor, pow(k, 1.25));
	float ds = length(p - sunp);
	col *= mix(1.0, 0.86, is_sun * (1.0 - night));       // blå himmel ska inte glöda
	col += disc * exp(-ds / 34.0) * (1.0 - gloom) * mix(0.10, 0.22, is_sun);
	// stjärnor: högst en per ruta
	vec2 cell = floor(p / 9.0);
	vec2 rnd = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5);
	float sd = length(p - (cell + 0.15 + rnd * 0.7) * 9.0);
	float tw = 0.55 + 0.45 * sin(TIME * (1.0 + rnd.x * 3.0) + rnd.y * 40.0);
	col += vec3(1.0, 0.97, 0.88) * smoothstep(0.75, 0.1, sd) * step(0.45, rnd.y) * tw * smoothstep(0.2, 1.0, night) * (1.0 - k * 0.8);
	if (is_sun > 0.5) {
		col = mix(col, mix(disc, vec3(1.0), 0.35) * 1.4, smoothstep(8.6, 7.6, ds) * (1.0 - smoothstep(0.26, 0.42, gloom)));
	} else {
		float m = smoothstep(6.4, 5.7, ds) * smoothstep(4.6, 5.4, length(p - sunp - vec2(3.0, -2.0)));
		col = mix(col, vec3(1.05, 1.02, 0.86), m * (1.0 - gloom));
	}
	// moln
	vec2 q = vec2(p.x, p.y * (1.0 + k * 0.7));
	float d = dens(q);
	float cover = mix(0.60, 0.30, smoothstep(0.0, 0.65, gloom));
	float a = smoothstep(cover, cover + 0.16, d) * smoothstep(1.02, 0.7, k);
	a *= 1.0 - 0.75 * is_sun * (1.0 - smoothstep(0.26, 0.42, gloom)) * smoothstep(20.0, 6.0, ds);
	vec2 to = normalize(sunp - p + vec2(0.001));
	float lit = clamp((d - dens(q + to * 7.0)) * 3.2 + 0.5, 0.0, 1.0);
	vec3 white = mix(vec3(0.95, 0.96, 0.98), vec3(0.46, 0.49, 0.56), clamp(gloom * 1.35, 0.0, 1.0)) * mix(1.0, 0.22, night);
	white = mix(white, white * (hor * 0.55 + 0.6), 0.6);
	vec3 cl = mix(white * mix(vec3(0.66, 0.70, 0.80), top, 0.25), white, lit);
	cl += disc * exp(-ds / 46.0) * (1.0 - gloom) * is_sun * 0.22 * (1.0 - a * 0.5);   // silverkant mot solen
	col = mix(col, cl, a * 0.93);
	COLOR = vec4(col + flash * vec3(0.45, 0.48, 0.6), 1.0);
}
