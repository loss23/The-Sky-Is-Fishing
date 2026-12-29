shader_type spatial;
render_mode shadows_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(1.0, 0.95, 0.92);
uniform float glow = 0.25;

void vertex() {
	vec3 v = VERTEX;
	float lump = sin(v.x * 5.0 + TIME * 0.12) * sin(v.y * 6.0) * sin(v.z * 5.5 + TIME * 0.1);
	VERTEX += NORMAL * lump * 0.14;
}

void fragment() {
	ALBEDO = color;
	EMISSION = color * glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = smoothstep(0.05, 0.75, abs(dot(normalize(NORMAL), VIEW))) * 0.85;
}
