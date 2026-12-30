shader_type canvas_item;
render_mode unshaded;
// Lampornas ljus i låg upplösning. Strålen från varje punkt till lampan stegas genom skuggkartan.
uniform int count = 0;
uniform vec2 field = vec2(320.0, 180.0);
uniform vec4 lights[12];   // x, y, radie, halva konvinkeln (0 = runt om)
uniform vec4 cols[12];     // rgb, konens riktning
uniform sampler2D occ_tex : filter_linear, repeat_disable;
void fragment() {
	vec2 p = UV * field;
	vec3 sum = vec3(0.0);
	float jit = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
	for (int i = 0; i < count; i++) {
		vec4 l = lights[i];
		vec2 d = l.xy - p;
		float dist = length(d);
		if (dist >= l.z) continue;
		float a = 1.0 - dist / l.z;
		a *= a;
		if (l.w > 0.0) {
			float da = abs(mod(atan(-d.y, -d.x) - cols[i].w + PI, TAU) - PI);
			a *= smoothstep(l.w, l.w * 0.3, da) + 0.3 * smoothstep(5.0, 0.0, dist);
		}
		if (a < 0.004) continue;
		float vis = 1.0;
		if (dist > 9.0) {
			vec2 st = d / dist * (dist - 8.0) / 8.0;
			for (int k = 0; k < 8; k++) vis *= 1.0 - texture(occ_tex, (p + st * (float(k) + 0.3 + jit * 0.6) + d / dist * 3.0) / field).g * 0.5;
		}
		sum += cols[i].rgb * a * mix(0.3, 1.0, vis);
	}
	COLOR = vec4(sum, 1.0);
}
