shader_type spatial;
render_mode cull_disabled;

uniform float tall = 10.0;
varying float up;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	up = clamp(VERTEX.y / tall, 0.0, 1.0);
	float bend = up * up;
	VERTEX.x += (sin(TIME * 0.7 + at.x * 0.3 + up * 3.0) * 0.9 + sin(TIME * 0.31 + at.z) * 0.6) * bend;
	VERTEX.z += cos(TIME * 0.6 + at.z * 0.3 + up * 2.5) * 0.8 * bend;
}

void fragment() {
	ALBEDO = COLOR.rgb * mix(0.45, 1.15, up);
	ROUGHNESS = 0.7;
	RIM = 0.4;
	EMISSION = COLOR.rgb * 0.06;
}
