shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Ember speaks in pointed tongues licking inward from the rim.

uniform vec4 colour : source_color = vec4(1.0, 0.54, 0.24, 1.0);
instance uniform float strength : hint_range(0.0, 1.0) = 1.0;

float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float t = floor(TIME * 12.0) / 12.0;
	float a = atan(p.y, p.x) / TAU;
	float r = length(p);
	float tongue = 0.92 - 0.32 * pow(tri(a * 11.0 + 0.1 * sin(t * 3.0)), 1.6) * (0.75 + 0.25 * sin(t * 9.0 + floor(a * 11.0) * 2.0));
	float inner = 0.55 - 0.3 * pow(tri(a * 7.0 - t * 0.2), 1.4) * (0.7 + 0.3 * sin(t * 7.0));
	float mark = clamp(step(tongue, r) + step(inner, r) * step(r, inner + 0.07), 0.0, 1.0);
	ALBEDO = mix(colour.rgb * 0.8, vec3(1.0, 0.88, 0.45), mark);
	ALPHA = step(r, 1.0) * mix(0.32, 0.94, mark) * strength;
}
