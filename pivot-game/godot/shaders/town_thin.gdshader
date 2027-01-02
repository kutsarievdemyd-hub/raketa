// As town.gdshader, for what's seen from both sides.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define THIN
#include "town.gdshaderinc"
#include "town_merged.gdshaderinc"
#include "town_body.gdshaderinc"
