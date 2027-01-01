// Hajlékony végtag: egyetlen cső, ami a térdnél vagy könyöknél lágyan meghajlik.
// A háló egységkör: UV.x = hol tart a végtagon (0..1), UV.y = a lekerekített végek.
uniform vec3 limb_from = vec3(0.0);
uniform vec3 limb_joint = vec3(0.0, -8.0, 0.0);
uniform vec3 limb_to = vec3(0.0, -16.0, 0.0);
uniform vec2 limb_radius = vec2(4.0);
// Ennyivel karcsúbb a töve, hogy a ruha széle fölötte maradjon.
uniform float limb_tuck = 0.0;

void bend_limb(inout vec3 point, inout vec3 normal, vec2 uv) {
	const float SOFT = 0.2;
	float t = uv.x;
	vec3 middle;
	vec3 along;
	if (t < 0.5 - SOFT) {
		middle = mix(limb_from, limb_joint, t * 2.0);
		along = limb_joint - limb_from;
	} else if (t > 0.5 + SOFT) {
		middle = mix(limb_joint, limb_to, t * 2.0 - 1.0);
		along = limb_to - limb_joint;
	} else {
		vec3 a = mix(limb_from, limb_joint, 1.0 - 2.0 * SOFT);
		vec3 c = mix(limb_joint, limb_to, 2.0 * SOFT);
		float u = (t - 0.5 + SOFT) / (2.0 * SOFT);
		middle = mix(mix(a, limb_joint, u), mix(limb_joint, c, u), u);
		along = mix(limb_joint - a, c - limb_joint, u);
	}
	vec3 up = -normalize(along);
	vec3 across = normalize(vec3(1.0, 0.0, 0.0) - up * up.x);
	vec3 front = cross(across, up);
	float radius = mix(limb_radius.x, limb_radius.y, t) * (1.0 - limb_tuck * (1.0 - smoothstep(0.0, 0.3, t)));
	normal = normalize(across * point.x + front * point.z - up * uv.y);
	point = middle + (across * point.x + front * point.z - up * uv.y) * radius;
}

// Mennyire feszíti le a lábfejét (radián). Csak a pata fordul el, a passzé a lábszár folytatása marad, ezért nem törik meg a bokája.
uniform float foot_point = 0.0;

void point_foot(inout vec3 point, inout vec3 normal) {
	float turn = foot_point * (1.0 - smoothstep(-2.3, -0.2, point.y));
	float c = cos(turn);
	float s = sin(turn);
	vec2 arm = point.yz - vec2(-0.5, 0.0);
	point.yz = vec2(-0.5, 0.0) + vec2(arm.x * c - arm.y * s, arm.x * s + arm.y * c);
	normal.yz = vec2(normal.y * c - normal.z * s, normal.y * s + normal.z * c);
}
