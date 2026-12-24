shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
// Crossing threads on the front half of a sphere. Bright gold while a parry is possible.

uniform vec4 colour : source_color = vec4(0.62, 0.93, 1.0, 1.0);
uniform vec4 parry_colour : source_color = vec4(1.0, 0.85, 0.54, 1.0);
instance uniform float fresh : hint_range(0.0, 1.0) = 0.0;
varying vec3 local;

void vertex() { local = VERTEX; }

void fragment() {
	vec3 d = normalize(local);
	float front = smoothstep(0.25, 0.4, -d.z);
	float a = atan(d.x, -d.z);
	float weave = max(step(0.86, sin((a + d.y) * 26.0)), step(0.86, sin((a - d.y) * 26.0)));
	ALBEDO = mix(colour.rgb, parry_colour.rgb, step(0.01, fresh));
	ALPHA = front * clamp(weave * 0.7 + 0.1 + fresh * 0.25, 0.0, 1.0);
}
