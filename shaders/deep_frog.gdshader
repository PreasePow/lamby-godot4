// A mélységi békák nyálkás bőre: a barlang fénye azon a helyen, ahol épp vannak, Lamby derengése, és nedves perem.
// COLOR.a: 1 = bőr, 0 = magától világít (a szemük és a fénypontjaik).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"

// A pikkelyek rajza: r = magasság, g = árnyalat.
uniform sampler2D scales : filter_linear_mipmap, repeat_enable;
uniform vec3 light = vec3(0.3, 0.38, 0.5);
uniform vec3 lamp = vec3(0.32, 0.41, 0.44);
// Találat után felvillan; legyőzve elenyészik a sötétben.
uniform float flash = 0.0;
uniform float gone = 0.0;
global uniform vec4 figure_spot;

varying vec4 paint;
// Hely a pikkelyek rajzán, a két vetület aránya, a borítás és a pikkelyek mérete.
varying vec3 seat;
varying vec3 plate;
varying vec3 spot;
varying vec3 facing;

void vertex() {
	paint = COLOR;
	seat = CUSTOM0.xyz / (26.0 * max(UV2.x, 0.3));
	plate = vec3(UV, 1.0);
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	facing = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 out_ = normalize(facing);
	if (!FRONT_FACING) {
		out_ = -out_;
	}
	vec3 color = paint.rgb;
	// Pikkelyek: a szélük sötét, a hátuk világosabb és fényesebb.
	float glint = 0.0;
	if (plate.y > 0.02) {
		vec2 mark = mix(texture(scales, seat.xz).rg, texture(scales, seat.xy).rg, smoothstep(0.3, 0.7, plate.x));
		float over = smoothstep(0.02, 0.45, plate.y);
		color *= mix(1.0, mix(0.34, 1.28, mark.r) * (0.84 + 0.32 * mark.g), over);
		glint = over * smoothstep(0.55, 0.95, mark.r);
	}
	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 60.0) - spot;
	float far = length(to);
	float near = exp(-far * far / 76000.0) * (0.3 + 0.7 * max(dot(out_, to / max(far, 1.0)), 0.0));
	// Fölülről derengő fény, alulról hideg visszfény, a szélén nedves perem.
	float key = smoothstep(-0.25, 0.95, dot(out_, normalize(vec3(-0.3, 0.8, 0.52))));
	vec3 bounce = vec3(0.05, 0.1, 0.17) * (0.5 - 0.5 * out_.y);
	float rim = pow(1.0 - clamp(out_.z, 0.0, 1.0), 3.2) * smoothstep(-0.2, 0.7, out_.y);
	float wet = pow(max(dot(out_, normalize(vec3(-0.2, 0.62, 0.76))), 0.0), 40.0);
	vec3 skin = color * (light * (0.42 + 1.0 * key) + bounce + lamp * near) + (rim * 0.42 + wet * (0.2 + 0.4 * glint) + glint * 0.07 * key) * (light * 0.8 + near * 0.12);
	color = mix(color, skin, paint.a);
	color = mix(color, vec3(1.0, 0.93, 0.85), flash);
	color = mix(color, vec3(0.03, 0.045, 0.07), gone);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
