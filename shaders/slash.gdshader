shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// UV.x runs along the swing, UV.y from inner to outer edge.

uniform vec4 colour : source_color = vec4(0.62, 0.93, 1.0, 1.0);
instance uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float head = min(progress * 2.2, 1.0);
	float tail = max(progress * 1.7 - 0.7, 0.0);
	float along = clamp((UV.x - tail) / max(head - tail, 0.001), 0.0, 1.0);
	float visible = step(tail, UV.x) * step(UV.x, head);
	float shape = step(1.0 - along * 0.95, UV.y);
	ALBEDO = mix(colour.rgb, vec3(1.0), smoothstep(0.75, 0.8, UV.y));
	ALPHA = visible * shape * (0.35 + 0.6 * along);
}
