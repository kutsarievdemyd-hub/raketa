// One surface of the town on its own (Art.surface): a wall of an open house, a floor, a deck.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#define MAY_RIDE
#include "town.gdshaderinc"
#include "town_single.gdshaderinc"
#include "town_body.gdshaderinc"
