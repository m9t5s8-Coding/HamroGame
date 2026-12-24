shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Enemy warning. Magenta is reserved for this. Fills outward as the attack nears.

uniform vec4 colour : source_color = vec4(1.0, 0.18, 0.494, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;
// Half-width of the danger area in radians, centred on local -Z. Above PI is a full circle.
instance uniform float half_angle = 3.2;

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float ring = smoothstep(0.9, 0.93, r) * (1.0 - smoothstep(0.98, 1.0, r));
	float fill = 1.0 - smoothstep(progress - 0.02, progress, r);
	vec2 p = UV - 0.5;
	float a = abs(atan(p.x, -p.y));
	float side = half_angle < 3.14 ? 1.0 - smoothstep(0.0, 0.03, (half_angle - a) * r) : 0.0;
	ring = max(ring, side);
	ALBEDO = colour.rgb;
	ALPHA = (r > 1.0 || a > half_angle) ? 0.0 : max(ring * 0.95, 0.12 + fill * 0.38);
}
