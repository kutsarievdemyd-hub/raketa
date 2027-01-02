// A man of cloth with a fan in his feet (races.gd). UV2.x: how far up he goes (m, along the tube); UV2.y: 0 his body, -1 / 1 an arm
// (UV2.x: how far out along it). VERTEX: where it is off the middle line of the tube, standing straight.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

uniform float age = 0.0;
uniform float air = 1.0;        // how full he is (0: flat on the floor)
uniform float tall = 5.2;
uniform float shoulder = 3.55;
uniform vec4 cloth : source_color = vec4(0.10, 0.46, 0.86, 1.0);

// his middle line, `h` up: he folds, sways and straightens up again
void spine(float h, out vec3 p, out vec3 up) {
	p = vec3(0.0);
	float d = h / 14.0;
	up = vec3(0.0, 1.0, 0.0);
	float gust = 0.5 + 0.5 * sin(age * 0.83) * sin(age * 0.37 + 1.0);
	for (int i = 0; i < 14; i++) {
		float y = (float(i) + 0.5) * d;
		float k = y / tall;
		float a = (0.10 + 0.75 * k) * (0.35 + 0.75 * gust) * sin(age * 3.1 - y * 1.25) + 0.45 * k * k * sin(age * 1.3);
		float b = (0.08 + 0.55 * k) * sin(age * 2.3 - y * 0.95 + 1.7);
		a += (1.0 - air) * (1.7 + 0.4 * sin(y * 3.0));
		up = normalize(vec3(sin(a), max(cos(a) * cos(b), 0.02), sin(b)));
		p += up * d;
	}
	p.y = max(p.y, 0.16);
}

void vertex() {
	vec3 p;
	vec3 up;
	bool arm = abs(UV2.y) > 0.5;
	spine(arm ? shoulder : UV2.x, p, up);
	vec3 side = normalize(vec3(up.y, -up.x, 0.0));
	vec3 out_ = normalize(cross(side, up));
	float full = mix(0.25, 1.0, air);
	if (arm) {
		vec3 q = p + side * UV2.y * 0.34 * full;
		float d = UV2.x / 8.0;
		vec3 dir = side * UV2.y;
		for (int i = 0; i < 8; i++) {
			float y = (float(i) + 0.5) * d;
			float a = 0.55 + 0.9 * sin(age * 4.3 - y * 1.9 + UV2.y * 0.9) - 0.5 * y * (1.0 - air);
			float c = 0.7 * sin(age * 3.7 - y * 1.4 + UV2.y * 2.0);
			dir = normalize(side * UV2.y * cos(a) + up * sin(a) + out_ * c * 0.6);
			q += dir * d;
		}
		vec3 x = normalize(cross(dir, out_));
		VERTEX = q + (x * VERTEX.x + cross(x, dir) * VERTEX.z) * full;
		VERTEX.y = max(VERTEX.y, 0.05);
		NORMAL = normalize(x * NORMAL.x + cross(x, dir) * NORMAL.z);
	} else {
		VERTEX = p + (side * VERTEX.x + out_ * VERTEX.z) * full;
		VERTEX.y = max(VERTEX.y, 0.03);
		NORMAL = normalize(side * NORMAL.x + out_ * NORMAL.z);
	}
}

void fragment() {
	float fold = 0.94 + 0.06 * sin(UV2.x * 23.0 + sin(UV.x * 12.0) * 2.0);
	ALBEDO = mix(cloth.rgb, COLOR.rgb, COLOR.a) * fold;
	ROUGHNESS = 0.8;
	EMISSION = ALBEDO * 0.10;       // (daylight comes through him)
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
		ALBEDO *= 0.6;
	}
}
