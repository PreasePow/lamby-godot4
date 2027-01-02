// A páncélos rákszörny festett páncélja (tools/szornyek/rak.py): 4096-os szín- és felületkép.
// skin: rgb = szín, a = magától világít. relief: rg = a felszín dőlése, b = nedves fényesség.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
#include "land_mist.gdshaderinc"

uniform sampler2D skin : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 light = vec3(0.3, 0.38, 0.5);
uniform vec3 lamp = vec3(0.32, 0.41, 0.44);
// Találat után felvillan; alva nem ég a szeme.
uniform float flash = 0.0;
uniform float awake = 1.0;
// Az utolsó csíkban izzani kezd: a páncél rései átforrósodnak.
uniform float rage = 0.0;
global uniform vec4 figure_spot;

const vec3 KEY = vec3(-0.2995, 0.7988, 0.5192);
const vec3 GLEAM = vec3(-0.1999, 0.6198, 0.7597);

varying vec3 spot;
varying vec3 out_way;
varying vec3 along;
varying float side;

void vertex() {
	spot = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * 100.0;
	out_way = MODEL_NORMAL_MATRIX * NORMAL;
	along = mat3(MODEL_MATRIX) * TANGENT;
	side = dot(cross(NORMAL, TANGENT), BINORMAL) < 0.0 ? -1.0 : 1.0;
}

void fragment() {
	vec3 smooth_out = normalize(out_way);
	vec3 t = normalize(along - smooth_out * dot(along, smooth_out));
	vec3 b = cross(smooth_out, t) * side;
	vec4 paint = texture(skin, UV);
	vec3 bump = texture(relief, UV).rgb;
	vec2 lean = bump.rg * 2.0 - 1.0;
	vec3 out_ = normalize(t * lean.x + b * lean.y + smooth_out * sqrt(max(1.0 - dot(lean, lean), 0.02)));
	float wet = bump.b;

	vec3 to = figure_spot.xyz * vec3(100.0, 100.0, 0.0) + vec3(0.0, 20.0, 60.0) - spot;
	float far = length(to);
	to /= max(far, 1.0);
	float near = exp(-far * far / 110000.0);
	// Fölülről derengő fény, alulról hideg visszfény, oldalról Lamby derengése.
	float key = smoothstep(-0.25, 0.95, dot(out_, KEY));
	float lit = near * (0.3 + 0.7 * max(dot(out_, to), 0.0));
	vec3 bounce = vec3(0.05, 0.1, 0.17) * (0.5 - 0.5 * out_.y);
	float rim = pow(1.0 - clamp(mix(smooth_out.z, out_.z, 0.5), 0.0, 1.0), 3.4) * smoothstep(-0.25, 0.7, out_.y);
	// Nedves csillanás: ahol a felszín egy képponton belül fordul, ott tompább, hogy ne vibráljon.
	vec3 rough_x = dFdx(out_);
	vec3 rough_y = dFdy(out_);
	float blur = min(0.5 * (dot(rough_x, rough_x) + dot(rough_y, rough_y)), 0.2);
	float sharp = 1.0 / (mix(0.055, 0.008, wet) + blur);
	float glint = pow(max(dot(out_, GLEAM), 0.0), sharp) * (0.22 + 0.0062 * sharp) * wet;
	float sheen = pow(max(dot(mix(smooth_out, out_, 0.6), GLEAM), 0.0), 14.0) * (0.25 + 0.75 * wet);
	float spark = pow(max(dot(out_, normalize(to + vec3(0.0, 0.0, 1.0))), 0.0), sharp * 0.5) * near * wet;
	// A vékony kitin szélein átdereng a fény: a perem felé telítettebb és vörösebb.
	float thin = pow(1.0 - clamp(abs(out_.z), 0.0, 1.0), 2.0);
	vec3 color = paint.rgb * mix(vec3(1.0), vec3(1.22, 0.94, 0.86), thin * 0.6);
	vec3 shine = rim * 0.40 * (light * 0.8 + near * 0.12) + (sheen * 0.13 + glint * 0.95) * light / (light + 0.35) + spark * lamp * 0.9;
	vec3 body = color * (light * (0.40 + 1.22 * key) + bounce + lamp * lit) + shine;
	vec3 glow = paint.rgb * (1.0 + 0.9 * (hdr - 1.0)) * mix(0.10, 1.12, awake) + glint * 0.35;
	float seam = smoothstep(0.30, 0.02, max(paint.r, max(paint.g, paint.b)));
	body += vec3(1.0, 0.22, 0.04) * rage * (seam * 0.55 + thin * 0.35 + 0.05);
	color = mix(body, glow * (1.0 + 0.35 * rage), paint.a);
	color = mix(color, vec3(1.0, 0.93, 0.85), flash);
	ALBEDO = to_screen(color, OUTPUT_IS_SRGB);
}
