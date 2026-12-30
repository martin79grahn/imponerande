shader_type canvas_item;
render_mode unshaded;
// Volymetriskt solljus (eller månljus): från varje punkt stegar vi mot solen och räknar hur mycket som är fritt.
uniform vec2 field = vec2(320.0, 180.0);
uniform float ox = 0.0;
uniform vec2 sunp = vec2(160.0, 20.0);
uniform vec3 beam = vec3(0.0);
uniform sampler2D occ_tex : filter_linear, repeat_disable;
uniform sampler2D noise_tex : filter_linear, repeat_enable;
void fragment() {
	vec2 p = UV * field;
	vec2 s = sunp + vec2(ox, 0.0);
	vec2 d = s - p;
	float dist = length(d);
	float jit = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	float open = 0.0;
	float w = 0.0;
	for (int k = 0; k < 22; k++) {
		float t = (float(k) + jit) / 22.0;
		vec2 q = (p + d * t) / field;
		float in_view = step(0.0, q.y) * step(0.0, q.x) * step(q.x, 1.0);
		vec2 o = texture(occ_tex, q).rg * in_view;
		float weight = 1.0 - t * 0.6;
		open += (1.0 - max(o.r, o.g)) * weight;
		w += weight;
	}
	open /= w;
	float ang = atan(d.y, d.x);
	float streak = texture(noise_tex, vec2(ang * 0.9, TIME * 0.008)).r * 0.6 + texture(noise_tex, vec2(ang * 2.7, 0.4 - TIME * 0.013)).r * 0.5;
	float fall = exp(-dist / 95.0) + 0.20 * exp(-dist / 260.0);
	COLOR = vec4(beam * pow(open, 2.2) * fall * smoothstep(0.15, 0.95, streak + 0.28), 1.0);
}
