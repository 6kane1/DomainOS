// The picture of Domain OS Setup (owner's mockup, 21.12.2026): every change of the plan is one particle. The mark of
// Domain OS has 273 cells: three outlines of 10 x 10 cells, two thick (64 each), and one full square of 9 x 9. The
// particles gather into a dim mark (PC check), stand as a strip (options), and take their places one by one as the
// installer applies the changes. Included by setup.cpp inside its namespace, after the drawing helpers.
#pragma once

struct Change {
	char kind = 'r';       // r registry, s service, t task, a app, p script
	int opt = -1;          // index in g_opts, -1 = always applied
	int act = 0;           // index in the plan's actions
	bool off = false;      // applied when the option is NOT chosen ("!name")
	std::string name, value;
};
std::vector<Change> g_ch;

namespace field {

constexpr int kCells = 273;
enum class Mode { Gather, Strip, Mark };
/// What a particle does in Mark: waits on the ring, stands in its cell, stands dim, or stands red (a mismatch).
enum : unsigned char { Wait, Set, Dim, Bad };

struct Cell { float x, y, s; };
struct Dot { float x = 0, y = 0, w = 4, h = 4, r = 0, l = 0, vx = 0, vy = 0; };

Mode mode = Mode::Gather;
float gathered = 0;                    // Gather: the share of particles in the mark
std::vector<unsigned char> state;      // Mark: per particle
std::vector<int> cell;                 // Mark: the cell of a particle (its place in the order of the install)
std::vector<char> on;                  // Strip: applied with the chosen options
std::vector<char> hot;                 // Strip: belongs to the card or the option on screen
int hover = -1;                        // Strip: under the mouse
float stripX = 24, stripY = 108, stripW = 1232, stripH = 104;   // DIP
float cx = 905, cy = 372, scale = 1;                           // DIP, the middle of the mark
double glint = 0;                      // seconds: when the light runs over the finished mark (0 = never)
float veil = 1, veilNow = 1;           // 0: a widget covers the place, the mark fades out
bool moving = true;                    // the picture is not at rest: the window draws on

std::vector<Dot> dots;
std::vector<Cell> cells;
double last = 0;

inline float Rnd(int i) { float v = std::sin(i * 127.1f + 11.7f) * 43758.5453f; return v - std::floor(v); }
inline float KindH(char k) { return k == 'r' ? 0.38f : k == 't' ? 0.5f : k == 's' ? 0.62f : k == 'a' ? 0.78f : 1.0f; }
inline double Now()
{
	static LARGE_INTEGER f{}, z{};
	LARGE_INTEGER n;
	if (!f.QuadPart) { QueryPerformanceFrequency(&f); QueryPerformanceCounter(&z); }
	QueryPerformanceCounter(&n);
	return (double)(n.QuadPart - z.QuadPart) / f.QuadPart;
}
/// "Animation effects" of Windows switched off: everything stands where it belongs at once.
inline bool Calm()
{
	static double at = -10;
	static BOOL on = TRUE;
	if (Now() - at > 2) { at = Now(); SystemParametersInfoW(SPI_GETCLIENTAREAANIMATION, 0, &on, 0); }
	return !on;
}
inline void BuildCells()
{
	cells.clear();
	const int sq[3][2] = {{0, 0}, {0, 1}, {1, 1}};
	for (auto& q : sq)
		for (int y = 0; y < 10; y++)
			for (int x = 0; x < 10; x++)
				if (x < 2 || x > 7 || y < 2 || y > 7) cells.push_back({q[0] * 14 + x + 0.5f - 12, q[1] * 14 + y + 0.5f - 12, 1});
	for (int y = 0; y < 9; y++)
		for (int x = 0; x < 9; x++) cells.push_back({14 + (x + 0.5f) * 10 / 9 - 12, (y + 0.5f) * 10 / 9 - 12, 10 / 9.0f});
	// from the bottom of the turned mark up
	std::stable_sort(cells.begin(), cells.end(), [](const Cell& a, const Cell& b) { float d = (b.x + b.y) - (a.x + a.y); return std::abs(d) > 1e-3f ? d < 0 : a.x < b.x; });
}
inline int Count() { return std::max((int)g_ch.size(), kCells); }
/// One particle per change; more particles than changes stay dim until the mark is whole.
inline void Reset()
{
	if (cells.empty()) BuildCells();
	int n = Count();
	if ((int)dots.size() != n)
	{
		dots.assign(n, {});
		for (int i = 0; i < n; i++) dots[i].x = 1280 * Rnd(i), dots[i].y = 800 * Rnd(i + 500);
	}
	state.assign(n, Wait);
	on.assign(n, 0);
	hot.assign(n, 0);
	cell.resize(n);
	for (int i = 0; i < n; i++) cell[i] = i % kCells;
}
/// The strip is in two parts: the changes that are always made, a gap, the changes of the options.
inline float StripStep() { return g_ch.empty() ? 1 : (stripW - 8) / g_ch.size(); }
inline float StripAt(int i) { return stripX + (g_ch[i].opt >= 0 ? 8 : 0) + StripStep() * (i + 0.5f); }

struct Goal { float x, y, w, h, r, l; };
inline Goal Orbit(int i, double t, float a, float b, float l)
{
	float an = i * 2.39996f + (float)std::fmod(t * (0.05 + 0.05 * Rnd(i)), 6.2831853), R = (a + b * Rnd(i + 90)) * scale, z = (3 + 3 * Rnd(i + 7)) * scale;
	return {cx + std::cos(an) * R, cy + std::sin(an) * R * 0.92f, z, z, an, l};
}
inline Goal Aim(int i, double t)
{
	const int n = (int)g_ch.size();
	if (mode == Mode::Strip)
	{
		if (i >= n) return {stripX + stripW * Rnd(i), stripY + stripH, 1, 1, 0, 0};
		float h = stripH * KindH(g_ch[i].kind) * (on[i] ? 1 : 0.42f);
		if (i == hover) h = stripH;
		return {StripAt(i), stripY + stripH - h / 2, std::max(1.6f, StripStep() * 0.58f), h, 0, i == hover ? 1 : hot[i] ? (on[i] ? 1 : 0.42f) : on[i] ? 0.5f : 0.17f};
	}
	const float u = 12.6f * scale, q = 0.70710678f, pi4 = 0.78539816f;
	const Cell& c = cells[mode == Mode::Gather ? i % kCells : cell[i]];
	const float x = cx + (c.x - c.y) * u * q, y = cy + (c.x + c.y) * u * q, s = c.s * u;
	if (mode == Mode::Gather)
	{
		if ((float)i / Count() < gathered) return {x, y, s * 0.36f, s * 0.36f, pi4, 0.42f};
		return Orbit(i, t, 60, 250, 0.2f + 0.2f * Rnd(i + 3));
	}
	switch (state[i])
	{
	case Set: return {x, y, s * 0.86f, s * 0.86f, pi4, 1};
	case Bad: return {x, y, s * 0.86f, s * 0.86f, pi4, 1};
	case Dim: return {x, y, s * 0.24f, s * 0.24f, pi4, 0.2f};
	default: return Orbit(i, t, 262, 60, 0.42f);
	}
}
/// Moves and draws the particles. Every particle is a spring; a fast one is drawn as a streak along its way.
inline void Draw(ImDrawList* dl)
{
	const double t = Now();
	float dt = (float)std::clamp(t - last, 0.0, 0.034);
	last = t;
	const bool calm = Calm();
	const float want = mode == Mode::Strip ? 1 : veil;
	veilNow = calm ? want : veilNow + (want - veilNow) * (1 - std::exp(-dt * 14));
	if (std::abs(veilNow - want) < 0.004f) veilNow = want;
	float rest = 0;
	bool ring = false;
	const float k = ui::Dpi();
	for (int i = 0; i < (int)dots.size(); i++)
	{
		Dot& p = dots[i];
		const Goal g = Aim(i, calm ? 0 : t);
		if (mode == Mode::Gather ? (float)i / Count() >= gathered : mode == Mode::Mark && state[i] == Wait) ring = true;
		if (calm) p = {g.x, g.y, g.w, g.h, g.r, g.l, 0, 0};
		else
		{
			const float st = mode == Mode::Strip ? 120 : 46 + 26 * Rnd(i + 40), d = 2 * std::sqrt(st) * (mode == Mode::Strip ? 0.8f : 0.86f), a = 1 - std::exp(-dt * 11);
			p.vx += ((g.x - p.x) * st - p.vx * d) * dt, p.vy += ((g.y - p.y) * st - p.vy * d) * dt;
			p.x += p.vx * dt, p.y += p.vy * dt;
			p.w += (g.w - p.w) * a, p.h += (g.h - p.h) * a, p.r += (g.r - p.r) * a, p.l += (g.l - p.l) * a;
		}
		rest += std::abs(g.x - p.x) + std::abs(g.y - p.y) + std::abs(g.h - p.h) + std::abs(g.l - p.l) * 30;
		float l = p.l;
		if (glint > 0 && mode == Mode::Mark && t > glint)
		{
			float z = std::abs((p.x - cx) + (p.y - cy) - (float)(t - glint) * 900 * scale + 560 * scale);
			if (z < 120) l -= 0.42f * (1 - z / 120);
		}
		l *= veilNow;
		if (l < 0.01f) continue;
		const ImU32 col = ui::Fade(mode == Mode::Mark && state[i] == Bad ? C("Error") : IM_COL32(244, 244, 245, 255), std::clamp(l, 0.0f, 1.0f));
		const float v = std::hypot(p.vx, p.vy);
		float hx, hy, ang, mx = p.x, my = p.y;
		if (mode != Mode::Strip && v > 240)
		{
			float len = std::min(46.0f, v * 0.03f);
			ang = std::atan2(p.vy, p.vx), hx = (len + p.w * 0.5f) / 2, hy = std::max(0.6f, p.w * 0.3f);
			mx -= std::cos(ang) * (len - p.w * 0.5f) / 2, my -= std::sin(ang) * (len - p.w * 0.5f) / 2;
		}
		else ang = p.r, hx = p.w / 2, hy = p.h / 2;
		if (std::abs(ang) < 0.004f) { dl->AddRectFilled(ImVec2((mx - hx) * k, (my - hy) * k), ImVec2((mx + hx) * k, (my + hy) * k), col); continue; }
		const float cs = std::cos(ang), sn = std::sin(ang);
		auto pt = [&](float a, float b) { return ImVec2((mx + a * cs - b * sn) * k, (my + a * sn + b * cs) * k); };
		dl->AddQuadFilled(pt(-hx, -hy), pt(hx, -hy), pt(hx, hy), pt(-hx, hy), col);
	}
	moving = !calm && (veilNow != want || (ring && veilNow > 0) || rest > dots.size() * 0.05f || (glint > 0 && t < glint + 1.8));
}

} // namespace field
