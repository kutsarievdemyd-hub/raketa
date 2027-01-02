// Bits flying about after something breaks (burst.gd): glass, bricks, splinters. Each piece is
// thrown, falls, bounces once and lies where it landed; the card works all of that out from how
// long ago it began.
shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, depth_draw_opaque, diffuse_burley, specular_schlick_ggx;

instance uniform float age = 0.0;
instance uniform float life = 16.0;
uniform float floor_y = 0.0;
uniform float gravity = 11.0;
uniform float bounce = 0.28;
uniform float rough = 0.85;
uniform float shine = 0.4;
uniform float see = 1.0;            // (glass: you see through it a little)
uniform sampler2D skin : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float skin_scale = 1.0;

varying vec3 tint;
varying vec3 own;
varying vec3 own_n;

mat3 turn(vec3 a, float r) {
	float s = sin(r);
	float c = cos(r);
	float k = 1.0 - c;
	return mat3(vec3(k * a.x * a.x + c, k * a.x * a.y + a.z * s, k * a.z * a.x - a.y * s),
		vec3(k * a.x * a.y - a.z * s, k * a.y * a.y + c, k * a.y * a.z + a.x * s),
		vec3(k * a.z * a.x + a.y * s, k * a.y * a.z - a.x * s, k * a.z * a.z + c));
}

void vertex() {
	mat3 b = mat3(MODEL_MATRIX);
	vec3 p0 = MODEL_MATRIX[3].xyz;
	vec3 v = INSTANCE_CUSTOM.xyz;
	float spin = INSTANCE_CUSTOM.w;
	tint = COLOR.rgb;
	own = VERTEX * vec3(length(b[0]), length(b[1]), length(b[2]));
	own_n = NORMAL;
	float seat = COLOR.a * 0.25;                     // half its thickness: how far off the floor it rests
	float h = max(p0.y - floor_y - seat, 0.0);
	float t1 = (v.y + sqrt(max(v.y * v.y + 2.0 * gravity * h, 0.0))) / gravity;
	float vy = gravity * t1 - v.y;                   // how fast it comes down
	float t2 = 2.0 * bounce * vy / gravity;
	vec3 p;
	if (age < t1) {
		p = p0 + v * age;
		p.y -= 0.5 * gravity * age * age;
	} else {
		float s = min(age - t1, t2);
		p = p0 + v * t1;
		p.xz += v.xz * 0.42 * s;
		p.y = floor_y + seat + bounce * vy * s - 0.5 * gravity * s * s;
		// (then it slides a hand further)
		float slide = clamp((age - t1 - t2) / 0.35, 0.0, 1.0);
		p.xz += v.xz * 0.42 * 0.12 * slide * (2.0 - slide);
	}
	float rnd = fract(sin(dot(p0.xz, vec2(12.9898, 78.233)) + p0.y * 37.7) * 43758.5453);
	vec3 axis = normalize(vec3(rnd - 0.5, fract(rnd * 7.13) - 0.5, fract(rnd * 13.7) - 0.5) + 0.001);
	vec3 off = b * VERTEX;
	vec3 nn = normalize(b * (NORMAL / max(vec3(dot(b[0], b[0]), dot(b[1], b[1]), dot(b[2], b[2])), vec3(1e-6))));
	mat3 q = turn(axis, spin * min(age, t1 + t2));
	off = q * off;
	nn = q * nn;
	// it ends up lying flat, whichever way round
	float lie = smoothstep(t1, t1 + t2 + 0.02, age);
	mat3 flat_q = turn(vec3(0.0, 1.0, 0.0), rnd * 6.2831);
	vec3 off2 = flat_q * own;
	off = mix(off, off2, lie);
	nn = normalize(mix(nn, flat_q * NORMAL, lie));
	float k = 1.0 - smoothstep(life - 1.2, life, age);
	vec3 w = p + off * k;
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(nn, 0.0)).xyz;
}

void fragment() {
	vec3 a = abs(own_n);
	vec2 uv = a.y > a.x && a.y > a.z ? own.xz : a.x > a.z ? own.zy : own.xy;
	ALBEDO = tint * texture(skin, uv * skin_scale + vec2(tint.r * 3.7, tint.g * 1.9)).rgb;
	ROUGHNESS = rough;
	SPECULAR = shine;
	if (see < 0.99) {
		ALPHA = see;
	}
}
