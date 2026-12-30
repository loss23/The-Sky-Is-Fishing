shader_type spatial;
render_mode cull_disabled;

uniform vec3 color : source_color = vec3(0.35, 0.65, 0.3);
uniform float wind = 1.0;
varying float out_there;

void vertex() {
	// The trunk's top is about 1.3 metres off centre, and leaves move more the further out they are.
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	out_there = clamp(length(VERTEX.xz - vec2(1.35, 0.0)) / 2.6, 0.0, 1.0);
	VERTEX.y += (sin(TIME * 1.5 + w.x * 0.8 + w.z) * 0.16 + sin(TIME * 3.3 + w.z * 1.7) * 0.05) * out_there * out_there * wind;
}

void fragment() {
	ALBEDO = color * mix(0.72, 1.18, out_there);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ROUGHNESS = 0.75;
	BACKLIGHT = color * 0.35;
}
