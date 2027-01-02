// What a boat leaves behind on the water (wake.gd): a ribbon along where its stern has just been, lying on the same
// waves as the sea itself (water.gdshader, heave). White and churned up behind the motor, two lines running apart, and
// a lace of foam in between that goes out like a light.
// UV.x: across (-1..1), UV.y: which point of the trail; pts: x, z, when it was there (s), how hard it was going (0..1).
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_schlick_ggx, skip_vertex_transform;

const int N = 44;
uniform vec4 pts[N];
uniform float now = 0.0;
uniform float life = 5.5;
uniform float beam = 2.0;       // m: how wide the boat is
uniform float spread = 1.0;     // m/s: how fast the two lines run apart
uniform float level = -1.2;
uniform float swell = 1.0;
uniform sampler2D foam : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D coast : repeat_disable, filter_linear;
uniform vec4 coast_box = vec4(-1000.0, -1500.0, 2500.0, 3000.0);

varying vec2 at;
varying float age;
varying float wide;
varying float strong;

const float NEAR = 170.0;
const vec4 LONG[4] = { vec4(0.80, 0.60, 31.0, 0.115), vec4(-0.43, 0.90, 21.0, 0.075), vec4(0.98, -0.17, 13.5, 0.045), vec4(0.30, 0.95, 9.1, 0.028) };

void vertex() {
	int i = int(UV.y + 0.5);
	vec4 q = pts[i];
	vec2 dir = pts[max(i - 1, 0)].xy - pts[min(i + 1, N - 1)].xy;
	dir = length(dir) > 0.01 ? normalize(dir) : vec2(0.0, 1.0);
	age = now - q.z;
	strong = q.w * step(age, life);
	wide = beam * 0.42 + spread * pow(max(age, 0.0), 0.8) * mix(0.5, 1.0, q.w);
	at = q.xy + vec2(-dir.y, dir.x) * UV.x * wide;
	// (the sea's own waves, or it'd float over them)
	vec4 shore = textureLod(coast, (at - coast_box.xy) / coast_box.zw, 0.0);
	float d = length(at - CAMERA_POSITION_WORLD.xz);
	float calm = (1.0 - smoothstep(NEAR * 0.45, NEAR, d)) * mix(0.35, 1.0, smoothstep(0.0, 40.0, shore.x)) * swell * (1.0 - 0.85 * shore.a);
	float up = 0.0;
	for (int j = 0; j < 4; j++) {
		float k = 6.2831853 / LONG[j].z;
		up += sin(dot(at, LONG[j].xy) * k - TIME * sqrt(9.81 * k) * 0.8) * LONG[j].w;
	}
	vec3 w = vec3(at.x, level + up * calm + 0.035, at.y);
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz * (1.0 - 0.004);
	NORMAL = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	float x = abs(UV.x) * wide;
	float lace = texture(foam, at / 5.3 + vec2(0.01, 0.014) * now).r * 0.75 + texture(foam, vec2(at.y, -at.x) / 2.1 - vec2(0.012, 0.008) * now).r * 0.5;
	float gone = clamp(age / life, 0.0, 1.0);
	float churn = (1.0 - smoothstep(0.25, 1.0, x / (beam * 0.40 + 0.30 * age))) * exp(-age * 0.75);
	float arm = (1.0 - smoothstep(0.0, 0.10 + 0.16 / (0.3 + age), abs(abs(UV.x) - 0.86))) * exp(-age * 0.42) * 0.85;
	float d = (churn * 0.98 + arm + 0.30 * (1.0 - gone) * (1.0 - smoothstep(0.7, 0.95, abs(UV.x)))) * strong;
	float a = smoothstep(1.0 - d, 1.55 - d * 0.5, lace + 0.16) * (1.0 - smoothstep(0.75, 1.0, gone));
	ALBEDO = vec3(0.90, 0.94, 0.95);
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
	ALPHA = clamp(a, 0.0, 0.88) * (1.0 - smoothstep(0.97, 1.0, abs(UV.x)));
}
