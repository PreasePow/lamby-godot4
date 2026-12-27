// A fülek a fejjel egy hálót alkotnak: a tövüknél nem, a hegyük felé egyre jobban hajlanak.
// xy = a fül szöge (emelkedés, hátrahajlás), zw = ennyit hajlik ezen felül a hegye.
uniform vec4 ear_left = vec4(0.0);
uniform vec4 ear_right = vec4(0.0);

void bend_ears(inout vec3 point, inout vec3 normal, float weight) {
	float side = point.x < 0.0 ? -1.0 : 1.0;
	vec4 ear = side < 0.0 ? ear_left : ear_right;
	float along = clamp((abs(point.x) - 13.0) / 10.0, 0.0, 1.0);
	vec2 angle = ear.xy * weight + ear.zw * along * along * weight;
	float cz = cos(angle.x);
	float sz = sin(angle.x);
	float cy = cos(angle.y);
	float sy = sin(angle.y);
	mat3 turn_z = mat3(vec3(cz, sz, 0.0), vec3(-sz, cz, 0.0), vec3(0.0, 0.0, 1.0));
	mat3 turn_y = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy));
	mat3 turn = turn_y * turn_z;
	vec3 root = vec3(9.5 * side, 1.5, -1.0);
	point = root + turn * (point - root);
	normal = turn * normal;
}
