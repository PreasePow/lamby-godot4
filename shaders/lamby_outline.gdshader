shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Rajzfilmes körvonal. Kicsit hátrébb tolva rajzolódik, így csak a valódi
// széleken látszik, a lágy mélyedésekben nem lesznek belőle foltok.
#include "lamby_ears.gdshaderinc"
#include "lamby_limb.gdshaderinc"
#include "lamby_cloth.gdshaderinc"
#include "lamby_space.gdshaderinc"
#include "lamby_wet.gdshaderinc"
#include "lamby_mask.gdshaderinc"

uniform vec3 line_color : source_color = vec3(0.11, 0.055, 0.065);
uniform float width = 0.9;
uniform float push = 2.0;
// Mekkora egy képpont abban a térben, ahol áll (lásd lamby.gdshader).
uniform float unit = 1.0;
uniform bool limb = false;
uniform bool head = false;

void vertex() {
	vec3 point = VERTEX;
	vec3 normal = NORMAL;
	bend_ears(point, normal, COLOR.g);
	if (head) {
		flatten_wool(point, normal, VERTEX, COLOR.r, hair_weight(VERTEX, COLOR.r));
	}
	if (limb) {
		bend_limb(point, normal, UV);
	} else if (foot_point != 0.0) {
		point_foot(point, normal);
	}
	if (cloth_strip) {
		bend_cloth(point, normal, UV, UV2);
	} else if (cloth_wrap) {
		loosen_wrap(point, UV2);
	} else if (mask_shell) {
		open_gills(point, COLOR.r);
	}
	vec4 view = MODELVIEW_MATRIX * vec4(point, 1.0);
	view.xyz += normalize(MODELVIEW_NORMAL_MATRIX * normal) * width * unit;
	view.xyz = fit_space(view.xyz / unit, head ? hair_weight(VERTEX, COLOR.r) : 0.0, 0.3) * unit;
	view.z -= push * unit;
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	ALBEDO = line_color;
}
