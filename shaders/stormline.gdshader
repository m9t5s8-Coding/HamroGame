shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Gale sweeps carrying Volt.

uniform vec4 wind : source_color = vec4(0.45, 0.7, 0.78, 1.0);
uniform vec4 spark : source_color = vec4(0.88, 0.78, 1.0, 1.0);
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;
instance uniform float charge : hint_range(0.0, 1.0) = 0.0;

float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = floor(TIME * 12.0) / 12.0;
	float a = atan(p.y, p.x);
	float r = length(p);
	float sweep = fract((a + r * 5.0 + 0.5 * tri(r * 6.0 + t * 3.0) - t * 8.0) / TAU * 4.0);
	float stroke = smoothstep(0.7, 0.75, sweep) * (1.0 - smoothstep(0.86, 0.9, sweep));
	float eye = 1.0 - smoothstep(0.1 + 0.25 * charge, 0.13 + 0.25 * charge, r);
	float mark = clamp(stroke + step(0.94, r) + eye, 0.0, 1.0);
	ALBEDO = mix(wind.rgb, spark.rgb, mark);
	ALPHA = step(r, 1.0) * mix(0.4, 0.95, mark) * strength;
}
