// The sea (islands.gd _sea): one round sheet that goes along with the camera, out past the horizon.
// Near you it really heaves; everything smaller than that is in its normals, from a patch of
// wind-blown water (waves.png) laid over itself at three sizes. How deep it is, and what sort of
// shore is near, comes from a map of the coast (sea.gd): turquoise over sand, dark by the quays,
// surf rolling up a beach, foam along a wall.
shader_type spatial;
render_mode specular_schlick_ggx, cull_back;

uniform sampler2D waves : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D foam : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coast : repeat_disable, filter_linear;   // metres to the waterline, is it a beach (0..1), metres of water, is it a lake (sea.gd)
uniform vec4 coast_box = vec4(-1000.0, -1500.0, 2500.0, 3000.0);               // where that map lies: x, z, how wide, how long
uniform vec3 deep : source_color = vec3(0.012, 0.13, 0.19);
uniform vec3 lagoon : source_color = vec3(0.10, 0.52, 0.55);
uniform vec3 sand : source_color = vec3(0.80, 0.71, 0.50);
uniform float swell = 1.0;
uniform vec3 eye;          // where the camera is. (Its own matrix would do, but for what moved since the last picture the engine works
                           // all this out again as it was then, and the water would seem to come along with whoever looks: a smear.)

// open boats: there's no sea inside them (sea.gd). Where the hull is (x, z) and which way it points (sin, cos); half as wide, half as
// long, how blunt the bow is, and the stern
uniform int hulls = 0;
uniform vec4 hull_at[8];
uniform vec4 hull_is[8];

varying vec3 w;
varying float lift;        // how high the swell is here (-1..1)

const float NEAR = 170.0;  // the swell flattens out towards here

// the long waves: direction, length (m), height (m)
const vec4 LONG[4] = { vec4(0.80, 0.60, 31.0, 0.115), vec4(-0.43, 0.90, 21.0, 0.075), vec4(0.98, -0.17, 13.5, 0.045), vec4(0.30, 0.95, 9.1, 0.028) };

vec3 heave(vec2 p, float t, out vec2 slope) {
	vec3 o = vec3(0.0);
	slope = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		float k = 6.2831853 / LONG[i].z;
		float a = dot(p, LONG[i].xy) * k - t * sqrt(9.81 * k) * 0.8;
		float s = sin(a);
		float c = cos(a);
		o += vec3(LONG[i].x * c * 0.9, s, LONG[i].y * c * 0.9) * LONG[i].w;
		slope += LONG[i].xy * (c * k * LONG[i].w);
	}
	return o;
}

