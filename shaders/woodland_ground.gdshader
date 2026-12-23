shader_type canvas_item;
render_mode unshaded;

// All sampling is in logical world coordinates, not screen coordinates.
// Two differently scaled and rotated atlas samples break the repeated squares.
uniform sampler2D terrain_atlas : source_color, filter_linear_mipmap;
uniform vec2 river_edges = vec2(1260.0, 1405.0);
varying vec2 world_pos;

void vertex() {
	world_pos = VERTEX;
}

vec2 mirror_repeat(vec2 p) {
	return 1.0 - abs(fract(p * 0.5) * 2.0 - 1.0);
}

vec3 atlas_tile(vec2 p, vec2 cell) {
	// Keep bilinear sampling away from the neighbouring atlas quadrants.
	vec2 uv = (cell + mix(vec2(0.012), vec2(0.988), mirror_repeat(p))) * 0.5;
	return texture(terrain_atlas, uv).rgb;
}

// Flow must never reverse/mirror at a tile boundary. Crossfade into a
// half-shifted sample near the repeat seam instead.
vec3 river_tile(vec2 p) {
	float phase = fract(p.y);
	vec2 cell = vec2(1.0, 1.0);
	vec2 first = vec2(clamp(p.x, 0.01, 0.99), phase);
	vec2 second = vec2(first.x, fract(phase + 0.5));
	// Explicit gradients: fract() would otherwise pick a tiny mip at the wrap.
	vec2 dx = dFdx(p) * 0.488;
	vec2 dy = dFdy(p) * 0.488;
	vec3 a = textureGrad(terrain_atlas, (cell + mix(vec2(0.012), vec2(0.988), first)) * 0.5, dx, dy).rgb;
	vec3 b = textureGrad(terrain_atlas, (cell + mix(vec2(0.012), vec2(0.988), second)) * 0.5, dx, dy).rgb;
	return mix(b, a, smoothstep(0.035, 0.19, min(phase, 1.0 - phase)));
}

void fragment() {
	vec2 p = world_pos;
	float lush = smoothstep(1130.0, 1640.0, p.x + 90.0 * sin(p.y * 0.007));
	float shade = 0.5 + 0.5 * sin(p.x * 0.006 + sin(p.y * 0.004)) * sin(p.y * 0.008 - p.x * 0.002);
	vec2 warp = p + vec2(26.0 * sin(p.y * 0.014), 21.0 * sin(p.x * 0.011));
	vec2 rotated = vec2(warp.x * 0.81 - warp.y * 0.59, warp.x * 0.59 + warp.y * 0.81);
	vec3 meadow = atlas_tile(warp / 278.0, vec2(0.0, 0.0));
	vec3 forest = atlas_tile((rotated + vec2(137.0, 301.0)) / 361.0, vec2(1.0, 0.0));
	vec3 grass = mix(meadow, forest, 0.22 + 0.56 * lush + 0.13 * (shade - 0.5));
	// Less high-frequency contrast makes sprite details and silhouettes readable.
	vec3 soil = mix(vec3(0.34, 0.37, 0.23), vec3(0.20, 0.29, 0.21), lush);
	float worn = smoothstep(0.44, 0.85, sin(p.x * 0.012 + sin(p.y * 0.009) * 2.0) * sin(p.y * 0.011 - p.x * 0.003));
	soil = mix(soil, vec3(0.37, 0.34, 0.24), worn * (1.0 - lush * 0.55) * 0.48);
	grass = mix(soil, grass, 0.60 + 0.16 * shade);
	grass *= 1.03 + 0.17 * shade;

	// Gentle meanders stay in the existing broad river collision corridor.
	float left = river_edges.x + 9.0 * sin(p.y * 0.009) + 3.0 * sin(p.y * 0.045);
	float right = river_edges.y + 9.0 * sin(p.y * 0.008 + 0.7) + 3.0 * sin(p.y * 0.039);
	float signed_depth = min(p.x - left, right - p.x);
	float shore = 1.0 - smoothstep(0.0, 34.0, abs(signed_depth));
	grass = mix(grass, mix(vec3(0.31, 0.29, 0.19), vec3(0.24, 0.30, 0.22), lush), shore * 0.67);

	if (signed_depth > -5.0) {
		float water_alpha = smoothstep(-4.0, 5.0, signed_depth);
		float deep = smoothstep(7.0, 45.0, signed_depth);
		vec2 current_uv = vec2((p.x - river_edges.x + 7.0 * sin(p.y * 0.023 + TIME * 0.9)) / 211.0 + 0.14,
			(p.y - TIME * 17.0) / 327.0);
		vec3 water_tex = river_tile(current_uv);
		vec3 water_base = mix(vec3(0.29, 0.43, 0.37), vec3(0.10, 0.25, 0.30), deep);
		vec3 water = mix(water_base, water_tex, mix(0.30, 0.73, deep));
		float foam = (1.0 - smoothstep(1.0, 6.0, abs(signed_depth - 6.0))) *
			(0.35 + 0.65 * smoothstep(0.25, 0.85, sin(p.y * 0.13 - TIME * 1.4)));
		water = mix(water, vec3(0.55, 0.69, 0.62), foam * 0.20);
		grass = mix(grass, water, water_alpha);
	}
	// Slow cloud shadows tie the whole district to one sky.
	vec2 sky = p * 0.0016 + vec2(TIME * 0.011, TIME * 0.006);
	float cloud = sin(sky.x * 3.1 + sin(sky.y * 2.3) * 1.4) * sin(sky.y * 3.7 - sky.x * 1.1 + 0.8 * sin(sky.x * 5.0));
	grass *= mix(vec3(1.05, 1.04, 0.99), vec3(0.76, 0.84, 0.90), smoothstep(-0.1, 0.65, cloud));
	COLOR = vec4(grass, 1.0);
}
