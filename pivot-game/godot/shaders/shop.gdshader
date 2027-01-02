// A shop window you can look INTO: a bright little place behind the glass (interior mapping),
// dressed for what the sign says it sells: shelves of stock, a cafe with booths and a menu on
// the wall, a laundrette's machines, a barber's mirrors, racks of boxes, an office, a lobby...
// The furniture in the middle is flat cut-outs: they slide against the back wall as you walk
// past and read as solid. Every place gets its own colours from its position.
// All the shop windows of a bit of town are one mesh (tiles.gd): four corners each, that know which
// way their window faces (normal, tangent), where on it they are (UV) and what's behind it.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 sky_tint : source_color = vec3(0.62, 0.76, 0.92);


varying flat float half_w;                           // half the glass's width (m)
varying flat vec3 dims;                              // glass centre above the floor, ceiling height, depth (m)
varying flat int kind;                               // what's inside: City.WINDOW_LOOKS
varying vec3 v_obj;
varying vec3 v_cam;
varying flat vec3 v_seed;  // (flat: a hash of it must be the same for the whole pane)

float h1(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	v_obj = vec3(UV, 0.0);
	vec3 up = cross(NORMAL, TANGENT);
	vec3 mid = (MODEL_MATRIX * vec4(VERTEX - TANGENT * UV.x - up * UV.y, 1.0)).xyz;
	vec3 c = CAMERA_POSITION_WORLD - mid;      // (the tiles aren't turned)
	v_cam = vec3(dot(c, TANGENT), dot(c, up), dot(c, NORMAL));
	v_seed = floor(mid * 1.3 + 0.0137);
	half_w = UV2.x;
	kind = int(UV2.y + 0.5);
	dims = CUSTOM0.xyz;
}

vec3 stock(float k) {
	vec3 c[10] = vec3[](vec3(0.92, 0.26, 0.26), vec3(0.22, 0.5, 0.92), vec3(0.98, 0.82, 0.22), vec3(0.26, 0.76, 0.42),
		vec3(0.98, 0.56, 0.2), vec3(0.92, 0.9, 0.95), vec3(0.62, 0.36, 0.78), vec3(0.2, 0.72, 0.76), vec3(0.96, 0.5, 0.66),
		vec3(0.5, 0.34, 0.22));
	return c[int(k * 9.99)];
}

// The middle of a repeated thing `w` wide: where we are from its centre.
float every(float x, float w) { return (fract(x / w) - 0.5) * w; }

bool within(vec2 p, vec2 a, vec2 b) { return p.x > a.x && p.x < b.x && p.y > a.y && p.y < b.y; }

// Shelves on a wall: `u` along the wall, `h` height above the floor.
vec3 shelves(float u, float h, float seed, vec3 wall) {
	float row = floor((h - 0.25) / 0.5);
	float in_row = (h - 0.25) - row * 0.5;
	if (h < 0.25 || row > 3.0) {
		return wall;
	}
	if (in_row < 0.04) {
		return vec3(0.82, 0.74, 0.62);  // the board
	}
	float cell = floor(u / 0.17);
	float k = h2(vec2(cell, row + seed * 31.0));
	float hgt = 0.12 + 0.3 * h2(vec2(cell * 1.7, row + seed * 7.0));
	float gap = fract(u / 0.17);
	if (in_row < 0.04 + hgt && gap > 0.08 && gap < 0.92 && k > 0.12) {
		vec3 c = stock(h2(vec2(cell + seed * 5.0, row * 3.1 + seed)));
		// a label band on the packet
		if (abs(in_row - 0.04 - hgt * 0.55) < hgt * 0.12) c = mix(c, vec3(1.0), 0.6);
		return c;
	}
	return wall * 0.5;
}

