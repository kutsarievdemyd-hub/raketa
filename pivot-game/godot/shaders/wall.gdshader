// A building wall: the same look as a world-triplanar StandardMaterial3D (plaster, brick,
// concrete, or a flat colour), but it can have holes knocked into it (holes.gdshaderinc).
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

#include "res://shaders/holes.gdshaderinc"

uniform bool textured = true;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform float tile = 2.0;
uniform float normal_scale = 0.8;
uniform float roughness = 0.7;
uniform float metallic = 0.0;
uniform float shine = 0.5;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;

varying vec3 w_pos;
varying vec3 tri_pos;
varying vec3 tri_w;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	tri_pos = w_pos / tile * vec3(1.0, -1.0, 1.0);
	vec3 wn = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
	tri_w = pow(wn, vec3(4.0));  // sharp: slanted faces don't smear two projections
	tri_w /= dot(tri_w, vec3(1.0));
	// the relief runs with the projection, whatever tangents the mesh has (gables have none)
	mat3 back = inverse(MODEL_NORMAL_MATRIX);
	TANGENT = back * normalize(vec3(wn.y + wn.z, 0.0, -wn.x));
	BINORMAL = back * normalize(vec3(0.0, wn.x + wn.z, -wn.y));
}

vec4 tri(sampler2D s) {
	return texture(s, tri_pos.xy) * tri_w.z + texture(s, tri_pos.xz) * tri_w.y + texture(s, tri_pos.zy * vec2(-1.0, 1.0)) * tri_w.x;
}

void fragment() {
	if (hole_count > 0 && in_hole(w_pos)) {
		discard;
	}
	if (textured) {
		ALBEDO = tint.rgb * tri(albedo_tex).rgb;
		NORMAL_MAP = tri(normal_tex).rgb;
		NORMAL_MAP_DEPTH = normal_scale;
		ROUGHNESS = tri(rough_tex).r;
		METALLIC = metallic;
	} else {
		ALBEDO = tint.rgb;
		ROUGHNESS = roughness;
		METALLIC = metallic;
	}
	SPECULAR = shine;
	EMISSION = emission.rgb * emission_energy;
}
