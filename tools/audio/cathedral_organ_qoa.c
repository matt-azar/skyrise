/* Packs 16-bit samples in the QOA format (qoaformat.org), which Godot plays from an AudioStreamWAV.
 * Written for cathedral_organ.py from the format's one-page description. One channel only.
 * pack() returns the number of bytes. unpack() reads them back, to measure what was lost.
 */
#include <string.h>
#include <limits.h>
typedef unsigned long long u64;
enum { SLICE = 20, SLICES = 256 };
static const int SCALE[16] = {1, 7, 21, 45, 84, 138, 211, 304, 421, 562, 731, 928, 1157, 1419, 1715, 2048};
static const double STEP[8] = {0.75, -0.75, 2.5, -2.5, 4.5, -4.5, 7, -7};
static int table[16][8], ready;
typedef struct { int history[4], weights[4]; } Lms;

static void start(void) {
	if (ready) return;
	for (int s = 0; s < 16; s++) for (int q = 0; q < 8; q++) {
		double v = SCALE[s] * STEP[q];
		table[s][q] = v < 0 ? -(int)(-v + 0.5) : (int)(v + 0.5);
	}
	ready = 1;
}
static int clamp16(int v) { return v < -32768 ? -32768 : v > 32767 ? 32767 : v; }
static int guess(const Lms *l) { int p = 0; for (int i = 0; i < 4; i++) p += l->weights[i] * l->history[i]; return p >> 13; }
static void learn(Lms *l, int sample, int residual) {
	int d = residual >> 4;
	for (int i = 0; i < 4; i++) l->weights[i] += l->history[i] < 0 ? -d : d;
	for (int i = 0; i < 3; i++) l->history[i] = l->history[i + 1];
	l->history[3] = sample;
}
static unsigned char *put(unsigned char *p, u64 v) { for (int i = 7; i >= 0; i--) *p++ = v >> (8 * i); return p; }
static u64 get(const unsigned char **p) { u64 v = 0; for (int i = 0; i < 8; i++) v = v << 8 | *(*p)++; return v; }
static unsigned char *put_state(unsigned char *p, const int *v) {
	u64 packed = 0;
	for (int i = 0; i < 4; i++) packed = packed << 16 | (v[i] & 0xffff);
	return put(p, packed);
}

/* Tries every scale for a slice from several earlier choices at once and keeps the best few whole
 * histories. Taking only the best slice each time lets the predictor go wild on pure high tones. */
enum { WAYS = 32, MOST = SLICES };
typedef struct { Lms lms; double cost; u64 slices[MOST]; } Way;

long pack(const short *in, unsigned count, unsigned rate, unsigned char *out) {
	start();
	static Way ways[WAYS], next[WAYS];
	unsigned char *p = out;
	Lms first = {{0, 0, 0, 0}, {0, 0, -(1 << 13), 1 << 14}};
	p = put(p, (u64)0x716f6166 << 32 | count);
	for (unsigned at = 0; at < count; at += SLICE * SLICES) {
		unsigned here = count - at < SLICE * SLICES ? count - at : SLICE * SLICES;
		unsigned slices = (here + SLICE - 1) / SLICE;
		p = put(p, (u64)1 << 56 | (u64)rate << 32 | here << 16 | (24 + 8 * slices));
		p = put_state(p, first.history);
		p = put_state(p, first.weights);
		int alive = 1;
		ways[0].lms = first;
		ways[0].cost = 0;
		for (unsigned s = 0; s < slices; s++) {
			unsigned from = at + s * SLICE, n = here - s * SLICE < SLICE ? here - s * SLICE : SLICE;
			struct { double cost; Lms lms; u64 bits; int way; } kept[WAYS];
			int count_kept = 0;
			for (int w = 0; w < alive; w++) for (int f = 0; f < 16; f++) {
				Lms l = ways[w].lms;
				double cost = ways[w].cost;
				u64 bits = f;
				unsigned i = 0;
				for (; i < n; i++) {
					int want = in[from + i], p0 = guess(&l), pick = 0;
					int nearest = INT_MAX;
					for (int q = 0; q < 8; q++) {
						int e = p0 + table[f][q] - want; /* Not clamped, so that a guess far too high is pulled back. */
						if (e < 0) e = -e;
						if (e < nearest) nearest = e, pick = q;
					}
					int got = clamp16(p0 + table[f][pick]);
					double miss = got - want;
					cost += miss * miss;
					if (count_kept == WAYS && cost >= kept[WAYS - 1].cost) break;
					learn(&l, got, table[f][pick]);
					bits = bits << 3 | pick;
				}
				if (i < n) continue;
				int wild = 0;
				for (int k = 0; k < 4; k++) wild |= l.weights[k] > 32767 || l.weights[k] < -32768;
				if (wild && count_kept) continue;
				int same = 0; /* The same state twice is no second way. */
				for (int k = 0; k < count_kept; k++) same |= !memcmp(&kept[k].lms, &l, sizeof l);
				if (same) continue;
				int k = count_kept < WAYS ? count_kept++ : WAYS - 1;
				for (; k > 0 && kept[k - 1].cost > cost; k--) kept[k] = kept[k - 1];
				kept[k].cost = cost, kept[k].lms = l, kept[k].bits = bits << (3 * (SLICE - n)), kept[k].way = w;
			}
			for (int k = 0; k < count_kept; k++) {
				memcpy(next[k].slices, ways[kept[k].way].slices, s * sizeof(u64));
				next[k].slices[s] = kept[k].bits, next[k].lms = kept[k].lms, next[k].cost = kept[k].cost;
			}
			alive = count_kept;
			for (int k = 0; k < alive; k++) memcpy(ways[k].slices, next[k].slices, (s + 1) * sizeof(u64)), ways[k].lms = next[k].lms, ways[k].cost = next[k].cost;
		}
		first = ways[0].lms;
		for (unsigned s = 0; s < slices; s++) p = put(p, ways[0].slices[s]);
	}
	return p - out;
}

void unpack(const unsigned char *in, short *out) {
	start();
	unsigned count = (unsigned)get(&in), at = 0;
	while (at < count) {
		unsigned here = get(&in) >> 16 & 0xffff;
		Lms l;
		u64 h = get(&in), w = get(&in);
		for (int i = 0; i < 4; i++) l.history[i] = (short)(h >> (48 - 16 * i)), l.weights[i] = (short)(w >> (48 - 16 * i));
		for (unsigned done = 0; done < here;) {
			u64 bits = get(&in);
			int f = bits >> 60;
			for (int i = 0; i < SLICE && done < here; i++, done++, bits <<= 3) {
				int r = table[f][bits >> 57 & 7], v = clamp16(guess(&l) + r);
				learn(&l, v, r);
				out[at++] = v;
			}
		}
	}
}
