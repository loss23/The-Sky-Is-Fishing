shader_type sky;

uniform vec3 top : source_color = vec3(0.2, 0.42, 0.75);
uniform vec3 horizon : source_color = vec3(1.0, 0.75, 0.55);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.92, 0.85);
uniform vec3 cloud_dark : source_color = vec3(0.55, 0.45, 0.6);
uniform vec3 orb : source_color = vec3(1.0, 0.85, 0.6);
uniform float orb_size = 0.03;
uniform float cover = 0.45;
uniform float stars = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += noise(p) * a;
		p = p * 2.03 + vec2(1.7, 9.2);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 d = EYEDIR;
	float up = clamp(d.y, 0.0, 1.0);
	vec3 col = mix(horizon, top, pow(up, 0.45));
	if (d.y < 0.0) {
		col = mix(horizon, top * 0.35, clamp(-d.y * 3.0, 0.0, 1.0));
	}
	float to_orb = LIGHT0_ENABLED ? max(dot(d, LIGHT0_DIRECTION), 0.0) : 0.0;
	col += orb * (pow(to_orb, 12.0) * 0.25 + pow(to_orb, 180.0) * 0.6);
	col += orb * smoothstep(cos(orb_size * 1.2), cos(orb_size), to_orb) * 5.0;
	if (stars > 0.01 && d.y > 0.0) {
		vec2 g = d.xz / (d.y + 0.35) * 70.0;
		vec2 cell = floor(g);
		float pick = step(0.965, hash(cell));
		float spot = 1.0 - smoothstep(0.03, 0.22, length(fract(g) - 0.5));
		col += vec3(0.9, 0.95, 1.0) * pick * spot * stars * (0.6 + 0.4 * sin(TIME * 2.0 + hash(cell + 3.0) * 40.0)) * smoothstep(0.0, 0.25, d.y);
	}
	if (d.y > 0.02) {
		vec2 uv = d.xz / (d.y + 0.12) * 1.3 + vec2(TIME * 0.006, TIME * 0.003);
		float c = fbm(uv);
		float thick = smoothstep(1.0 - cover - 0.2, 1.0 - cover + 0.25, c);
		vec3 tint = mix(cloud_lit, cloud_dark, smoothstep(0.3, 0.9, fbm(uv + 0.35)));
		tint += orb * pow(to_orb, 8.0) * 0.35;
		col = mix(col, tint, thick * smoothstep(0.02, 0.22, d.y) * 0.9);
	}
	COLOR = col;
}
