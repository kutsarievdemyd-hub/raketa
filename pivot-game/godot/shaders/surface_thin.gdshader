// As surface.gdshader, for what's seen from both sides.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#define MAY_RIDE
#define THIN
#include "town.gdshaderinc"
#include "town_single.gdshaderinc"
#include "town_body.gdshaderinc"
