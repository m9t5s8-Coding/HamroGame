shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Volt speaks in zigzags, so it never relies on colour alone.

uniform vec4 colour : source_color = vec4(0.72, 0.55, 1.0, 1.0);
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;

float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = floor(TIME * 12.0);
	float a = atan(p.y, p.x) / TAU + 0.5;
	float r = length(p);
	float edge = 0.86 + 0.1 * tri(a * 14.0 + t * 0.37);
	float border = step(edge - 0.07, r) * step(r, edge);
	float bolts = 0.0;
	for (int i = 0; i < 3; i++) {
		float ring = 0.22 + 0.22 * float(i) + 0.07 * tri(a * (7.0 + float(i) * 4.0) + t * (0.31 + float(i) * 0.23));
		bolts = max(bolts, 1.0 - smoothstep(0.015, 0.03, abs(r - ring)));
	}
	float mark = clamp(border + bolts, 0.0, 1.0);
	ALBEDO = mix(colour.rgb * 0.75, vec3(1.0, 0.97, 1.0), mark);
	ALPHA = step(r, edge) * mix(0.42, 0.95, mark) * strength;
}
