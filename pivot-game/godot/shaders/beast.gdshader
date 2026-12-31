// Animals, a herd at a time (scripts/herds.gd). There are no bones: every corner knows what it belongs to
// (tools/make_beasts.py) and how much, and is turned about where that part's joined on.
// COLOR rgb square-rooted colour, a baked occlusion; UV2 x roughness, y what it's made of / 32;
// CUSTOM0 x part / 16 (0 body, 1 head, 2-5 legs front left, front right, back left, back right, 6 tail, 7-8 wings), y how much, z how much of it's below the knee.
// INSTANCE_CUSTOM x where in its stride (0..1), y how hard it's walking (0..1; beyond that: legs in the air), z which way its head is (up +), w which coat (0..1) + 2 x how far its wings are out (0..8)
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec3 pivots[8];
uniform vec3 knees[4];
uniform vec3 dyes[4];
uniform vec3 patch = vec3(0.02);
uniform vec4 neck = vec4(0.0, 1.0, 0.0, 0.0);   // which way it points; how much longer it gets on the way down to the grass (m)
uniform vec3 skull = vec3(0.0);                 // where the head sits on it
uniform vec2 graze = vec2(1.2, 1.0);            // how far down that is, the neck and the head (rad)
uniform float spots = 0.0;        // big patches (a cow)
uniform float dots_ = 0.0;        // little ones (a deer)
uniform int wing = 0;             // 0 none, 1 a bird's (folded away), 2 flippers, 3 claws
uniform float hops = 0.0;
uniform float waddle = 0.0;
uniform float swing = 0.55;

varying vec3 at;
varying vec3 dye;
varying flat float seed;

vec3 turn_x(vec3 v, float a) {
	float c = cos(a), s = sin(a);
	return vec3(v.x, v.y * c - v.z * s, v.y * s + v.z * c);
}

vec3 turn_z(vec3 v, float a) {
	float c = cos(a), s = sin(a);
	return vec3(v.x * c - v.y * s, v.x * s + v.y * c, v.z);
}

vec3 turn_y(vec3 v, float a) {
	float c = cos(a), s = sin(a);
	return vec3(v.x * c + v.z * s, v.y, -v.x * s + v.z * c);
}

