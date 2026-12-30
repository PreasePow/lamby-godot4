// Ugyanaz, de áttűnhet: a boltíves fal, amikor Lamby mögötte van.
shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, depth_draw_never;
#define SEE_THROUGH
#include "room.gdshaderinc"
