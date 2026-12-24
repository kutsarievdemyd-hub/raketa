// The trees far away (woods.gd): each is one picture out of ten (make_plants.py), the one taken from nearest
// to where you are, lit as the real one would be. Close by the real one takes over.
shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_schlick_ggx;

uniform sampler2D pictures : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D ways : filter_linear_mipmap, repeat_disable;
uniform vec4 body[25];                       // of each row: where its middle is, half its size
uniform float from = 120.0;
uniform float soft = 3.0;                   // (what the real one leaves out is what this one shows)

varying flat vec3 tone;
varying flat float ghost;
varying vec3 right;
varying vec3 up;
varying vec3 back;

void vertex() {
	int row = int(INSTANCE_CUSTOM.x);
	vec3 foot = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[1].xyz);
	vec3 eye = MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	float dist = max(distance(foot.xz, eye.xz), abs(foot.y - eye.y));
	ghost = clamp((from - dist) / soft + 0.5, 0.0, 1.0);
	tone = INSTANCE_CUSTOM.yzw;
	vec3 mid = foot + vec3(0.0, body[row].x * size, 0.0);
	vec3 to = eye - mid;
	float el = atan(to.y, length(to.xz));
	float turn = atan(MODEL_MATRIX[2].x, MODEL_MATRIX[2].z);
	float az = atan(to.x, to.z) - turn;
	int view;
	if (el < 0.36) {
		view = (int(floor(az / 1.5707963 + 0.5)) % 4 + 4) % 4;
	} else if (el < 0.92) {
		view = 4 + (int(floor(az / 1.5707963 + 0.5)) % 4 + 4) % 4;
	} else {
		view = 8 + (int(floor(az / 1.5707963 + 0.5)) % 2 + 2) % 2;
	}
	back = normalize(to);
	right = normalize(cross(vec3(0.0, 1.0, 0.0), back));
	if (el < 0.36) {
		back = normalize(vec3(back.x, 0.06 * length(back.xz), back.z));
	}
	up = cross(back, right);
	vec2 q = VERTEX.xy;                     // (-1 … 1)
	int cell = row * 10 + view;
	UV = (vec2(float(cell % 16), float(cell / 16)) + vec2(q.x, -q.y) * 0.5 + 0.5) / 16.0;
	vec3 at = mid + (right * q.x + up * q.y) * body[row].y * size;
	if (ghost >= 0.999 || size < 0.01) {
		at = foot;
	}
	VERTEX = (inverse(MODEL_MATRIX) * vec4(at, 1.0)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(back, 0.0)).xyz);
}

void fragment() {
	if (ghost > 0.001) {
		float d = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (d >= 1.0 - ghost) {
			discard;
		}
	}
	vec4 c = texture(pictures, UV);
	if (c.a < 0.5) {
		discard;
	}
	vec3 f = texture(ways, UV).rgb;
	vec2 s = f.xy * 2.0 - 1.0;
	float z = sqrt(max(1.0 - dot(s, s), 0.05));
	vec3 n = normalize(right * s.x + up * s.y + back * z);
	float open = f.b;
	ALBEDO = c.rgb * tone * mix(0.42, 1.0, open);
	// (light comes through leaves, not through snow)
	float most = max(c.r, max(c.g, c.b));
	float leaf = smoothstep(0.12, 0.4, (most - min(c.r, min(c.g, c.b))) / max(most, 0.01));
	ALBEDO *= mix(vec3(0.80, 0.84, 0.90), vec3(1.0), leaf);
	BACKLIGHT = c.rgb * tone * vec3(0.45, 0.5, 0.28) * open * leaf;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
	AO = mix(0.35, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