// What's on the back wall (and, with x far off, on the sides). a: how much it glows.
vec4 back_wall(float x, float h, float W, vec3 s, vec3 wall) {
	vec4 c = vec4(wall, 0.0);
	if (kind == 1) {
		// a lobby: panelling, wall lamps, pigeonholes behind the desk
		c.rgb = vec3(0.93, 0.86, 0.74);
		if (h < 1.15) c.rgb = vec3(0.4, 0.25, 0.16) * (fract(x / 0.7) < 0.05 ? 0.6 : 1.0);
		if (h > 1.12 && h < 1.2) c.rgb = vec3(0.27, 0.16, 0.1);
		if (abs(x) < 0.88 && h > 1.3 && h < 2.05) {
			vec2 g = vec2((x + 0.88) / 0.22, (h - 1.3) / 0.25);
			vec2 f = fract(g);
			c.rgb = (f.x < 0.1 || f.y < 0.12) ? vec3(0.55, 0.36, 0.22) : vec3(0.2, 0.13, 0.09);
			if (h2(floor(g) + s.xy * 9.0) > 0.55 && within(f, vec2(0.3, 0.12), vec2(0.8, 0.55))) c.rgb = vec3(0.93, 0.89, 0.8);
		}
		vec2 q = vec2(abs(abs(x) - 1.3), h - 1.9);
		c.rgb += vec3(0.3, 0.22, 0.1) * (1.0 - smoothstep(0.0, 0.8, length(q)));
		if (q.x < 0.08 && abs(q.y) < 0.12) c = vec4(1.0, 0.9, 0.66, 1.0);
		if (abs(abs(x) - 2.3) < 0.42 && abs(h - 1.85) < 0.3) c.rgb = (abs(abs(x) - 2.3) > 0.37 || abs(h - 1.85) > 0.25) ? vec3(0.8, 0.63, 0.28) : stock(s.y) * 0.7;
	} else if (kind == 2) {
		// a cafe: jars and bottles, and the menu on blackboards
		c.rgb = mix(vec3(0.94, 0.84, 0.68), vec3(0.62, 0.79, 0.74), step(0.5, s.y));
		if (h < 1.0) c.rgb *= vec3(0.6, 0.5, 0.45) * (fract(x / 0.3) < 0.06 ? 0.8 : 1.0);
		float row = floor((h - 1.3) / 0.42);
		float in_row = h - 1.3 - row * 0.42;
		if (abs(x) < W * 0.62 && row >= 0.0 && row < 2.0) {
			c.rgb *= 0.6;
			float cell = floor(x / 0.11);
			float k = h2(vec2(cell, row + s.x * 17.0));
			if (in_row < 0.035) c.rgb = vec3(0.45, 0.3, 0.18);
			else if (in_row < 0.11 + 0.2 * k && abs(fract(x / 0.11) - 0.5) < 0.36 && k > 0.12) c.rgb = stock(h2(vec2(cell, row * 3.0 + s.y * 5.0))) * 0.9;
		}
		float mx = abs(every(x, 1.3));
		if (abs(x) < W * 0.72 && mx < 0.56 && h > 2.2 && h < 2.78) {
			c.rgb = vec3(0.12, 0.14, 0.14);
			if (mx > 0.52 || h < 2.24 || h > 2.74) c.rgb = vec3(0.55, 0.37, 0.22);
			else if (fract(h / 0.09) > 0.6 && mx < 0.42 && h2(floor(vec2(x / 0.07, h / 0.09))) > 0.3) c.rgb = vec3(0.88, 0.88, 0.82);
		}
	} else if (kind == 3) {
		// an office: the plan on a whiteboard (it goes up, then down), cabinets, a clock
		c.rgb = mix(vec3(0.87, 0.89, 0.91), vec3(0.9, 0.86, 0.76), step(0.5, s.x));
		vec2 q = vec2(x + W * 0.3, h - 1.65);
		if (abs(q.x) < 0.95 && abs(q.y) < 0.5) {
			c.rgb = vec3(0.97);
			float plan = q.x < 0.25 ? q.x * 0.5 + 0.05 : 0.175 - (q.x - 0.25) * 0.8;
			if (abs(q.y - plan) < 0.03 && abs(q.x) < 0.75) c.rgb = vec3(0.88, 0.22, 0.2);
			if (abs(q.x) > 0.9 || abs(q.y) > 0.45) c.rgb = vec3(0.55, 0.58, 0.63);
		}
		float fx = x - W * 0.3;
		if (fx > 0.0 && fx < 1.5 && h < 1.32) {
			vec2 g = vec2(fract(fx / 0.5), fract(h / 0.33));
			c.rgb = vec3(0.5, 0.57, 0.65) * ((g.x < 0.06 || g.y < 0.07) ? 0.5 : 1.0);
			if (abs(g.x - 0.5) < 0.18 && abs(g.y - 0.7) < 0.07) c.rgb = vec3(0.88);
		}
		vec2 k = vec2(x - W * 0.3 - 0.7, h - 2.0);
		float cd = length(k);
		if (cd < 0.2) c.rgb = cd > 0.165 ? vec3(0.15) : ((abs(k.x) < 0.015 && k.y > 0.0 && k.y < 0.13) || (abs(k.y) < 0.015 && k.x > 0.0 && k.x < 0.09)) ? vec3(0.1) : vec3(0.97);
	} else if (kind == 4) {
		// a laundrette: two rows of machines, some of them busy
		c.rgb = mix(vec3(0.72, 0.87, 0.93), vec3(0.96, 0.88, 0.7), step(0.5, s.x));
		float row = floor((h - 0.06) / 0.94);
		if (h > 0.06 && row < 2.0 && abs(x) < W - 0.2) {
			vec2 g = vec2(every(x, 0.78), h - 0.06 - row * 0.94 - 0.47);
			float id = h2(vec2(floor(x / 0.78), row + s.x * 7.0));
			c.rgb = vec3(0.94, 0.95, 0.97);
			float r = length(g - vec2(0.0, -0.07));
			if (r < 0.28) c.rgb = vec3(0.56, 0.61, 0.67);
			if (r < 0.225) c.rgb = (id > 0.4 && g.y < -0.08 + 0.05 * sin(g.x * 22.0 + id * 40.0)) ? stock(h2(vec2(id, floor(g.x * 9.0)))) * 0.75 : vec3(0.11, 0.16, 0.22);
			if (g.y > 0.29 && g.y < 0.41) {
				c.rgb = vec3(0.24, 0.4, 0.64);
				if (abs(g.x - 0.24) < 0.035) c = id > 0.25 ? vec4(0.4, 1.0, 0.5, 0.5) : vec4(1.0, 0.3, 0.25, 0.5);
			}
			if (abs(g.x) > 0.37 || abs(g.y) > 0.45) c.rgb = vec3(0.5, 0.56, 0.62);
		}
		if (h > 2.15 && h < 2.6 && abs(x) < W * 0.6) c.rgb = vec3(0.2, 0.42, 0.75);
		if (h > 2.3 && h < 2.45 && abs(x) < W * 0.5 && fract(x / 0.16) > 0.25) c.rgb = vec3(0.97);
	} else if (kind == 5) {
		// a barber's or a salon: mirrors with bulbs round them, bottles underneath
		c.rgb = mix(vec3(0.96, 0.8, 0.82), vec3(0.72, 0.87, 0.86), step(0.5, s.y));
		if (h < 0.85) c.rgb = (int(floor(x / 0.2) + floor(h / 0.2)) & 1) == 0 ? vec3(0.93) : c.rgb * 0.75;
		float gx = every(x, 1.4);
		if (abs(gx) < 0.46 && h > 1.02 && h < 2.15) {
			c.rgb = mix(vec3(0.58, 0.69, 0.76), vec3(0.88, 0.94, 0.97), smoothstep(-0.25, 0.35, sin(gx * 4.0 + h * 3.0)));
			if (abs(gx) > 0.42 || h < 1.06 || h > 2.11) c.rgb = vec3(0.86, 0.68, 0.32);
		}
		if (h > 1.0 && h < 2.16 && length(vec2(abs(gx) - 0.53, every(h, 0.23))) < 0.05) c = vec4(1.0, 0.93, 0.75, 1.0);
		if (h > 0.84 && h < 0.89 && abs(gx) < 0.56) c.rgb = vec3(0.35, 0.24, 0.18);
		if (h >= 0.89 && abs(gx) < 0.45 && fract(gx / 0.1) > 0.3 && h < 0.96 + 0.1 * h2(vec2(floor(x / 0.1), 3.0))) c.rgb = stock(h2(vec2(floor(x / 0.1), 1.0)));
	} else if (kind == 6) {
		// a gym: mirrors, a stripe, two racks of dumbbells
		c.rgb = vec3(0.3, 0.34, 0.4);
		if (h > 2.35 && h < 2.6) c.rgb = stock(s.y * 0.39);
		if (h > 0.95 && h < 2.25 && abs(x) < W - 0.25) {
			c.rgb = mix(vec3(0.46, 0.55, 0.62), vec3(0.78, 0.86, 0.91), smoothstep(-0.4, 0.4, sin(x * 1.4 + h * 1.7)));
			if (fract(x / 1.4) < 0.025) c.rgb = vec3(0.22);
		}
		if (h < 0.86 && abs(x) < W * 0.85) {
			float row = floor(h / 0.43);
			float in_row = h - row * 0.43;
			vec2 g = vec2(every(x, 0.34), in_row - 0.17);
			c.rgb = vec3(0.14, 0.15, 0.18);
			if (abs(g.x) < 0.09 && abs(g.y) < 0.02) c.rgb = vec3(0.8);
			if (abs(abs(g.x) - 0.1) < 0.04 && abs(g.y) < 0.07 + 0.05 * h2(vec2(floor(x / 0.34), row))) c.rgb = stock(h2(vec2(floor(x / 1.02), row + 3.0)));
			if (in_row < 0.05) c.rgb = vec3(0.62, 0.65, 0.7);
		}
	} else if (kind == 7) {
		// furniture: wardrobes, and pictures nobody asked the price of
		float id = h2(vec2(floor(x / 1.5), s.x * 13.0));
		float gx = every(x, 1.5);
		if (id < 0.5) {
			if (abs(gx) < 0.6 && h < 2.05) {
				c.rgb = mix(vec3(0.52, 0.34, 0.2), vec3(0.9, 0.85, 0.76), step(0.25, id));
				if (abs(gx) < 0.012 || abs(gx) > 0.565 || h < 0.1 || h > 1.99) c.rgb *= 0.6;
				if (abs(abs(gx) - 0.07) < 0.02 && abs(h - 1.0) < 0.1) c.rgb = vec3(0.86, 0.7, 0.34);
			}
		} else {
			vec2 q = abs(vec2(gx, h - 1.7));
			if (q.x < 0.45 && q.y < 0.32) c.rgb = (q.x > 0.4 || q.y > 0.27) ? vec3(0.8, 0.63, 0.28) : stock(fract(id * 7.0));
		}
	} else if (kind == 8) {
		// a stockroom: racks of boxes
		c.rgb = vec3(0.74, 0.75, 0.76);
		float row = floor(h / 0.85);
		float in_row = h - row * 0.85;
		if (h < 2.75) {
			c.rgb = vec3(0.32, 0.33, 0.37);
			float u = x / 0.62 + h2(vec2(row, s.x * 3.0));
			float k = h2(vec2(floor(u), row + s.x * 11.0));
			float gx = abs(fract(u) - 0.5);
			if (k > 0.12 && gx < 0.46 && in_row < 0.3 + 0.38 * k) {
				c.rgb = vec3(0.8, 0.61, 0.4) * (0.8 + 0.25 * fract(k * 7.0));
				if (gx < 0.06) c.rgb = vec3(0.92, 0.82, 0.62);
			}
			if (in_row > 0.76) c.rgb = vec3(0.95, 0.52, 0.16);
			if (fract(x / 1.9) < 0.045) c.rgb = vec3(0.2, 0.38, 0.72);
		}
	} else if (kind == 9) {
		// clothes: two rails of them, hats on the shelf on top
		float row = floor(h / 1.12);
		float in_row = h - row * 1.12;
		if (row < 2.0 && abs(x) < W - 0.3) {
			float cell = floor(x / 0.13);
			c.rgb *= 0.88;
			if (in_row > 0.98 && in_row < 1.02) c.rgb = vec3(0.7, 0.72, 0.76);
			else if (in_row <= 0.98 && in_row > 0.18 + 0.35 * h2(vec2(floor(cell / 4.0), row + 4.0)) && fract(x / 0.13) > 0.12)
				c.rgb = stock(h2(vec2(floor(cell / 3.0), row + s.y * 5.0))) * (0.78 + 0.22 * h2(vec2(cell, row)));
		}
		if (abs(x) < W - 0.3 && h > 2.24 && h < 2.29) c.rgb = vec3(0.6, 0.42, 0.26);
		vec2 q = vec2(every(x, 0.55), h - 2.29);
		if (abs(x) < W - 0.5 && q.y > 0.0 && (length(q * vec2(1.0, 1.0)) < 0.13 || (abs(q.x) < 0.22 && q.y < 0.03))) c.rgb = stock(h2(vec2(floor(x / 0.55), s.z)));
	} else if (kind == 10) {
		// books, floor to ceiling
		float row = floor((h - 0.1) / 0.36);
		float in_row = h - 0.1 - row * 0.36;
		c.rgb = vec3(0.42, 0.27, 0.17);
		if (h > 0.1 && row < 7.0 && in_row > 0.03 && fract(x / 1.1) > 0.05) {
			float cell = floor(x / 0.055);
			float k = h2(vec2(cell, row + s.x * 23.0));
			c.rgb = vec3(0.2, 0.13, 0.09);
			if (in_row < 0.03 + 0.17 + 0.12 * k && k > 0.06) c.rgb = stock(h2(vec2(cell * 1.3, row + s.y))) * (0.62 + 0.3 * k) * (fract(x / 0.055) < 0.14 ? 0.6 : 1.0);
			if (k > 0.5 && in_row > 0.13 && in_row < 0.155 && in_row < 0.2 + 0.12 * k) c.rgb = vec3(0.92, 0.8, 0.45);
		}
	} else {
		c.rgb = shelves(x + 40.0, h, s.x, wall);
		// a sign over the shelves
		if (h > 2.45 && h < 2.85 && abs(x) < W * 0.5) c.rgb = mix(vec3(0.9, 0.3, 0.3), vec3(0.2, 0.45, 0.85), step(0.5, s.z));
	}
	return c;
}

