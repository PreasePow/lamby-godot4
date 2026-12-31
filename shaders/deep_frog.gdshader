// A mélységi békák nyálkás bőre: a barlang fénye azon a helyen, ahol épp vannak, Lamby derengése, és nedves perem.
// COLOR.a: 1 = bőr, 0 = magától világít (a szemük és a fénypontjaik).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"

uniform vec3 light = vec3(0.3, 0.38, 0.5);
uniform vec3 lamp = vec3(0.4, 0.5, 0.52);
// Találat után felvillan; legyőzve elenyészik a sötétben.
uniform float flash = 0.0;
uniform float gone = 0.0;
global uniform vec4 figure_spot;

varying vec4 paint;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	paint = COLOR;
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 out_ = normalize(facing);
	if (!FRONT_FACING) {
		out_ = -out_;
	}
	vec3 color = paint.rgb;
	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 60.0) - spot;
	float far = length(to);
	float near = exp(-far * far / 76000.0) * (0.3 + 0.7 * max(dot(out_, to / max(far, 1.0)), 0.0));
	// Fölülről derengő fény, alulról hideg visszfény, a szélén nedves perem.
	float key = smoothstep(-0.25, 0.95, dot(out_, normalize(vec3(-0.3, 0.8, 0.52))));
	vec3 bounce = vec3(0.05, 0.1, 0.17) * (0.5 - 0.5 * out_.y);
	float rim = pow(1.0 - clamp(out_.z, 0.0, 1.0), 3.2) * smoothstep(-0.2, 0.7, out_.y);
	float wet = pow(max(dot(out_, normalize(vec3(-0.2, 0.62, 0.76))), 0.0), 40.0);
	vec3 skin = color * (light * (0.42 + 1.0 * key) + bounce + lamp * near) + (rim * 0.42 + wet * 0.2) * (light * 0.8 + near * 0.12);
	color = mix(color, skin, paint.a);
	color = mix(color, vec3(1.0, 0.93, 0.85), flash);
	color = mix(color, vec3(0.03, 0.045, 0.07), gone);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
