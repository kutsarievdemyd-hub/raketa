// A country road (isle.gd): UV is where on it you are, in metres: across (0 in the middle), and along.
// Tarmac with its lines, the tracks the wheels keep to, patches and cracks, crumbling edges with gravel
// on them; or a dirt track: two ruts with grass between.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2DArray skins : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float asphalt = 0.0;          // the layers it's made of
uniform float gravel = 28.0;
uniform float dirt = 27.0;
uniform float turf = 7.0;
uniform vec3 tar : source_color = vec3(0.80, 0.79, 0.77);
uniform vec3 turf_tint : source_color = vec3(1.0);
uniform vec3 stones : source_color = vec3(1.0);
uniform float wide = 4.2;
uniform bool track = false;
uniform float snowy = 0.0;
uniform float snow = 25.0;

varying vec3 at;
varying vec3 facing;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = MODEL_NORMAL_MATRIX * NORMAL;
}

// 1 between a and b, its edges as soft as a pixel is wide
float band(float x, float a, float b, float px) {
	return clamp((x - a) / px + 0.5, 0.0, 1.0) * clamp((b - x) / px + 0.5, 0.0, 1.0);
}

void fragment() {
	vec3 n = normalize(facing);
	vec4 near_g = texture(grunge, at.xz * 0.055);
	float far_g = texture(grunge, at.xz * 0.0083 + vec2(0.31, 0.77)).a;
	vec4 mid_g = texture(grunge, at.zx * 0.017 + vec2(0.13, 0.47));
	float x = UV.x;
	float off = abs(x);
	vec3 col;
	vec3 f;
	float rough;
	if (track) {
		col = texture(skins, vec3(at.xz * 0.25, dirt)).rgb;
		f = texture(reliefs, vec3(at.xz * 0.25, dirt)).rgb;
		rough = f.z;
		float rut = exp(-pow((off - 0.86) / 0.42, 2.0));
		col *= mix(1.08, 0.72, rut * (0.6 + 0.4 * mid_g.a));
		// grass down the middle and creeping in from the sides
		vec3 g = texture(skins, vec3(at.xz / 3.0, turf)).rgb * turf_tint;
		float grown = max(smoothstep(0.5, 0.05, off + (near_g.r - 0.5) * 0.9), smoothstep(wide - 1.0, wide + 0.1, off + (near_g.b - 0.5) * 1.5));
		grown *= smoothstep(0.2, 0.55, mid_g.a + 0.18);
		col = mix(col, g, grown * 0.9);
		// a puddle that never quite dries
		float pool = rut * smoothstep(0.70, 0.82, mid_g.r);
		col *= mix(1.0, 0.45, pool);
		rough = mix(rough, 0.08, pool);
		n = normalize(mix(n + vec3(f.x * 2.0 - 1.0, 0.0, -(f.y * 2.0 - 1.0)) * 0.8, n, pool));
	} else {
		float px = max(fwidth(UV.x), fwidth(UV.y) * 0.3) + 0.006;
		col = texture(skins, vec3(at.xz / 6.0, asphalt)).rgb * tar;
		f = texture(reliefs, vec3(at.xz / 6.0, asphalt)).rgb;
		rough = f.z;
		// darker and smoother where the tyres go, a stripe of old oil between
		float lane = abs(off - wide * 0.47);
		float tyre = exp(-pow((lane - 0.78) / 0.30, 2.0));
		float oil = exp(-pow(lane / 0.24, 2.0));
		col *= 1.0 - tyre * 0.16 - oil * 0.14 * smoothstep(0.35, 0.7, mid_g.r);
		rough -= tyre * 0.10;
		// mended in places, and cracked along the edges
		vec2 plot = floor(vec2(x / 1.9, UV.y / 9.0));
		float luck = fract(sin(dot(plot, vec2(12.9898, 78.233))) * 43758.5453);
		if (luck > 0.965) {
			vec2 q = abs(fract(vec2(x / 1.9, UV.y / 9.0)) - 0.5);
			float in_ = band(q.x, -1.0, 0.44, px / 1.9) * band(q.y, -1.0, 0.36, 0.01);
			col *= mix(1.0, 0.86, in_);
			float seam = in_ * (1.0 - band(q.x, -1.0, 0.42, px / 1.9) * band(q.y, -1.0, 0.352, 0.01));
			col *= mix(1.0, 0.72, seam);
		}
		float crack = smoothstep(0.014, 0.0, abs(texture(grunge, UV * vec2(0.055, 0.035)).b - 0.5)) * smoothstep(0.45, 0.75, mid_g.a);
		col *= 1.0 - 0.45 * crack;
		// the paint: two lines at the sides, one down the middle (dashes, or two when it bends out of sight)
		float worn = smoothstep(0.22, 0.52, near_g.r + (mid_g.r - 0.5) * 0.6 + 0.16);
		float line = band(off, wide - 0.42, wide - 0.30, px);
		col = mix(col, vec3(0.80, 0.80, 0.77), line * 0.86 * worn);
		float two = step(0.55, fract(floor(UV.y / 180.0) * 0.618));
		float dash = mix(band(off, -1.0, 0.065, px) * band(mod(UV.y, 9.0), 0.0, 3.6, 0.05), band(off, 0.075, 0.185, px), two);
		col = mix(col, vec3(0.83, 0.58, 0.10), dash * 0.9 * worn);
		rough = mix(rough, 0.55, (line + dash) * worn * 0.6);
		// the edge breaks off into gravel
		float edge = smoothstep(wide - 0.12, wide + 0.12, off + (near_g.b - 0.5) * 0.55);
		vec3 g = texture(skins, vec3(at.xz / 2.5, gravel)).rgb * stones;
		vec3 gf = texture(reliefs, vec3(at.xz / 2.5, gravel)).rgb;
		col = mix(col, g, edge);
		f = mix(f, gf, edge);
		rough = mix(rough, gf.z, edge);
		n = normalize(n + vec3(f.x * 2.0 - 1.0, 0.0, -(f.y * 2.0 - 1.0)) * 0.85);
	}
	if (snowy > 0.0) {
		// ploughed: packed snow in the middle and at the sides, tarmac where the wheels go
		float bare = track ? 0.0 : exp(-pow((abs(off - wide * 0.47) - 0.78) / 0.42, 2.0));
		float lies = clamp(1.05 - bare * (0.75 + 0.5 * mid_g.a) + (near_g.r - 0.5) * 0.7, 0.0, 1.0) * snowy;
		vec3 s = texture(skins, vec3(at.xz / 5.0, snow)).rgb;
		col = mix(col, s * vec3(0.90, 0.92, 0.95), lies);
		rough = mix(rough, 0.8, lies);
	}
	col *= 1.0 + (near_g.r - 0.5) * 0.16 + (far_g - 0.5) * 0.24;
	ALBEDO = col;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	SPECULAR = 0.3;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