// What stands in the middle of the room: a flat cut-out. a: 0 nothing, 1 there, 2 there and lit.
vec4 standing(vec2 q, float W, vec3 s) {
	float x = q.x;
	float h = q.y;
	if (kind == 1) {
		// a palm in a pot on either side
		float px = abs(x) - W * 0.74;
		if (abs(px) < 0.2 - 0.05 * step(h, 0.38) && h < 0.44) return vec4(0.72, 0.36, 0.24, 1.0);
		vec2 l = vec2(px, h - 0.72);
		float a = atan(l.x, l.y);
		if (l.y > -0.3 && length(l) < 0.62 * (0.35 + 0.65 * abs(cos(a * 3.0)))) return vec4(vec3(0.2, 0.52, 0.26) * (0.75 + 0.5 * length(l)), 1.0);
	} else if (kind == 2) {
		// booths, tables laid for two, a lamp over each
		float gx = every(x, 2.1);
		float ax = abs(gx);
		vec3 seat = mix(vec3(0.84, 0.2, 0.2), vec3(0.16, 0.55, 0.54), step(0.5, s.z));
		if (within(vec2(gx, h), vec2(0.1, 0.77), vec2(0.2, 0.87))) return vec4(0.97, 0.97, 0.95, 1.0);
		if (within(vec2(gx, h), vec2(-0.16, 0.77), vec2(-0.1, 0.96))) return vec4(0.8, 0.14, 0.12, 1.0);
		if (ax < 0.4 && h > 0.71 && h < 0.77) return vec4(0.86, 0.72, 0.52, 1.0);
		if (ax < 0.04 && h < 0.71) return vec4(0.3, 0.3, 0.33, 1.0);
		if (ax > 0.84 && h < 1.18) return vec4(h > 1.12 ? vec3(0.9, 0.86, 0.8) : seat * (fract(h / 0.2) < 0.08 ? 0.75 : 1.0), 1.0);
		if (ax > 0.5 && h < 0.48) return vec4(h > 0.34 ? seat * 1.08 : vec3(0.24, 0.17, 0.13), 1.0);
		if (h > 1.9 && h < 2.14 && ax < 0.3 - (h - 1.9) * 0.9) return h < 1.93 ? vec4(1.0, 0.93, 0.72, 2.0) : vec4(seat * 0.9, 1.0);
		if (ax < 0.012 && h > 2.1) return vec4(0.15, 0.15, 0.17, 1.0);
	} else if (kind == 3) {
		// desks, and the backs of the screens
		float gx = every(x + 0.4, 2.3);
		if (abs(gx) < 0.78 && h > 0.71 && h < 0.77) return vec4(0.8, 0.66, 0.48, 1.0);
		if (abs(gx) < 0.72 && h < 0.71 && (abs(gx) > 0.66 || h > 0.3)) return vec4(vec3(0.74, 0.6, 0.44) * (h > 0.68 ? 0.7 : 0.9), 1.0);
		if (abs(gx + 0.15) < 0.32 && h > 0.88 && h < 1.28) return vec4((abs(gx + 0.15) > 0.3 || h < 0.9 || h > 1.26) ? vec3(0.1, 0.11, 0.13) : vec3(0.2, 0.22, 0.26), 1.0);
		if (abs(gx + 0.15) < 0.05 && h >= 0.77 && h < 0.9) return vec4(0.16, 0.17, 0.2, 1.0);
		if (within(vec2(gx, h), vec2(0.35, 0.77), vec2(0.45, 0.88))) return vec4(stock(s.z), 1.0);
		if (within(vec2(gx, h), vec2(0.5, 0.77), vec2(0.74, 0.77 + 0.16 * s.x))) return vec4(0.95, 0.94, 0.9, 1.0);
		if (abs(gx - 0.12) < 0.23 && h > 0.77 && h < 1.12) return vec4(0.24, 0.32, 0.45, 1.0);
	} else if (kind == 4) {
		// a bench and somebody's washing
		float gx = every(x, 1.7);
		if (abs(x) < W * 0.62) {
			if (h > 0.42 && h < 0.49) return vec4(0.84, 0.66, 0.42, 1.0);
			if (h < 0.42 && abs(abs(gx) - 0.7) < 0.03) return vec4(0.35, 0.38, 0.42, 1.0);
			if (h >= 0.49 && h < 0.76 && abs(gx) < 0.26 + (h - 0.49) * 0.2) return vec4((fract(gx / 0.07) < 0.3 && h < 0.7) ? vec3(0.75, 0.85, 0.95) : vec3(0.9, 0.95, 1.0), 1.0);
			if (length(vec2(gx, (h - 0.76) * 1.6)) < 0.25 && h > 0.7) return vec4(stock(h2(vec2(floor(gx * 8.0), floor(x / 1.7)))) * 0.95, 1.0);
		}
	} else if (kind == 5) {
		// the chairs, one to a mirror
		float gx = abs(every(x, 1.4));
		vec3 seat = mix(vec3(0.75, 0.16, 0.18), vec3(0.17, 0.2, 0.26), step(0.5, s.x));
		if (gx < 0.24 && h < 0.06 || gx < 0.055 && h < 0.42) return vec4(0.8, 0.83, 0.87, 1.0);
		if (gx < 0.31 && h > 0.4 && h < 0.56 || gx < 0.27 && h > 0.5 && h < 1.18 || gx < 0.14 && h > 1.22 && h < 1.4) return vec4(seat * (0.85 + 0.25 * h), 1.0);
		if (gx < 0.03 && h > 1.1 && h < 1.3 || gx > 0.3 && gx < 0.37 && h > 0.5 && h < 0.76) return vec4(0.8, 0.83, 0.87, 1.0);
	} else if (kind == 6) {
		// treadmills and a bench press, turn about
		float gx = every(x, 1.9);
		float ax = abs(gx);
		if (mod(floor(x / 1.9), 2.0) < 1.0) {
			if (ax < 0.2 && h > 1.22 && h < 1.42) return vec4(0.3, 0.95, 0.55, 2.0);
			if (ax < 0.38 && h > 1.16 && h < 1.48 || ax < 0.38 && h < 0.17) return vec4(0.13, 0.14, 0.17, 1.0);
			if (ax > 0.33 && ax < 0.39 && h < 1.2) return vec4(0.66, 0.69, 0.74, 1.0);
		} else {
			if (ax > 0.62 && ax < 0.72 && abs(h - 1.04) < 0.23) return vec4(0.8, 0.2, 0.18, 1.0);
			if (ax > 0.72 && ax < 0.79 && abs(h - 1.04) < 0.16) return vec4(0.18, 0.2, 0.24, 1.0);
			if (ax < 0.9 && abs(h - 1.04) < 0.018) return vec4(0.85, 0.87, 0.9, 1.0);
			if (ax > 0.36 && ax < 0.42 && h < 1.06) return vec4(0.6, 0.63, 0.68, 1.0);
			if (ax < 0.17 && h > 0.34 && h < 0.46) return vec4(0.12, 0.13, 0.16, 1.0);
			if (ax < 0.04 && h < 0.36) return vec4(0.6, 0.63, 0.68, 1.0);
		}
	} else if (kind == 7) {
		// a sofa, and the lamp that goes with it (sold separately)
		float gx = every(x, 2.7) + 0.2;
		float ax = abs(gx);
		vec3 cloth = stock(h2(vec2(floor(x / 2.7), s.y * 3.0)) * 0.85);
		if (abs(gx) < 0.16 && h > 0.58 && h < 0.8) return vec4(h > 0.66 && h < 0.72 && ax < 0.1 ? vec3(0.8, 0.15, 0.15) : vec3(1.0, 0.92, 0.45), 1.0);
		if (ax > 0.8 && ax < 1.02 && h > 0.1 && h < 0.66) return vec4(cloth * 0.9, 1.0);
		if (ax < 0.9 && h > 0.1 && h < 0.94) return vec4(cloth * (h < 0.42 ? 0.78 : (h < 0.46 ? 0.6 : 1.0)) * (ax < 0.01 ? 0.7 : 1.0), 1.0);
		if (ax > 0.82 && ax < 0.9 && h <= 0.1) return vec4(0.3, 0.2, 0.13, 1.0);
		float lx = abs(gx - 1.24);
		if (h > 1.42 && h < 1.74 && lx < 0.24 - (h - 1.42) * 0.3) return vec4(1.0, 0.9, 0.68, 2.0);
		if (lx < 0.014 && h < 1.45 || lx < 0.13 && h < 0.03) return vec4(0.7, 0.56, 0.28, 1.0);
	} else if (kind == 8) {
		// boxes that haven't been put away since March
		float gx = every(x, 1.7);
		vec2 b = h < 0.5 ? vec2(every(gx + 0.02, 0.62), h) : vec2(gx - 0.1, h - 0.5);
		bool there = h < 0.5 ? abs(gx) < 0.6 : (h < 0.92 && abs(b.x) < 0.27);
		if (there && h2(vec2(floor(x / 1.7), s.x)) > 0.2) {
			float edge = step(0.285, abs(b.x)) + step(0.47, b.y) * step(h, 0.5);
			return vec4((abs(b.x) < 0.035 ? vec3(0.93, 0.83, 0.62) : vec3(0.82, 0.63, 0.42)) * (edge > 0.0 ? 0.6 : 1.0), 1.0);
		}
	} else if (kind == 9) {
		// mannequins
		float gx = abs(every(x, 1.9));
		vec3 cloth = stock(h2(vec2(floor(x / 1.9), s.z * 4.0)));
		if (h > 0.62 && h < 1.5 && gx < mix(0.36, 0.15, smoothstep(0.62, 1.15, h)) + 0.03 * smoothstep(1.2, 1.4, h)) return vec4(cloth * (abs(h - 1.16) < 0.03 ? 0.55 : 0.95), 1.0);
		if (length(vec2(gx, (h - 1.74) * 0.8)) < 0.095 || gx < 0.045 && h > 1.45 && h < 1.7) return vec4(0.94, 0.86, 0.76, 1.0);
		if (gx < 0.018 && h < 0.7 || gx < 0.2 && h < 0.03) return vec4(0.35, 0.36, 0.4, 1.0);
	} else if (kind == 10) {
		// a table of the ones they can't sell
		float gx = every(x, 2.6);
		if (abs(gx) < 0.95) {
			if (h > 0.7 && h < 0.77) return vec4(0.55, 0.36, 0.22, 1.0);
			if (h <= 0.7 && abs(gx) > 0.86 && abs(gx) < 0.93) return vec4(0.42, 0.27, 0.17, 1.0);
			float cell = floor(x / 0.31);
			float pile = 0.06 + 0.3 * h2(vec2(cell, s.x * 9.0));
			if (h >= 0.77 && h < 0.77 + pile && abs(every(x, 0.31)) < 0.125 && abs(gx) < 0.85) return vec4(stock(h2(vec2(cell, floor(h / 0.05)))) * (fract(h / 0.05) < 0.16 ? 0.6 : 0.95), 1.0);
		}
	}
	return vec4(0.0);
}

