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

// --- River: stepped pixel-art water, matching the sprites' chunky pixels ---
const float ART_PIXEL = 2.0;
// Boulders in the stream (x, y, radius); mirrored in scripts/world.gd.
const vec3 ROCKS[6] = { vec3(1306.0, 214.0, 15.0), vec3(1362.0, 468.0, 18.0), vec3(1300.0, 640.0, 13.0),
	vec3(1352.0, 1120.0, 17.0), vec3(1303.0, 1408.0, 15.0), vec3(1366.0, 1716.0, 16.0) };

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 river(vec2 p, float depth, float bend) {
	// Two layers at different constant speeds; stretched along the current.
	float t = mod(TIME, 1200.0);
	vec2 flow = vec2(p.x - bend, p.y);
	flow.x += 5.0 * sin(p.y * 0.031 + 0.5 * sin(t * 0.4));
	float slow = noise(vec2(flow.x / 15.0, (flow.y - t * 26.0) / 58.0));
	float fast = noise(vec2(flow.x / 8.0 + slow * 1.4, (flow.y - t * 44.0) / 34.0));
	float tone = depth / 62.0 + (slow - 0.5) * 0.46 + (fast - 0.5) * 0.24;
	vec3 col = vec3(0.262, 0.412, 0.372);
	col = mix(col, vec3(0.180, 0.352, 0.362), step(0.17, tone));
	col = mix(col, vec3(0.128, 0.290, 0.330), step(0.40, tone));
	col = mix(col, vec3(0.092, 0.232, 0.288), step(0.68, tone));
	col = mix(col, vec3(0.070, 0.190, 0.252), step(0.96, tone));
	// Riverbed pebbles show through the shallows.
	float bed = hash(floor(p / 6.0));
	col = mix(col, vec3(0.34, 0.40, 0.33), step(0.84, bed) * step(depth, 17.0) * 0.40);
	// Thin current lines, then rare sun glints on top of them.
	float ridge = 1.0 - abs(fast * 2.0 - 1.0);
	float line = step(0.945, ridge) * step(0.46, slow);
	col = mix(col, vec3(0.300, 0.500, 0.515), line * 0.62);
	float glint = step(0.988, hash(floor(p / 2.0) + floor(t * 3.0))) * step(0.90, ridge);
	col = mix(col, vec3(0.80, 0.90, 0.85), glint);
	// Broken foam hugs the bank and pulses as the current pushes past.
	float lap = 2.2 + 2.4 * sin(p.y * 0.09 - t * 1.5) + 4.0 * (noise(vec2(p.y / 11.0 - t * 1.1, bend)) - 0.5);
	float foam = step(depth, lap) * step(0.0, depth);
	for (int i = 0; i < 6; i++) {
		vec2 d = p - ROCKS[i].xy;
		if (abs(d.x) > 60.0 || d.y < -40.0 || d.y > 110.0) continue;
		float r = ROCKS[i].z;
		// Collar of foam at the waterline and a widening V downstream.
		float ring = length(d * vec2(1.0, 1.7)) - r * 1.25;
		foam = max(foam, step(abs(ring - 1.5 - fast * 2.5), 1.7));
		float down = d.y - 2.0;
		// Eddies curl inward behind the stone and shred as they drift away.
		float wake = abs(abs(d.x + 6.0 * sin(d.y * 0.07 - t * 1.3)) - r * exp(-down / 46.0) - (fast - 0.5) * 9.0);
		foam = max(foam, step(wake, 2.2) * step(0.0, down) * step(down / 74.0 + 0.12, noise(vec2(p.x / 6.0, (p.y - t * 38.0) / 13.0))));
	}
	return mix(col, vec3(0.66, 0.79, 0.74), foam * 0.78);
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
	if (abs(p.x - 1332.0) < 130.0) {
		vec2 q = (floor(p / ART_PIXEL) + 0.5) * ART_PIXEL;
		float left = river_edges.x + 9.0 * sin(q.y * 0.009) + 3.0 * sin(q.y * 0.045) + 2.5 * sin(q.y * 0.13);
		float right = river_edges.y + 9.0 * sin(q.y * 0.008 + 0.7) + 3.0 * sin(q.y * 0.039) + 2.5 * sin(q.y * 0.117 + 2.0);
		float depth = min(q.x - left, right - q.x);
		float grit = hash(q);
		float ragged = noise(q / 9.0) * 11.0 + noise(q / 3.5) * 4.0;
		// Trampled grass, a torn turf edge, exposed earth, then wet mud.
		grass *= mix(1.0, 0.86, smoothstep(-52.0, -16.0, depth));
		float lip = depth + 11.0 + ragged;
		vec3 earth = mix(vec3(0.345, 0.270, 0.180), vec3(0.262, 0.205, 0.142), step(-6.5, depth));
		earth *= 0.88 + 0.24 * step(0.55, noise(q / 5.0)) + 0.10 * (grit - 0.5);
		float pebble = step(0.86, hash(floor(q / 5.0) + 7.0)) * step(0.25, grit);
		earth = mix(earth, vec3(0.43, 0.405, 0.36), pebble * 0.75);
		earth = mix(earth, vec3(0.118, 0.115, 0.090), step(-2.5, depth));
		vec3 turf = grass * mix(1.0, 0.52, step(-2.6, lip));
		grass = mix(turf, earth, step(0.0, lip));
		if (depth > 0.0) grass = river(q, depth, 0.5 * (left + right));
	}
	// Slow cloud shadows tie the whole district to one sky.
	vec2 sky = p * 0.0016 + vec2(TIME * 0.011, TIME * 0.006);
	float cloud = sin(sky.x * 3.1 + sin(sky.y * 2.3) * 1.4) * sin(sky.y * 3.7 - sky.x * 1.1 + 0.8 * sin(sky.x * 5.0));
	grass *= mix(vec3(1.05, 1.04, 0.99), vec3(0.76, 0.84, 0.90), smoothstep(-0.1, 0.65, cloud));
	COLOR = vec4(grass, 1.0);
}
