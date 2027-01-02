// The town's merged meshes (city.gd, _fuse): each piece's look is in its vertices.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "town.gdshaderinc"
#include "town_merged.gdshaderinc"
#include "town_body.gdshaderinc"