vec3 floor_col(vec2 p, vec3 s) {
	if (kind == 1) {
		vec2 g = floor(p / 0.8);
		vec3 c = mix(vec3(0.95, 0.93, 0.88), vec3(0.5, 0.6, 0.56), mod(g.x + g.y, 2.0));
		if (abs(p.x) < 0.75) c = abs(p.x) > 0.66 ? vec3(0.86, 0.68, 0.32) : vec3(0.7, 0.13, 0.16);
		return c;
	}
	if (kind == 2 || kind == 5) {
		vec2 g = floor(p / 0.42);
		return mix(vec3(0.95, 0.94, 0.92), s.x > 0.5 ? vec3(0.17, 0.18, 0.2) : vec3(0.75, 0.24, 0.22), mod(g.x + g.y, 2.0));
	}
	if (kind == 3) {
		return vec3(0.42, 0.48, 0.56) * (0.94 + 0.08 * mod(floor(p.x / 0.5) + floor(p.y / 0.5), 2.0));
	}
	if (kind == 4) {
		return mix(vec3(0.95), vec3(0.6, 0.78, 0.86), mod(floor(p.x / 0.4) + floor(p.y / 0.4), 2.0) * step(0.3, s.y));
	}
	if (kind == 6) {
		return h2(floor(p / 0.05)) > 0.93 ? stock(h2(floor(p / 0.05) + 3.0)) * 0.7 : vec3(0.2, 0.21, 0.24);
	}
	if (kind == 8) {
		return abs(abs(p.x) - 1.2) < 0.05 ? vec3(0.95, 0.78, 0.2) : vec3(0.6, 0.6, 0.61);
	}
	if (kind == 7 || kind == 9 || kind == 10) {
		float b = floor(p.x / 0.16);
		vec3 c = mix(vec3(0.62, 0.43, 0.27), vec3(0.76, 0.56, 0.36), h2(vec2(b, floor(p.y / 1.1 + b * 0.37))));
		if (abs(p.x) < 1.3 && p.y < -1.2 && p.y > -2.9) c = mix(c, stock(s.z), 0.6);
		return c;
	}
	// tiles
	vec2 g = floor(p / 0.5);
	vec3 a = mix(vec3(0.92, 0.9, 0.86), vec3(0.9, 0.78, 0.62), step(0.5, s.x));
	vec3 b = mix(vec3(0.55, 0.56, 0.6), vec3(0.62, 0.36, 0.26), step(0.5, s.x));
	return mix(a, b, mod(g.x + g.y, 2.0) * (0.5 + 0.5 * step(0.35, s.z)));
}

