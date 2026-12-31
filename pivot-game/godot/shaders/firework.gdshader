// A firework (fireworks.gd): one mesh of a couple of hundred quads. Till `age` is 0 it's a spark on its way up, with a
// tail; from then on every star flies off its own way, is slowed down by the air, sinks and goes out. The card works out
// where they all are.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, shadows_disabled, depth_draw_never, skip_vertex_transform, fog_disabled;

instance uniform float age = -2.0;
instance uniform float life = 2.4;
instance uniform float wide = 30.0;          // m: how far the stars get
instance uniform float high = 90.0;          // m: how far down it started
instance uniform vec4 one : source_color = vec4(1.0);
instance uniform vec4 two : source_color = vec4(1.0);
instance uniform float sort = 0.0;           // 0 a ball, 1 a willow (long tails, sinks), 2 a ring, 3 a ball that crackles

varying vec3 tint;
varying float bright;

const float RISE = 1.6;

vec3 star(float t, vec3 v, float willow) {
	float k = mix(1.9, 1.15, willow);
	vec3 p = v * wide * (1.0 - exp(-k * t)) * mix(1.0, 0.8, willow);
	p.y -= mix(3.2, 6.5, willow) * (t - (1.0 - exp(-k * t)) / k) * wide / 30.0;
	return p;
}

void vertex() {
	vec3 mid = MODEL_MATRIX[3].xyz;
	vec3 v = INSTANCE_CUSTOM.xyz;
	float rnd = INSTANCE_CUSTOM.w;
	float willow = step(0.5, sort) * step(sort, 1.5);
	float ring = step(1.5, sort) * step(sort, 2.5);
	vec3 p;
	vec3 q;
	float size;
	if (age < 0.0) {
		// going up: a bright head, and sparks that stay behind
		float back = rnd * rnd * 0.5;
		float t = clamp((age - back) / RISE, -1.0, 0.0);
		p = mid - vec3(0.0, high * t * t, 0.0) + vec3(sin(rnd * 91.0), -back * 4.0, cos(rnd * 57.0)) * back * 1.2;
		q = p - vec3(0.0, 0.6, 0.0);
		size = 0.16;
		tint = mix(vec3(1.0, 0.78, 0.42), vec3(1.0), 1.0 - rnd);
		bright = (1.0 - back * 2.0) * step(-RISE, age) * step(rnd, 0.45) * 2.5;
	} else {
		vec3 d = mix(v, normalize(vec3(v.x, v.y * 0.12, v.z) + vec3(0.0001)) * (0.94 + 0.06 * rnd), ring);
		float tail = mix(0.10, 0.42, willow);
		p = mid + star(age, d, willow);
		q = mid + star(max(age - tail * min(1.0, age * 2.0 + 0.2), 0.0), d, willow);
		float left = clamp(1.0 - age / (life * (0.75 + 0.25 * rnd)), 0.0, 1.0);
		size = wide * mix(0.0105, 0.007, willow) * (0.55 + 0.45 * left);
		tint = mix(one.rgb, two.rgb, smoothstep(0.25, 0.6, age / life + 0.25 * (rnd - 0.5)));
		tint = mix(vec3(1.0), tint, smoothstep(0.0, 0.22, age));
		float twinkle = 0.55 + 0.45 * sin(age * (26.0 + 30.0 * rnd) + rnd * 60.0);
		bright = pow(left, 0.8) * mix(1.0, twinkle, smoothstep(0.35, 0.6, age / life)) * 3.4;
		if (sort > 2.5) {
			bright *= mix(1.0, step(0.62, fract(sin(floor(age * 22.0) * 12.9 + rnd * 437.0) * 4375.5)) * 2.6, smoothstep(0.4, 0.5, age / life));
		}
	}
	// a stroke from q to p, always facing you
	vec3 a = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 b = (VIEW_MATRIX * vec4(q, 1.0)).xyz;
	size = max(size, -a.z * 0.0011);          // (never thinner than a pixel or so)
	vec3 along = a - b;
	vec2 u = length(along.xy) > 0.0001 ? normalize(along.xy) : vec2(0.0, 1.0);
	vec3 side = vec3(-u.y, u.x, 0.0);
	vec3 at = mix(b, a, UV.y) + side * (UV.x - 0.5) * 2.0 * size + vec3(u, 0.0) * (UV.y - 0.5) * 2.0 * size;
	VERTEX = bright > 0.004 ? at : vec3(0.0, 0.0, 1e6);
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float x = abs(UV.x - 0.5) * 2.0;
	float body = (1.0 - x) * (1.0 - x) * smoothstep(0.0, 0.85, UV.y) * smoothstep(1.0, 0.9, UV.y);
	ALBEDO = tint * bright * body + vec3(bright * body * body * 0.35);
}
