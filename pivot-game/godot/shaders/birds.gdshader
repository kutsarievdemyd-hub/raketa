// Birds going round in circles. INSTANCE_CUSTOM: where on its circle one starts, how fast it goes
// round (and which way), how wide the circle is, how high; the instance's place is the middle.
shader_type spatial;
render_mode cull_disabled, specular_disabled;

const float TO_LINEAR = 2.2;

void vertex() {
	float ph = INSTANCE_CUSTOM.x;
	float sp = INSTANCE_CUSTOM.y;
	float r = INSTANCE_CUSTOM.z;
	float side = sign(sp);
	float a = ph + TIME * sp;
	// flapping for a bit, then gliding (each in its own time)
	float cyc = mod(TIME + fract(ph * 7.31) * 6.0, 6.0);
	float work = smoothstep(0.0, 0.25, cyc) * (1.0 - smoothstep(1.4, 1.8, cyc));
	float beat = TIME * 11.0 + ph * 5.0;
	float arm = mix(0.14, sin(beat) * 0.6, work);
	float hand = mix(-0.12, sin(beat - 0.9) * 0.55, work);
	vec3 v = VERTEX;
	float out_ = UV.x;
	if (out_ > 0.0) {
		float inner = min(out_, 0.4);
		float outer = max(out_ - 0.4, 0.0);
		float s = UV.y;
		v.x = s * (cos(arm) * inner + cos(arm + hand) * outer);
		v.y += sin(arm) * inner + sin(arm + hand) * outer;
		NORMAL = normalize(vec3(-s * sin(arm + hand * step(0.4, out_)), 1.0, 0.0));
	}
	v.y -= sin(arm) * 0.06 * work;
	// leaning into the circle
	float lean = -0.35 * side;
	v.xy = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * v.xy;
	NORMAL.xy = mat2(vec2(cos(lean), sin(lean)), vec2(-sin(lean), cos(lean))) * NORMAL.xy;
	vec3 fwd = vec3(-sin(a), 0.0, cos(a)) * side;
	vec3 right = vec3(-fwd.z, 0.0, fwd.x);
	VERTEX = vec3(cos(a) * r, INSTANCE_CUSTOM.w + sin(TIME * 0.4 + ph) * 2.0, sin(a) * r) + right * v.x + vec3(0.0, v.y, 0.0) - fwd * v.z;
	NORMAL = right * NORMAL.x + vec3(0.0, NORMAL.y, 0.0) - fwd * NORMAL.z;
}

void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(TO_LINEAR));
	ROUGHNESS = 0.9;
}