void fragment() {
	vec3 s = vec3(h1(v_seed), h1(v_seed + 7.3), h1(v_seed + 19.1));
	float floor_y = -dims.x;
	float ceil_y = dims.y - dims.x;
	float depth = dims.z;
	vec3 o = v_obj;
	vec3 d = normalize(v_obj - v_cam);
	float W = half_w + 0.5;
	float tx = ((d.x > 0.0 ? W : -W) - o.x) / d.x;
	float ty = ((d.y > 0.0 ? ceil_y : floor_y) - o.y) / d.y;
	float dz = min(d.z, -0.0001);
	float tz = (-depth - o.z) / dz;
	float t = min(tx, min(ty, tz));
	// a box in the room: a display table in the middle of a shop, or the counter at the back
	bool counter = kind == 1 || kind == 2;
	float bw = counter ? min(1.7, half_w * 0.75) : min(0.8, half_w * 0.4);
	float bz = counter ? -depth + 1.25 : -depth * 0.55;
	vec3 bmin = vec3(-bw, floor_y, bz - (counter ? 0.3 : 0.45));
	vec3 bmax = vec3(bw, floor_y + (counter ? 1.08 : 0.85), bz + (counter ? 0.3 : 0.45));
	vec3 inv = 1.0 / d;
	vec3 t0 = (bmin - o) * inv;
	vec3 t1 = (bmax - o) * inv;
	vec3 tmin = min(t0, t1);
	vec3 tmax = max(t0, t1);
	float tn = max(max(tmin.x, tmin.y), tmin.z);
	float tf = min(min(tmax.x, tmax.y), tmax.z);
	bool table = (kind == 0 || counter) && tn > 0.0 && tn < tf && tn < t;
	// the cut-outs
	float ts = (-min(depth * 0.36, 2.2) - o.z) / dz;
	vec4 cut = vec4(0.0);
	if (kind != 0 && ts < t) {
		vec3 q = o + d * ts;
		cut = standing(vec2(q.x, q.y - floor_y), W, s);
	}
	vec3 wall = mix(vec3(0.86, 0.82, 0.74), vec3(0.7, 0.82, 0.86), step(0.5, s.y));
	wall = mix(wall, vec3(0.88, 0.74, 0.68), step(0.8, s.z));
	vec3 room;
	float glow = 0.0;
	if (cut.a > 0.5) {
		room = cut.rgb;
		glow = cut.a > 1.5 ? 0.8 : 0.0;
	} else if (table) {
		vec3 p = o + d * tn;
		float h = p.y - floor_y;
		if (kind == 0) {
			if (p.y > bmax.y - 0.01) {
				// stock laid out on top
				vec2 g = floor(p.xz / 0.22);
				room = stock(h2(g + s.x * 9.0));
				if (h2(g * 1.3 + s.y) < 0.25) room = vec3(0.55, 0.42, 0.3);
			} else {
				room = vec3(0.55, 0.42, 0.3) * (0.85 + 0.15 * step(0.5, fract(p.y * 6.0)));
			}
		} else if (kind == 1) {
			room = h > 1.02 ? vec3(0.9, 0.72, 0.36) : vec3(0.5, 0.31, 0.19) * (fract(p.x / 0.45) < 0.07 || h < 0.12 ? 0.65 : 1.0);
		} else {
			// cakes under glass
			room = h > 1.02 ? vec3(0.93, 0.88, 0.8) : vec3(0.62, 0.44, 0.28) * (fract(p.x / 0.3) < 0.06 ? 0.75 : 1.0);
			if (h > 0.5 && h < 0.95 && abs(p.x) < bw - 0.08) {
				float row = floor((h - 0.5) / 0.225);
				float ih = h - 0.5 - row * 0.225;
				room = vec3(0.97, 0.93, 0.84);
				if (ih < 0.1 && abs(every(p.x, 0.19)) < 0.075) room = ih > 0.07 ? stock(h2(vec2(floor(p.x / 0.19), row))) : vec3(0.72, 0.47, 0.26);
				if (ih > 0.205) room = vec3(0.75, 0.78, 0.8);
			}
		}
	} else {
		vec3 p = o + d * t;
		float h = p.y - floor_y;
		if (t == ty && d.y < 0.0) {
			room = floor_col(p.xz, s);
		} else if (t == ty) {
			// the ceiling, and its rows of lights
			room = vec3(0.95, 0.95, 0.93);
			if (kind == 1) {
				float r = length(p.xz - vec2(0.0, -depth * 0.45));
				room = vec3(0.94, 0.88, 0.78) + vec3(0.12, 0.09, 0.03) * (1.0 - smoothstep(0.3, 1.8, r));
				glow = 1.0 - step(0.35, r);
			} else if (kind != 2 && abs(every(p.x, 1.6)) < 0.51 && abs(every(p.z, 1.5)) < 0.18) {
				room = vec3(1.0, 0.98, 0.9);
				glow = 1.0;
			}
		} else if (t == tx) {
			vec4 c = kind == 0 ? vec4(shelves(-p.z, h, s.x + 0.5, wall), 0.0) : back_wall(p.z + 57.0, h, W, s, wall);
			room = c.rgb * 0.9;
			glow = c.a;
		} else {
			vec4 c = back_wall(p.x, h, W, s, wall);
			room = c.rgb;
			glow = c.a;
		}
		room *= mix(clamp(1.12 - t / (depth * 1.6), 0.5, 1.0), 1.0, min(glow, 1.0));
	}
	// (the colours above are picked by eye: into linear light, and up to a well-lit room)
	vec3 col = pow(room, vec3(1.9)) * vec3(1.5, 1.42, 1.3);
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
