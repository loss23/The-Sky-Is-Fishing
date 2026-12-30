shader_type spatial;

uniform vec3 color : source_color = vec3(0.3, 0.55, 0.28);
uniform float wind = 1.0;
varying vec3 local;
varying float sky;

void vertex() {
	local = VERTEX;
	sky = normalize(mat3(MODEL_MATRIX) * NORMAL).y;
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float lump = sin(VERTEX.x * 7.0 + 1.0) * sin(VERTEX.y * 8.0) * sin(VERTEX.z * 7.5 + 2.0);
	VERTEX += NORMAL * lump * 0.09;
	VERTEX.x += sin(TIME * 1.7 + w.x + w.y) * 0.025 * wind;
	VERTEX.z += sin(TIME * 1.3 + w.z) * 0.02 * wind;
}

void fragment() {
	float speck = sin(local.x * 31.0) * sin(local.y * 27.0) * sin(local.z * 29.0);
	ALBEDO = color * (0.88 + speck * 0.22 + sky * 0.2);
	ROUGHNESS = 0.95;
	RIM = 0.35;
	RIM_TINT = 0.6;
}