void vertex() {
	vec2 at = VERTEX.xz + eye.xz;
	vec4 shore = textureLod(coast, (at - coast_box.xy) / coast_box.zw, 0.0);
	float d = length(VERTEX.xz);
	float calm = (1.0 - smoothstep(NEAR * 0.45, NEAR, d)) * mix(0.35, 1.0, smoothstep(0.0, 40.0, shore.x)) * swell * (1.0 - 0.85 * shore.a);
	vec2 sl;
	vec3 o = heave(at, TIME, sl) * calm;
	lift = o.y * 4.0;
	// up the sand and back
	o.y += (1.0 - shore.a) * shore.y * exp(-abs(shore.x) / 7.0) * 0.10 * sin(TIME * 0.71 + at.x * 0.043 + at.y * 0.031);
	w = vec3(at.x + o.x, (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).y + o.y, at.y + o.z);
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

// slope (rg) and what's lost of it in the distance (b: variance), height (a)
vec4 patch_at(vec2 uv, float strong) {
	vec4 s = texture(waves, uv);
	vec2 g = (s.rg * 2.0 - 1.0) * 3.5;
	float sq = s.a * 12.0;
	return vec4(g * strong, max(sq - dot(g, g), 0.0) * strong * strong, s.b * 2.0 - 1.0);
}

void fragment() {
	vec2 p = w.xz;
	for (int i = 0; i < hulls; i++) {
		vec2 d = p - hull_at[i].xy;
		vec2 q = vec2(d.x * hull_at[i].w - d.y * hull_at[i].z, d.x * hull_at[i].z + d.y * hull_at[i].w) / hull_is[i].xy;
		if (abs(q.y) < 1.0 && q.x * q.x < 1.0 - pow(abs(q.y), q.y < 0.0 ? hull_is[i].z : hull_is[i].w)) {
			discard;
		}
	}
	float t = TIME;
	float dist = length(w - CAMERA_POSITION_WORLD);
	vec4 shore = textureLod(coast, (p - coast_box.xy) / coast_box.zw, 0.0);
	float open = smoothstep(4.0, 70.0, shore.x) * (1.0 - shore.a);                 // sheltered by the coast, or out at sea

	// the wind's not the same everywhere: smooth patches and ruffled ones, hundreds of metres wide
	float wind = texture(waves, p / 1730.0 + vec2(t * 0.0011, 0.0)).b * 0.6 + texture(waves, p.yx / 517.0 - vec2(0.0, t * 0.0017)).b * 0.4;
	wind = smoothstep(0.36, 0.66, wind);
	float rough_sea = mix(0.55, 1.0, open) * mix(0.62, 1.2, wind);

	vec2 sl;
	heave(p, t, sl);
	float long_near = 1.0 - smoothstep(90.0, 420.0, dist);
	vec4 a1 = patch_at(p / 47.0 + vec2(0.021, 0.013) * t, 0.085);
	vec4 a2 = patch_at(vec2(p.x * 0.857 - p.y * 0.515, p.x * 0.515 + p.y * 0.857) / 29.0 - vec2(0.012, 0.027) * t, 0.07);
	vec4 b1 = patch_at(vec2(p.x * 0.31 + p.y * 0.95, -p.x * 0.95 + p.y * 0.31) / 9.7 + vec2(0.05, 0.034) * t, 0.075);
	vec4 b2 = patch_at(vec2(p.x * 0.97 + p.y * 0.24, -p.x * 0.24 + p.y * 0.97) / 4.3 - vec2(0.062, 0.094) * t, 0.05);
	vec4 c1 = patch_at(vec2(p.x * 0.62 - p.y * 0.785, p.x * 0.785 + p.y * 0.62) / 211.0 + vec2(0.0031, 0.0042) * t, 0.07);   // (what's left to see of it all from the air)
	vec2 g = sl * swell * mix(0.35, 1.0, open) * long_near + (a1.xy + a2.xy + b1.xy + b2.xy + c1.xy) * rough_sea;
	float lost = (a1.z + a2.z + b1.z + b2.z + c1.z) * rough_sea * rough_sea + 0.0009 * (1.0 - long_near);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));

	// what you look down into: sand under a few metres of green, or nothing but deep water
	vec3 V = normalize(CAMERA_POSITION_WORLD - w);
	// what a wave mirrors is never the ground below the horizon: it'd be the next wave, or the sky
	float rough = clamp(sqrt(0.002 + lost * 1.3), 0.0, 0.42);
	vec3 R = reflect(-V, n);
	float least = 0.05 + 0.75 * rough;
	R.y = R.y < least ? least + 0.3 * (least - R.y) : R.y;
	n = normalize(normalize(R) + V);
	float metres = shore.z;
	float path = metres / max(0.35 + 0.65 * V.y, 0.3);
	vec3 clear = exp(-path * vec3(0.95, 0.24, 0.20));
	float height = lift * 0.4 + (a1.a + a2.a) * 0.35;
	vec3 body = mix(mix(deep, vec3(0.02, 0.10, 0.10), shore.a), mix(lagoon, vec3(0.09, 0.27, 0.22), shore.a), exp(-metres * 0.30) * 0.95);     // (a lake's browner)
	body = mix(body, lagoon * 0.8, clamp(height * 0.28 + 0.05, 0.0, 0.4) * (1.0 - smoothstep(60.0, 500.0, dist)));   // light through the crests
	vec3 col = body * (1.0 - clear) + sand * clear * 0.85;
	col *= mix(0.92, 1.12, wind);

	// foam: caps on the open sea, a lace of it where it has been, surf on a beach, a line along a wall
	vec2 fp = p + g * 1.2;
	vec3 f1 = texture(foam, fp / 11.0 + vec2(0.008, 0.012) * t).rgb;
	vec3 f2 = texture(foam, vec2(fp.y, -fp.x) / 4.7 - vec2(0.014, 0.006) * t).rgb;
	float lace = clamp(f1.r * 0.9 + f2.r * 0.55, 0.0, 1.0);
	float crest = a1.a * 0.9 + a2.a * 0.7 + lift * 0.18 * long_near;
	float caps = smoothstep(0.42, 0.72, crest * 0.62 + b1.a * 0.72 - 0.30 * (1.0 - wind)) * open;
	float white = caps * smoothstep(0.10, 0.7, lace + caps * 0.35) * (1.0 - smoothstep(300.0, 1500.0, dist));
	white += f1.g * f1.b * 0.10 * open * (1.0 - smoothstep(60.0, 220.0, dist));
	// waves rolling in: each comes up to the sand, breaks, and slides back
	float along = 1.9 * sin(p.x * 0.083 + p.y * 0.061) + 1.5 * sin(p.x * 0.031 - p.y * 0.147 + 1.7) + 0.7 * sin(p.x * 0.26 + p.y * 0.21 + t * 0.1);
	float x = shore.x + along;
	float roll = fract(x / 11.0 + t * 0.085);
	float breaker = smoothstep(0.80, 0.97, roll) * (1.0 - smoothstep(0.985, 1.0, roll));
	float wash = smoothstep(0.0, 0.8, roll) * 0.42;
	float zone = (1.0 - smoothstep(10.0, 27.0, x)) * shore.y * (1.0 - shore.a);
	float surf = zone * clamp(breaker * (0.55 + lace) + wash * smoothstep(0.25, 0.9, lace), 0.0, 1.0);
	surf += (1.0 - shore.a) * shore.y * (1.0 - smoothstep(0.0, 2.2, shore.x + sin(t * 0.71 + along * 0.4) * 0.6)) * smoothstep(0.12, 0.7, lace + 0.25) * 0.8;
	float wall = (1.0 - shore.a) * (1.0 - shore.y) * (1.0 - smoothstep(0.15, 1.7 + f1.b * 1.6 + lift * 0.4, shore.x)) * smoothstep(0.25, 0.85, lace + 0.1);
	white = clamp(white + surf + wall * 0.75, 0.0, 1.0);

	ALBEDO = mix(col, vec3(0.90, 0.94, 0.95), white * 0.92);
	ROUGHNESS = mix(rough, 0.75, white);
	SPECULAR = 0.5;
	METALLIC = 0.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(mix(n, vec3(0.0, 1.0, 0.0), white * 0.4), 0.0)).xyz);
}
