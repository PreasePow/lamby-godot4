// Ugyanott látszik a képen, de ennyi képponttal közelebb van a nézőhöz: így kerülhet valami Lamby elé vagy mögé.
vec4 nearer(vec3 world, float px, mat4 view, mat4 projection, vec3 eye) {
	vec4 seen = projection * (view * vec4(world, 1.0));
	vec3 close = mix(world, eye, px * 0.01 / max(eye.z - world.z, 0.1));
	vec4 other = projection * (view * vec4(close, 1.0));
	seen.z = other.z / other.w * seen.w;
	return seen;
}
