shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Tide curls with Volt zigzags. A ring closes in; the pulse lands when it reaches the middle.

uniform vec4 water : source_color = vec4(0.2, 0.45, 0.88, 1.0);
uniform vec4 spark : source_color = vec4(0.9, 0.82, 1.0, 1.0);
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;
instance uniform float charge : hint_range(0.0, 1.0) = 0.0;

float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = floor(TIME * 12.0);
	float angle = atan(p.y, p.x);
	float a = angle / TAU + 0.5;
	float r = length(p);
	float edge = 0.92 + 0.035 * sin(angle * 7.0 + t * 0.2) + 0.03 * tri(a * 20.0 + t * 0.3);
	float border = step(edge - 0.06, r) * step(r, edge);
	float bolts = 0.0;
	for (int i = 0; i < 4; i++) {
		float ray = fract(float(i) * 0.25 + t * 0.013 + 0.05 * tri(r * 5.0 + t * (0.3 + float(i) * 0.17)));
		float d = abs(fract(a - ray + 0.5) - 0.5) * TAU * r;
		bolts = max(bolts, 1.0 - smoothstep(0.012, 0.03, d));
	}
	float ring = 1.0 - smoothstep(0.02, 0.05, abs(r - (1.0 - charge) * 0.9));
	float mark = clamp(border + bolts + ring * 0.8, 0.0, 1.0);
	ALBEDO = mix(water.rgb * (0.9 + 0.6 * charge * charge), spark.rgb, mark);
	ALPHA = step(r, edge) * mix(0.6, 0.97, mark) * strength;
}
