// Mozgó figura (tyúk, vakondember) árnyéka a földön: egy megnyúlt, lágy folt a nappal ellentétes irányban.
// Az álló dolgok árnyéka a térképről jön (sunlight.gdshaderinc), ezekért nem kell azt minden képnél újrarajzolni.
shader_type spatial;
render_mode unshaded, blend_mul, shadows_disabled, depth_draw_never, cull_disabled;
#include "sunlight.gdshaderinc"

// A figura magassága és fél szélessége (méter).
uniform vec2 body = vec2(0.3, 0.12);

varying vec2 at;

void vertex() {
	at = VERTEX.xy;
	vec2 flat_way = -sun_way.xz;
	float slope = length(flat_way);
	vec2 along = slope > 0.01 ? flat_way / slope : vec2(0.0, -1.0);
	float reach = body.x * min(slope / max(sun_way.y, 0.05), 2.2);
	vec2 spot = along * (at.y * (reach * 0.5 + body.y) + reach * 0.5) + vec2(-along.y, along.x) * at.x * body.y;
	VERTEX = MODEL_MATRIX[3].xyz + vec3(spot.x, 0.012, spot.y);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(VERTEX, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float dark = (1.0 - smoothstep(0.55, 1.0, length(at))) * sun_way.w * (1.0 - mist_at(-VERTEX.z));
	ALBEDO = mix(vec3(1.0), shade_tone.rgb / max(shade_tone.rgb + sun_tone.rgb, vec3(0.01)), dark);
}
