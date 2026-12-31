/* Térfogatos gomolyfelhők egy vízszintesen végtelenített lapra.
 * Fordítás:  gcc -O3 -march=native -ffast-math -fopenmp felho.c -o felho -lm
 * Futtatás:  ./felho KIMENET.raw   (2048 x 640 képpont, RGBA, 8 bit; a png.py csinál belőle képet)
 * R = mennyi napfény éri, G = mennyi szórt fény, B = az esős ég felhőzete, A = mennyire takar. */
#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#define W 2048
#define H 640
static float out[H][W][4];
static float clampf(float v, float a, float b) { return v < a ? a : v > b ? b : v; }
static float smooth(float a, float b, float v) { v = clampf((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v); }
static float mixf(float a, float b, float t) { return a + (b - a) * t; }
static unsigned hash3(int x, int y, int z, unsigned s) {
	unsigned h = (unsigned)x * 73856093u ^ (unsigned)y * 19349663u ^ (unsigned)z * 83492791u ^ s * 2654435761u;
	h ^= h >> 15; h *= 2246822519u; h ^= h >> 13; h *= 3266489917u; return h ^ (h >> 16);
}
static float unit(unsigned h) { return (h & 0xffffff) / 16777216.0f; }
/* Sejtes zaj: a legközelebbi pont távolságából gömbölyded dudorok (1 = a közepük). */
static float billow(float x, float y, float z, unsigned s) {
	int X = floorf(x), Y = floorf(y), Z = floorf(z); float best = 9;
	for (int k = -1; k < 2; k++) for (int j = -1; j < 2; j++) for (int i = -1; i < 2; i++) {
		unsigned h = hash3(X + i, Y + j, Z + k, s);
		float dx = X + i + unit(h) - x, dy = Y + j + unit(h * 31 + 7) - y, dz = Z + k + unit(h * 57 + 13) - z, d = dx * dx + dy * dy + dz * dz;
		if (d < best) best = d;
	}
	return 1 - clampf(sqrtf(best), 0, 1);
}
static float value(float x, float y, float z, unsigned s) {
	int X = floorf(x), Y = floorf(y), Z = floorf(z); float u = x - X, v = y - Y, w = z - Z, r[2];
	u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v); w = w * w * (3 - 2 * w);
	for (int k = 0; k < 2; k++) r[k] = mixf(mixf(unit(hash3(X, Y, Z + k, s)), unit(hash3(X + 1, Y, Z + k, s)), u), mixf(unit(hash3(X, Y + 1, Z + k, s)), unit(hash3(X + 1, Y + 1, Z + k, s)), u), v);
	return mixf(r[0], r[1], w);
}
static float rnd(unsigned *s) { *s = *s * 1664525u + 1013904223u; return ((*s >> 8) & 0xffff) / 65536.0f; }

