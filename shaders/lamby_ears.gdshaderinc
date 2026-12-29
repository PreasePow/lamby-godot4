// A fülek a fejjel egy hálót alkotnak: a tövüknél nem, a hegyük felé egyre jobban hajlanak.
// xy = a fül szöge (emelkedés, hátrahajlás), zw = ennyit hajlik ezen felül a hegye.
uniform vec4 ear_left = vec4(0.0);
uniform vec4 ear_right = vec4(0.0);

void bend_ears(inout vec3 point, inout vec3 normal, float weight) {
	// Nem lehet "side" a neve: a lamby.gdshader-ben van ilyen nevű uniform, és Vulkanon azt olvasná.
	float which = point.x < 0.0 ? -1.0 : 1.0;
	vec4 ear = which < 0.0 ? ear_left : ear_right;
	float along = clamp((abs(point.x) - 11.6) / 8.8, 0.0, 1.0);
	vec2 angle = ear.xy * weight + ear.zw * along * along * weight;
	float cz = cos(angle.x);
	float sz = sin(angle.x);
	float cy = cos(angle.y);
	float sy = sin(angle.y);
	mat3 turn_z = mat3(vec3(cz, sz, 0.0), vec3(-sz, cz, 0.0), vec3(0.0, 0.0, 1.0));
	mat3 turn_y = mat3(vec3(cy, 0.0, -sy), vec3(0.0, 1.0, 0.0), vec3(sy, 0.0, cy));
	mat3 turn = turn_y * turn_z;
	vec3 root = vec3(8.3 * which, 1.5, -3.2);
	point = root + turn * (point - root);
	normal = turn * normal;
}
