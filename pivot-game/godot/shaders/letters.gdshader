// The town's lettering (scripts/letters.gd): the signs of a whole block in one mesh, off one sheet of
// letters. The sheet says how far each spot is from a letter's edge, so they stay crisp however close
// you walk up. UV: where on the sheet (its pixels); UV2.x: how far the outline swells.
shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

uniform sampler2D sheet : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float spread = 32.0;      // pixels of the sheet from right outside to right inside

varying flat vec4 paint;
varying flat float swell;

void vertex() {
	paint = vec4(mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThan(COLOR.rgb, vec3(0.04045))), COLOR.a);
	swell = UV2.x;
}

void fragment() {
	vec2 size = vec2(textureSize(sheet, 0));
	vec3 t = texture(sheet, UV / size).rgb;
	float d = max(min(t.r, t.g), min(max(t.r, t.g), t.b)) - 0.5;
	float dots = max(0.5 * dot(vec2(spread), 1.0 / fwidth(UV)), 1.0);
	ALBEDO = paint.rgb;
	ALPHA = paint.a * clamp(swell > 0.0 ? (d + swell) * dots : d * dots + 0.5, 0.0, 1.0);
}