typedef struct { float x, y, z, r; } Ball;
/* Egy felhő: a talpa a lapon (cx, base) képpontban van, wide a szélessége, tall a magassága. */
static void cloud(float cx, float base, float wide, float tall, unsigned seed) {
	int nx = (int)(wide * 1.5f), ny = (int)(tall * 1.35f), nz = (int)(wide * 0.75f); float inv = 1.0f / tall;
	Ball ball[90]; int balls = 0; unsigned s = seed * 7919u + 17;
	/* Tornyok: mindegyik lefelé szélesedő, egymásra ülő gombócokból. */
	int towers = 3 + (int)(wide / tall * 2.0f);
	for (int t = 0; t < towers && balls < 78; t++) {
		float p = (t + 0.5f + 0.5f * (rnd(&s) - 0.5f)) / towers * 2 - 1, high = (1 - 0.72f * p * p) * (0.5f + 0.5f * rnd(&s)); if (t == (int)(towers * (0.3f + 0.4f * unit(seed * 77773u)))) high = 1;
		float tx = p * wide * 0.4f, tz = (rnd(&s) - 0.5f) * wide * 0.22f, r = tall * (0.25f + 0.11f * rnd(&s)) * (0.62f + 0.38f * high);
		for (float y = r * 0.35f; y < tall * high - r * 0.8f && balls < 78; y += r * 0.6f) {
			for (int k = 0; k < 2 && balls < 78; k++) ball[balls++] = (Ball){tx + (rnd(&s) - 0.5f) * r * 1.5f, y, tz + (rnd(&s) - 0.5f) * r * 1.5f, r * (0.8f + 0.35f * rnd(&s))};
			r *= 0.955f;
		}
	}
	size_t n = (size_t)nx * ny * nz; float *den = calloc(n, 4), *sun = malloc(n * 4), *sky = malloc(n * 4);
#define AT(a, i, j, k) a[((size_t)(j) * nz + (k)) * nx + (i)]
	#pragma omp parallel for schedule(dynamic, 4)
	for (int j = 0; j < ny; j++) for (int k = 0; k < nz; k++) for (int i = 0; i < nx; i++) {
		float x = i - nx * 0.5f, y = j - tall * 0.1f, z = k - nz * 0.5f, body = -9, q = 0;
		for (int b = 0; b < balls; b++) {
			float dx = x - ball[b].x, dy = y - ball[b].y, dz = z - ball[b].z, d = 1 - (dx * dx + dy * dy + dz * dz) / (ball[b].r * ball[b].r);
			if (d > body) body = d;
			if (d > -0.6f) q += (d + 0.6f) * 0.12f;
		}
		body += clampf(q, 0, 0.5f);
		if (body < -0.75f) continue;
		float a = x * inv, c = y * inv, e = z * inv;
		float w1 = value(a * 3 + 9, c * 3, e * 3, seed) - 0.5f, w2 = value(a * 3, c * 3 + 7, e * 3, seed + 5) - 0.5f; a += w1 * 0.16f; c += w2 * 0.16f;
		float puff = billow(a * 5, c * 5, e * 5, seed) * 0.5f + billow(a * 11, c * 11, e * 11, seed + 1) * 0.27f + billow(a * 23, c * 23, e * 23, seed + 2) * 0.15f + billow(a * 47, c * 47, e * 47, seed + 3) * 0.08f;
		float d = body * 0.85f + (puff - 0.52f) * 1.9f;
		/* A széle foszlányos: ott a finom pára is számít, nem csak a gombócok. */
		float mist = value(a * 13 + c * 5, c * 11, e * 13, seed + 21) * 0.6f + value(a * 29 + 3, c * 25, e * 29, seed + 22) * 0.4f;
		d += (mist - 0.5f) * 0.55f;
		/* Lapos, kicsit foszlós talp. */
		float foot = y / tall + (value(a * 7, 0, e * 7, seed + 8) - 0.5f) * 0.05f + (value(a * 21, c * 9, e * 21, seed + 9) - 0.5f) * 0.03f;
		d *= smooth(-0.03f, 0.10f, foot); d -= 0.25f * (1 - smooth(-0.02f, 0.08f, foot));
		float thick = smooth(-0.05f, 0.75f, d);
		AT(den, i, j, k) = thick * (0.25f + 0.75f * thick);
	}
	/* A nap balról, fölülről, kicsit a néző felől süt: rétegenként lefelé haladva fogy a fény. */
	float dxl = -0.75f, dzl = -0.62f, step = 26.0f / tall * 1.0f, len = sqrtf(1 + dxl * dxl + dzl * dzl);
	for (int j = ny - 1; j >= 0; j--) {
		#pragma omp parallel for
		for (int k = 0; k < nz; k++) for (int i = 0; i < nx; i++) {
			float t = 0, u = 0;
			if (j < ny - 1) {
				float fx = i + dxl, fz = k + dzl; int X = floorf(fx), Z = floorf(fz); float a = fx - X, b = fz - Z;
				if (X >= 0 && X < nx - 1 && Z >= 0 && Z < nz - 1) {
					#define T(I, K) (AT(sun, I, j + 1, K) + AT(den, I, j + 1, K) * step * len)
					t = mixf(mixf(T(X, Z), T(X + 1, Z), a), mixf(T(X, Z + 1), T(X + 1, Z + 1), a), b);
				}
				int l = i > 0 ? i - 1 : i, r = i < nx - 1 ? i + 1 : i, f = k > 0 ? k - 1 : k, g = k < nz - 1 ? k + 1 : k;
				u = 0.2f * (AT(sky, i, j + 1, k) + AT(sky, l, j + 1, k) + AT(sky, r, j + 1, k) + AT(sky, i, j + 1, f) + AT(sky, i, j + 1, g)) + AT(den, i, j + 1, k) * step;
			}
			AT(sun, i, j, k) = t; AT(sky, i, j, k) = u;
		}
	}
	#pragma omp parallel for schedule(dynamic, 8)
	for (int j = 0; j < ny; j++) for (int i = 0; i < nx; i++) {
		float through = 1, lit = 0, soft = 0;
		for (int k = 0; k < nz && through > 0.004f; k++) {
			float d = AT(den, i, j, k); if (d <= 0.002f) continue;
			float t = AT(sun, i, j, k), part = 1 - expf(-d * step * 2.2f);
			float beam = 0.62f * expf(-t * 1.0f) + 0.26f * expf(-t * 0.33f) + 0.12f * expf(-t * 0.1f);
			float up = expf(-AT(sky, i, j, k) * 0.16f), h = clampf((j / tall - 0.1f), 0, 1);
			lit += through * part * beam; soft += through * part * (0.42f + 0.34f * up + 0.24f * h); through *= 1 - part;
		}
		float a = 1 - through; if (a < 0.003f) continue;
		int px = ((int)(cx + i - nx * 0.5f) % W + W) % W, py = H - 1 - (int)(base + j - tall * 0.1f); if (py < 0 || py >= H) continue;
		float *o = out[py][px], A = a + o[3] * (1 - a);
		o[0] = (lit + o[0] * o[3] * (1 - a)) / A; o[1] = (soft + o[1] * o[3] * (1 - a)) / A; o[3] = A;
	}
	free(den); free(sun); free(sky); fprintf(stderr, "felhő %u: %d x %d x %d, %d gombóc\n", seed, nx, ny, nz, balls);
}
/* Vízszintesen ismétlődő foltzaj az esős éghez. */
static float loop2(float x, float y, int period, unsigned s) {
	int X = floorf(x), Y = floorf(y); float u = x - X, v = y - Y; u = u * u * (3 - 2 * u); v = v * v * (3 - 2 * v);
	#define P(i) (((i) % period + period) % period)
	return mixf(mixf(unit(hash3(P(X), Y, 0, s)), unit(hash3(P(X + 1), Y, 0, s)), u), mixf(unit(hash3(P(X), Y + 1, 0, s)), unit(hash3(P(X + 1), Y + 1, 0, s)), u), v);
}
static float gray(float x, float y) {
	/* A szemhatár felé egyre laposabbak a sávok. */
	float v = 5.2f / (0.32f + y), sum = 0, amp = 0.5f; int f = 5;
	float wx = loop2(x * 8, v * 1.1f, 8, 71) - 0.5f, wy = loop2(x * 8, v * 1.1f + 5, 8, 72) - 0.5f;
	for (int o = 0; o < 6; o++) { sum += amp * loop2(x * f + wx * f * 0.09f, v * f * 0.16f + wy * f * 0.09f, f, 80 + o); f *= 2; amp *= 0.52f; }
	return sum;
}
int main(int argc, char **argv) {
	/* Hátulról előre: messze kicsik és alacsonyan, közel nagyok és magasabban. */
	static const float list[][4] = {
		{120, 26, 150, 46}, {330, 34, 230, 64}, {560, 24, 130, 40}, {760, 30, 200, 60}, {980, 36, 170, 52}, {1190, 26, 240, 58}, {1430, 34, 160, 48}, {1640, 28, 220, 66}, {1880, 32, 180, 50},
		{230, 92, 330, 112}, {880, 84, 380, 128}, {1330, 100, 300, 96}, {1780, 88, 360, 124},
		{560, 196, 560, 214}, {1560, 214, 620, 236}, {1080, 330, 330, 104}, {60, 372, 300, 92},
	};
	for (unsigned i = 0; i < sizeof list / sizeof *list; i++) cloud(list[i][0], list[i][1], list[i][2], list[i][3], i + 3);
	#pragma omp parallel for
	for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
		float u = (float)x / W, e = 1 - (float)y / H, g = gray(u, e), side = gray(u - 0.004f, e + 0.012f);
		out[y][x][2] = clampf(0.5f + (g - 0.49f) * 1.15f + (g - side) * 1.7f, 0, 1);
	}
	unsigned char *raw = malloc(W * H * 4);
	for (int i = 0; i < W * H * 4; i++) raw[i] = clampf(((float *)out)[i], 0, 1) * 255 + 0.5f;
	FILE *f = fopen(argv[1], "wb"); fwrite(raw, 1, W * H * 4, f); fclose(f); return 0;
}
