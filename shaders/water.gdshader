shader_type spatial;
render_mode cull_disabled;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D ripple_tex : repeat_enable, filter_linear_mipmap;
uniform vec3 deep : source_color = vec3(0.02, 0.16, 0.24);
uniform vec3 clear_tint : source_color = vec3(0.55, 0.92, 0.88);
uniform vec3 foam : source_color = vec3(1.0, 0.98, 0.94);
uniform float swell = 1.0;
uniform float under = 0.0;
uniform float clock = 0.0;
uniform float rough = 0.0;
uniform vec3 lees[14];
uniform vec3 hull_frames[32];
uniform vec3 hull_sizes[8];
uniform float hull_rims[8];
varying float crest;
varying vec2 slope;
uniform vec3 under_tint : source_color = vec3(0.3, 0.7, 0.8);
varying vec3 world;

float wave(vec2 p, float t) {
	float h = sin(dot(p, vec2(0.42, 0.18)) + t * 1.1) * 0.07;
	h += sin(dot(p, vec2(-0.25, 0.55)) + t * 1.5) * 0.05;
	h += sin(dot(p, vec2(0.9, -0.7)) + t * 2.1) * 0.02;
	return h * swell;
}

// The long swells. world.gd works out the same ones, so boats ride what you see.
vec3 swells(vec2 p) {
	float share = 1.0;
	for (int i = 0; i < 14; i++) {
		share = min(share, smoothstep(lees[i].y, lees[i].y + 34.0, distance(p, lees[i].xz)));
	}
	float a = dot(p, vec2(0.8, 0.6)) * 0.131 + clock * 1.13;
	float b = dot(p, vec2(0.35, 0.937)) * 0.203 + clock * 1.41;
	float c = dot(p, vec2(0.98, -0.2)) * 0.33 + clock * 1.8;
	float h = sin(a) * 0.5 + sin(b) * 0.3 + sin(c) * 0.2;
	vec2 d = vec2(0.8, 0.6) * cos(a) * 0.0655 + vec2(0.35, 0.937) * cos(b) * 0.0609 + vec2(0.98, -0.2) * cos(c) * 0.066;
	return vec3(h, d) * rough * share;
}

// True inside a boat, where there shouldn't be any sea. The shape is the one in Kit._slice.
bool aboard(vec3 at) {
	for (int i = 0; i < 8; i++) {
		vec3 size = hull_sizes[i];
		if (size.x <= 0.0) {
			continue;
		}
		vec3 off = at - hull_frames[i * 4 + 3];
		if (dot(off, off) > size.y * size.y * 0.4) {
			continue;
		}
		vec3 q = vec3(dot(off, hull_frames[i * 4]), dot(off, hull_frames[i * 4 + 1]), dot(off, hull_frames[i * 4 + 2]));
		float k = q.z / size.y + 0.5;
		if (k <= 0.005 || k >= 0.995) {
			continue;
		}
		float wide = size.x * pow(max(sin(min(k * 1.4, 1.0) * 1.5707963), 0.0), 0.72) * (1.0 - 0.2 * smoothstep(0.65, 1.0, k));
		float low = -size.z * (1.0 - 0.8 * pow(1.0 - k, 4.0)) * (1.0 - 0.2 * smoothstep(0.75, 1.0, k));
		float rim = hull_rims[i];
		float top = rim + (rim + size.z) * (0.34 * pow(1.0 - k, 2.4) + 0.12 * smoothstep(0.6, 1.0, k));
		if (q.y <= low || q.y >= top) {
			continue;
		}
		float up = (q.y - low) / (top - low);
		if (abs(q.x) < wide * pow(sin(acos(1.0 - up)), 0.72) - 0.03) {
			return true;
		}
	}
	return false;
}

vec2 ripple(vec2 uv) {
	return texture(ripple_tex, uv).rg * 2.0 - 1.0;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 big = swells(world.xz);
	crest = big.x;
	slope = big.yz;
	float lift = big.x + wave(world.xz, TIME);
	VERTEX.y += lift;
	world.y += lift;
}

void fragment() {
	if (aboard(world)) {
		discard;
	}
	vec2 p = world.xz;
	float h = wave(p, TIME);
	float hx = wave(p + vec2(0.2, 0.0), TIME);
	float hz = wave(p + vec2(0.0, 0.2), TIME);
	vec2 r = ripple(p * 0.07 + vec2(TIME * 0.012, TIME * 0.008)) + ripple(p * 0.13 - vec2(TIME * 0.015, -TIME * 0.01));
	vec3 n = normalize(vec3((h - hx) / 0.2 + r.x * 0.16 * swell - slope.x, 1.0, (h - hz) / 0.2 + r.y * 0.16 * swell - slope.y));

	float raw = textureLod(depth_tex, SCREEN_UV, 0.0).r;
	vec4 view_pos = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float below = max(-view_pos.z / view_pos.w + VERTEX.z, 0.0);

	vec2 bent = SCREEN_UV + n.xz * 0.035 * clamp(below, 0.0, 1.0);
	vec3 behind = textureLod(screen_tex, bent, 0.0).rgb;
	float light_left = exp(-below * 0.32);
	float fres = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 4.0);

	float edge = below + r.x * 0.35 + sin(TIME * 1.3 + p.x * 0.4) * 0.1;
	float froth = 1.0 - smoothstep(0.08, 0.55, edge);
	froth += smoothstep(0.62, 0.8, r.x * r.y * 3.0 * swell) * 0.35 * step(1.4, swell);
	// White horses along the tops of the bigger ones.
	froth += smoothstep(0.45, 1.1, crest) * smoothstep(0.1, 0.55, r.x + r.y * 0.6) * 0.8;
	froth = clamp(froth, 0.0, 1.0);

	ALBEDO = mix(deep * (1.0 - light_left), foam, froth);
	EMISSION = behind * clear_tint * light_left * (1.0 - fres) * (1.0 - froth);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = mix(0.06, 0.7, froth);
	SPECULAR = 0.55;
	if (under > 0.5) {
		// Looking up: a bright, wobbling ceiling.
		float shine = pow(clamp(0.5 + (r.x + r.y) * 0.45, 0.0, 1.0), 3.0);
		ALBEDO = vec3(0.0);
		EMISSION = under_tint * (0.55 + shine * 1.6);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	}
}
