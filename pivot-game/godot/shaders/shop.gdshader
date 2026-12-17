// A shop window you can look INTO: a bright little shop behind the glass (interior mapping):
// a tiled floor, shelves of colourful stock on the back and side walls, a display table in the
// middle, rows of ceiling lights, and the glass reflecting the street. Every shop gets its own
// colours from its position, so no two look the same.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

instance uniform float half_w = 2.5;  // half the glass's width (m)
uniform float floor_y = -1.45;        // the shop floor, below the glass's centre
uniform float ceil_y = 1.6;
uniform float depth = 4.6;
uniform vec3 sky_tint : source_color = vec3(0.62, 0.76, 0.92);

#include "res://shaders/holes.gdshaderinc"

varying vec3 v_obj;
varying vec3 v_cam;
varying vec3 v_seed;
varying vec3 v_world;

float h1(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	v_obj = VERTEX;
	v_cam = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	v_seed = floor(MODEL_MATRIX[3].xyz * 1.3);
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 stock(float k) {
	vec3 c[10] = vec3[](vec3(0.92, 0.26, 0.26), vec3(0.22, 0.5, 0.92), vec3(0.98, 0.82, 0.22), vec3(0.26, 0.76, 0.42),
		vec3(0.98, 0.56, 0.2), vec3(0.92, 0.9, 0.95), vec3(0.62, 0.36, 0.78), vec3(0.2, 0.72, 0.76), vec3(0.96, 0.5, 0.66),
		vec3(0.5, 0.34, 0.22));
	return c[int(k * 9.99)];
}

// Shelves on a wall: `u` along the wall, `h` height above the floor. Returns the colour and
// whether it's a shelf/product (1) or bare wall (0) in w.
vec4 shelves(float u, float h, float seed, vec3 wall) {
	float row = floor((h - 0.25) / 0.5);
	float in_row = (h - 0.25) - row * 0.5;
	if (h < 0.25 || row > 3.0) {
		return vec4(wall, 0.0);
	}
	if (in_row < 0.04) {
		return vec4(vec3(0.82, 0.74, 0.62), 1.0);  // the board
	}
	float cell = floor(u / 0.17);
	float k = h2(vec2(cell, row + seed * 31.0));
	float hgt = 0.12 + 0.3 * h2(vec2(cell * 1.7, row + seed * 7.0));
	float gap = fract(u / 0.17);
	if (in_row < 0.04 + hgt && gap > 0.08 && gap < 0.92 && k > 0.12) {
		vec3 c = stock(h2(vec2(cell + seed * 5.0, row * 3.1 + seed)));
		// a label band on the packet
		if (abs(in_row - 0.04 - hgt * 0.55) < hgt * 0.12) c = mix(c, vec3(1.0), 0.6);
		return vec4(c, 1.0);
	}
	return vec4(wall * 0.5, 0.0);
}

void fragment() {
	if (hole_count > 0 && in_hole(v_world)) {
		discard;
	}
	float s1 = h1(v_seed);
	float s2 = h1(v_seed + 7.3);
	float s3 = h1(v_seed + 19.1);
	vec3 o = v_obj;
	vec3 d = normalize(v_obj - v_cam);
	float W = half_w + 0.5;
	float tx = ((d.x > 0.0 ? W : -W) - o.x) / d.x;
	float ty = ((d.y > 0.0 ? ceil_y : floor_y) - o.y) / d.y;
	float tz = (-depth - o.z) / min(d.z, -0.0001);
	float t = min(tx, min(ty, tz));
	// a display table in the middle of the shop
	vec3 bmin = vec3(-min(0.8, half_w * 0.4), floor_y, -depth * 0.55 - 0.45);
	vec3 bmax = vec3(min(0.8, half_w * 0.4), floor_y + 0.85, -depth * 0.55 + 0.45);
	vec3 inv = 1.0 / d;
	vec3 t0 = (bmin - o) * inv;
	vec3 t1 = (bmax - o) * inv;
	vec3 tmin = min(t0, t1);
	vec3 tmax = max(t0, t1);
	float tn = max(max(tmin.x, tmin.y), tmin.z);
	float tf = min(min(tmax.x, tmax.y), tmax.z);
	bool table = tn > 0.0 && tn < tf && tn < t;
	vec3 wall = mix(vec3(0.86, 0.82, 0.74), vec3(0.7, 0.82, 0.86), step(0.5, s2));
	wall = mix(wall, vec3(0.88, 0.74, 0.68), step(0.8, s3));
	vec3 room;
	float glow = 0.0;
	if (table) {
		vec3 p = o + d * tn;
		if (p.y > bmax.y - 0.01) {
			// stock laid out on top
			vec2 g = floor(p.xz / 0.22);
			room = stock(h2(g + s1 * 9.0));
			if (h2(g * 1.3 + s2) < 0.25) room = vec3(0.55, 0.42, 0.3);
		} else {
			room = vec3(0.55, 0.42, 0.3) * (0.85 + 0.15 * step(0.5, fract(p.y * 6.0)));
		}
	} else {
		vec3 p = o + d * t;
		float h = p.y - floor_y;
		if (t == ty && d.y < 0.0) {
			// floor tiles
			vec2 g = floor(p.xz / 0.5);
			float chk = mod(g.x + g.y, 2.0);
			vec3 a = mix(vec3(0.92, 0.9, 0.86), vec3(0.9, 0.78, 0.62), step(0.5, s1));
			vec3 b = mix(vec3(0.55, 0.56, 0.6), vec3(0.62, 0.36, 0.26), step(0.5, s1));
			room = mix(a, b, chk * (0.5 + 0.5 * step(0.35, s3)));
		} else if (t == ty) {
			// the ceiling and its rows of lights
			room = vec3(0.95, 0.95, 0.93);
			float lx = abs(fract(p.x / 1.6) - 0.5);
			float lz = abs(fract(p.z / 1.5) - 0.5);
			if (lx < 0.32 && lz < 0.12) {
				room = vec3(1.0, 0.98, 0.9);
				glow = 1.0;
			}
		} else if (t == tx) {
			vec4 sh = shelves(-p.z, h, s1 + 0.5, wall);
			room = sh.rgb * 0.92;
		} else {
			vec4 sh = shelves(p.x + W, h, s1, wall);
			room = sh.rgb;
			// a sign over the shelves
			if (h > 2.45 && h < 2.85 && abs(p.x) < W * 0.5) room = mix(vec3(0.9, 0.3, 0.3), vec3(0.2, 0.45, 0.85), step(0.5, s3));
		}
		room *= clamp(1.12 - t / (depth * 1.6), 0.5, 1.0);
	}
	vec3 col = room * vec3(1.0, 0.97, 0.9);
	// the glass: a fresnel reflection of the sky and the street
	float fres = pow(1.0 - clamp(-d.z, 0.0, 1.0), 3.0);
	float refl = mix(0.03, 0.5, fres);
	vec3 sky = mix(sky_tint, vec3(0.95, 0.92, 0.88), clamp(-d.y * 2.0 + 0.3, 0.0, 1.0));
	vec3 outc = mix(col, sky * 0.65, refl);
	ALBEDO = outc * 0.1;
	EMISSION = outc * 0.9 + col * glow * 0.6;
	ROUGHNESS = 0.1;
	SPECULAR = 0.3;
	METALLIC = 0.0;
}