void vertex() {
	at = VERTEX;
	float code = INSTANCE_CUSTOM.w;
	float out_ = floor(code * 0.5) / 8.0;
	seed = code - out_ * 16.0;
	dye = dyes[int(clamp(seed * 4.0, 0.0, 3.0))];
	int part = int(CUSTOM0.x * 16.0 + 0.5);
	float much = CUSTOM0.y;
	float ph = INSTANCE_CUSTOM.x * TAU;
	float go = min(INSTANCE_CUSTOM.y, 1.0);
	float wild = max(INSTANCE_CUSTOM.y - 1.0, 0.0);
	float t = TIME + seed * 40.0;
	vec3 v = VERTEX;
	vec3 n = NORMAL;
	if (part == 1) {
		vec3 p = pivots[0];
		float down = clamp(-INSTANCE_CUSTOM.z, 0.0, 1.0);
		float a = INSTANCE_CUSTOM.z > 0.0 ? INSTANCE_CUSTOM.z : -down * graze.x;
		// pulling at the grass; a nod with every step
		float nod = (down > 0.6 ? sin(t * 7.0) * 0.05 + sin(t * 1.3) * 0.06 : sin(t * 0.9) * 0.04) + sin(ph * 2.0) * 0.06 * go;
		a += nod * 0.5;
		float c = (INSTANCE_CUSTOM.z > 0.0 ? INSTANCE_CUSTOM.z : -down * graze.y) + nod;
		float b = sin(t * 0.37) * smoothstep(0.2, 0.9, sin(t * 0.23)) * 0.5 * (1.0 - go) * (1.0 - down * 0.6) + wild * sin(t * 19.0) * 0.3;
		vec3 longer = turn_x(neck.xyz, a) * neck.w * down * down;
		vec3 on_neck = turn_x(v - p, a * much) + longer * much;
		vec3 on_head = turn_x(skull - p, a) + longer + turn_x(v - skull, c);
		float k = smoothstep(0.7, 1.0, much);
		v = turn_y(mix(on_neck, on_head, k), b * much) + p;
		n = turn_y(turn_x(n, mix(a * much, c, k)), b * much);
	} else if (part >= 2 && part <= 5) {
		vec3 p = pivots[part - 1];
		vec3 k = knees[part - 2];
		// (diagonal pairs together; somebody who hops: front and back)
		float f = ph + (hops > 0.5 ? (part >= 4 ? 2.4 : 0.0) : ((part == 2 || part == 5) ? 0.0 : PI));
		float a = sin(f) * swing * go;
		float b = -max(cos(f), 0.0) * 1.1 * go;
		if (part <= 3) {
			b *= 1.15;
		}
		a += wild * sin(t * 21.0 + float(part) * 2.1) * 0.95;
		b -= wild * (0.5 + 0.5 * sin(t * 17.0 + float(part) * 1.3)) * 0.8;
		float kb = CUSTOM0.z;
		v = turn_x(v - k, b * kb) + k;
		n = turn_x(n, b * kb);
		v = turn_x(v - p, a * much) + p;
		n = turn_x(n, a * much);
	} else if (part == 6) {
		vec3 p = pivots[5];
		float a = sin(t * 1.9) * smoothstep(-0.2, 0.7, sin(t * 0.41)) * 0.55 + sin(ph) * 0.12 * go;
		v = turn_x(turn_z(v - p, a * much), (0.10 * sin(t * 1.1) + 0.9 * wild) * much) + p;
		n = turn_z(n, a * much);
	} else if (part >= 7 && wing > 0) {
		float s = part == 7 ? -1.0 : 1.0;
		vec3 r = v - pivots[part - 1];
		if (wing == 1) {
			float d = abs(r.x);
			vec3 shut = vec3(s * (r.y + 0.012), -r.z * 0.72 - d * 0.10, d * 0.60 - 0.02);
			vec3 shut_n = vec3(s * n.y, -n.z, 0.2);
			float beat = sin(t * (13.0 + seed * 3.0) - d * 3.0);
			float a = s * (beat * 0.75 + 0.18);
			vec3 open = turn_z(r, a);
			v = mix(shut, open, out_) + pivots[part - 1];
			n = normalize(mix(shut_n, turn_z(n, a), out_));
		} else if (wing == 2) {
			float a = -s * mix(1.32 - 0.12 * go - 0.10 * abs(sin(ph)) * go, 0.15 + 0.35 * sin(t * 16.0), max(out_, wild));
			v = turn_z(r, a) + pivots[part - 1];
			n = turn_z(n, a);
		} else {
			float a = s * (0.12 * sin(t * 2.3 + s) + wild * sin(t * 20.0) * 0.5);
			v = turn_z(r, a) + pivots[part - 1];
			n = turn_z(n, a);
		}
	}
	// the whole of it: up and down with the legs, from side to side (penguins)
	v.y += abs(sin(ph)) * go * (hops > 0.5 ? 0.14 : 0.02) * (0.4 + pivots[1].y);
	if (waddle > 0.0) {
		float a = sin(ph) * waddle * go + sin(t * 0.8) * 0.02;
		v = turn_z(v, a);
		n = turn_z(n, a);
	}
	VERTEX = v;
	NORMAL = n;
}

float hash(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void fragment() {
	int stuff = int(round(UV2.y * 32.0));
	vec3 c = COLOR.rgb * COLOR.rgb;
	float ao = COLOR.a;
	float r = UV2.x;
	float spec = 0.3;
	float facing = clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0);
	if (stuff == 8 || stuff == 4) {
		c *= dye;
		vec3 q = at + seed * vec3(37.0, 11.0, 23.0);
		if (spots > 0.0) {
			float s = noise(q * 2.7) * 0.75 + noise(q * 6.0) * 0.25;
			float w = max(fwidth(s), 0.008);
			c = mix(c, patch, smoothstep(0.53 - w, 0.53 + w, s));
		}
		if (dots_ > 0.0 && at.y > pivots[1].y) {
			vec3 g = q * 11.0;
			vec3 i = floor(g);
			float d = length(fract(g) - 0.5 - 0.25 * (vec3(hash(i), hash(i + 3.1), hash(i + 5.7)) - 0.5));
			c = mix(c, vec3(0.75, 0.66, 0.50), (1.0 - smoothstep(0.16, 0.22, d)) * step(0.35, hash(i + 9.0)) * step(abs(at.z), 0.5));
		}
		float near = smoothstep(9.0, 2.0, -VERTEX.z);
		c *= mix(1.0, 0.80 + 0.40 * noise(at * vec3(170.0, 60.0, 90.0)), near) * (0.94 + 0.12 * noise(at * 7.0));
		c += c * pow(1.0 - facing, 2.0) * 0.45;
		r = 0.92;
		spec = 0.15;
	} else if (stuff == 7) {
		CLEARCOAT = 0.8;
		CLEARCOAT_ROUGHNESS = 0.05;
		spec = 0.6;
	} else if (stuff == 6) {
		METALLIC = 0.85;
	}
	c = min(c, vec3(0.9));
	ALBEDO = c * mix(vec3(1.0), c * 0.6 + 0.4, 1.0 - ao);
	ROUGHNESS = r;
	SPECULAR = spec;
	AO = ao;
	AO_LIGHT_AFFECT = 0.45;
}
