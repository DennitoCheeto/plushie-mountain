shader_type canvas_item;
// A squishy gel body: wobbling outline, lit from inside, wet highlight.

uniform vec4 tint : source_color = vec4(0.25, 0.92, 0.8, 1.0);
uniform float wobble = 0.0;
uniform float phase = 0.0;
uniform float flash = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float t = TIME * 7.0 + phase;
	float r = 0.80 + 0.012 * sin(a * 2.0 + t * 0.6)
		+ wobble * (0.07 * sin(a * 3.0 + t * 2.2) + 0.045 * sin(a * 5.0 - t * 2.9));
	// Gravity: wider and flatter at the bottom.
	vec2 q = p;
	if (q.y > 0.0) {
		q.y *= 1.0 + 0.22 * q.y;
		q.x *= 0.95;
	} else {
		q.x *= 1.0 - 0.12 * q.y;
	}
	float d = length(q) / r;
	float aa = fwidth(d) * 1.2;
	float body = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);

	vec3 deep = tint.rgb * vec3(0.36, 0.42, 0.62);
	float core = 1.0 - smoothstep(0.0, 1.05, length(q - vec2(0.08, 0.28)) / r);
	vec3 col = mix(deep, tint.rgb, 0.35 + 0.65 * core);
	col += vec3(0.35, 0.38, 0.25) * core * core;
	float rim = smoothstep(0.70, 1.0, d);
	col = mix(col, mix(tint.rgb, vec3(1.0), 0.45), rim * (0.45 + 0.4 * smoothstep(-0.2, 0.9, p.y)));
	vec2 h = (p - vec2(-0.30, -0.43)) * mat2(vec2(0.82, -0.57), vec2(0.57, 0.82));
	col = mix(col, vec3(1.0), (1.0 - smoothstep(0.85, 1.1, length(h / vec2(0.22, 0.11)))) * 0.9);
	col = mix(col, vec3(1.0), (1.0 - smoothstep(0.03, 0.06, length(p - vec2(-0.52, -0.17)))) * 0.85);
	col = mix(col, vec3(1.0), flash);
	COLOR = vec4(col, body * 0.97);
}
