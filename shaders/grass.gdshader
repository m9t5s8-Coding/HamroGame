shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform vec4 bottom : source_color = vec4(0.46, 0.65, 0.28, 1.0);
uniform vec4 top : source_color = vec4(0.72, 0.84, 0.38, 1.0);
uniform float sway = 0.12;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float wind = sin(TIME * 1.6 + at.x * 0.25 + at.z * 0.18) + 0.4 * sin(TIME * 3.7 + at.x);
	VERTEX.x += wind * sway * VERTEX.y;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = mix(bottom.rgb, top.rgb, step(0.45, 1.0 - UV.y));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
