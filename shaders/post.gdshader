shader_type canvas_item;
render_mode unshaded;
// Bloom från skärmens suddade mipnivåer, sedan färggraderingen: en 3D-LUT för tiden på dygnet.
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler3D lut : filter_linear, repeat_disable;
uniform sampler3D lut_next : filter_linear, repeat_disable;
uniform float lut_k = 0.0;
uniform float bloom = 1.0;
uniform float sat = 1.0;
uniform float hurt = 0.0;
uniform float vig = 0.3;
void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE;
	vec2 uv = SCREEN_UV;
	vec3 c = textureLod(screen, uv, 0.0).rgb;
	vec3 b = vec3(0.0);
	for (int i = 0; i < 3; i++) {
		float lod = 2.0 + float(i) * 1.5;
		vec2 o = px * exp2(lod) * 0.8;
		vec3 s = textureLod(screen, uv + vec2(o.x, o.y * 0.4), lod).rgb + textureLod(screen, uv + vec2(-o.x * 0.4, o.y), lod).rgb
			+ textureLod(screen, uv + vec2(-o.x, -o.y * 0.4), lod).rgb + textureLod(screen, uv + vec2(o.x * 0.4, -o.y), lod).rgb;
		s *= 0.25;
		float m = max(s.r, max(s.g, s.b));
		float mn = min(s.r, min(s.g, s.b));
		// mättat ljus glöder tidigt (lampor, solen), vit färg måste vara riktigt ljus
		float key = m + (m - mn) * 0.22;
		float thr = 1.0 - float(i) * 0.06;
		b += s * smoothstep(thr, thr + 0.3, key) * (0.3 - float(i) * 0.04);
	}
	c += b * bloom;
	c = c / (1.0 + max(c - 0.85, 0.0) * 0.7);
	c = mix(vec3(dot(c, vec3(0.3, 0.59, 0.11))), c, sat);
	c = mix(c, c * vec3(1.2, 0.74, 0.74), hurt);
	vec2 e = UV - 0.5;
	c *= 1.0 - vig * smoothstep(0.25, 0.75, dot(e, e) * 1.6);
	vec3 k = clamp(c, 0.0, 1.0) * (16.0 / 17.0) + 0.5 / 17.0;
	COLOR = vec4(mix(texture(lut, k).rgb, texture(lut_next, k).rgb, lut_k), 1.0);
}
