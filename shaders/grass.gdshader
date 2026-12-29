shader_type spatial;
render_mode cull_disabled, specular_disabled;

uniform vec3 root : source_color = vec3(0.16, 0.36, 0.16);
uniform vec3 tip : source_color = vec3(0.62, 0.82, 0.32);
uniform float wind = 1.0;
varying float tone;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	float gust = sin(base.x * 0.35 + TIME * 1.6) + sin(base.z * 0.5 + TIME * 2.3) * 0.6;
	float bend = (1.0 - UV.y) * (1.0 - UV.y) * 0.11 * wind;
	vec3 push = inverse(mat3(MODEL_MATRIX)) * vec3(gust * bend, 0.0, gust * bend * 0.6);
	VERTEX += push;
	tone = fract(sin(dot(base.xz, vec2(12.9, 78.2))) * 437.5);
}

void fragment() {
	ALBEDO = mix(tip, root, UV.y) * (0.82 + tone * 0.32);
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 0.9;
	BACKLIGHT = tip * 0.25;
}
