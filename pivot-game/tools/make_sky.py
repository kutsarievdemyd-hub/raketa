"""The skies: clouds marched through by make_sky.c, and the air itself (sunlight scattered by it,
after Hillaire's "A Scalable and Production Ready Sky and Atmosphere Rendering Technique").

  python3 make_sky.py [day|gold|night ...]      -> godot/assets/sky/<name>_clouds.png, <name>_air.exr-ish
  SKY_PREVIEW=dir python3 make_sky.py day       -> also pictures of it, as seen from the ground
  SKY_N=1024 SKY_SPP=1 ...                      -> small and quick
"""
import os, subprocess, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "godot", "assets", "sky")
TMP = os.environ.get("SKY_TMP", os.path.join(HERE, "tex_raw"))

# name: sun's elevation, azimuth (as Godot's light is turned: 180 - y), seed, how much, how big, wisps,
# the picture's size; haze in the air, how strong the air's colours are, how much bluer than life
SKIES = {
    "day":   dict(el=32.0, az=145.0, seed=5, much=1.0, big=1.0, wisps=0.75, n=4096, haze=1.0, k=(15.6, 16.2, 20.7), sat=1.12),
    "gold":  dict(el=14.0, az=145.0, seed=11, much=0.8, big=1.25, wisps=1.0, n=4096, haze=1.6, k=(20.0, 17.0, 18.0), sat=1.18),
    "night": dict(el=48.0, az=70.0, seed=23, much=0.8, big=0.7, wisps=0.4, n=2048, haze=1.0, k=(1, 1, 1), sat=1.0),
}


def dirs(n):
    """The direction each pixel of the picture looks in (see make_sky.c)."""
    g = (np.arange(n, dtype=np.float32) + 0.5) / n * 2 - 1
    u, v = np.meshgrid(g, g)
    x = (u + v) * 0.5
    z = (u - v) * 0.5
    y = np.maximum(1 - np.abs(x) - np.abs(z), 0.0005)
    l = 1 / np.sqrt(x * x + y * y + z * z)
    return x * l, y * l, z * l


def sample(im, x, y, z):
    """The picture, looked up by direction."""
    n = im.shape[0]
    s = np.abs(x) + np.abs(y) + np.abs(z)
    x, z = x / s, z / s
    u = np.clip(((x + z) * 0.5 + 0.5) * n - 0.5, 0, n - 1.001)
    v = np.clip(((x - z) * 0.5 + 0.5) * n - 0.5, 0, n - 1.001)
    i, j = u.astype(int), v.astype(int)
    a, b = (u - i)[..., None], (v - j)[..., None]
    return (im[j, i] * (1 - a) + im[j, i + 1] * a) * (1 - b) + (im[j + 1, i] * (1 - a) + im[j + 1, i + 1] * a) * b


# ---------------------------------------------------------------- the air

RE, RT = 6360.0, 6460.0
RAY = np.array([5.802, 13.558, 33.1]) * 1e-3
MIE_S, MIE_A = 3.996e-3, 4.40e-3
OZO = np.array([0.650, 1.881, 0.085]) * 1e-3


def medium(h, haze=1.0):
    h = np.maximum(h, 0.0)[..., None]
    r = np.exp(-h / 8.0)
    m = np.exp(-h / 1.2) * haze
    o = np.maximum(0.0, 1 - np.abs(h - 25.0) / 15.0)
    sr = RAY * r
    sm = MIE_S * m * np.ones(3)
    return sr, sm, sr + sm + MIE_A * m + OZO * o


def out_of(r, mu):
    """How far it is from r, looking along mu, to the top of the air / to the ground (-1: never)."""
    top = -r * mu + np.sqrt(np.maximum(0, r * r * (mu * mu - 1) + RT * RT))
    d = r * r * (mu * mu - 1) + RE * RE
    gr = np.where((d >= 0) & (mu < 0), -r * mu - np.sqrt(np.maximum(d, 0)), -1.0)
    return top, gr


class Air:
    def __init__(self, haze=1.0):
        self.haze = haze
        nh, nm = 64, 256
        self.h = np.linspace(0, 1, nh) ** 2 * (RT - RE)
        self.mu = np.linspace(-0.3, 1, nm)
        H, M = np.meshgrid(self.h, self.mu, indexing="ij")
        r = RE + H
        top, gr = out_of(r, M)
        n = 60
        tau = np.zeros(H.shape + (3,))
        for i in range(n):
            t = top * (i + 0.5) / n
            hh = np.sqrt(r * r + t * t + 2 * r * M * t) - RE
            tau += medium(hh, haze)[2] * (top / n)[..., None]
        self.T = np.exp(-tau) * np.where(gr >= 0, 0.0, 1.0)[..., None]
        # light scattered more than once (from everywhere alike)
        nd = 32
        self.mh = np.linspace(0, RT - RE - 0.01, 24)
        self.mm = np.linspace(-0.25, 1, 32)
        H, M = np.meshgrid(self.mh, self.mm, indexing="ij")
        L2 = np.zeros(H.shape + (3,))
        fm = np.zeros(H.shape + (3,))
        k = np.arange(nd * 2)
        ph = np.arccos(1 - 2 * (k + 0.5) / (nd * 2))
        th = np.pi * (1 + 5 ** 0.5) * k
        sun = np.stack([np.sqrt(np.maximum(0, 1 - M * M)), M, np.zeros_like(M)], -1)
        for q in range(nd * 2):
            d = np.array([np.cos(th[q]) * np.sin(ph[q]), np.cos(ph[q]), np.sin(th[q]) * np.sin(ph[q])])
            r = RE + H
            top, gr = out_of(r, np.full_like(H, d[1]))
            far = np.where(gr >= 0, gr, top)
            thr = np.ones(H.shape + (3,))
            ns = 20
            for i in range(ns):
                t = far * (i + 0.5) / ns
                px = d[0] * t; py = r + d[1] * t; pz = d[2] * t
                rr = np.sqrt(px * px + py * py + pz * pz)
                mus = (px * sun[..., 0] + py * sun[..., 1]) / rr
                sr, sm, ex = medium(rr - RE, haze)
                s = sr + sm
                seg = np.exp(-ex * (far / ns)[..., None])
                w = thr * (1 - seg) / ex
                L2 += w * s * self.trans(rr - RE, mus) / (4 * np.pi) / (nd * 2)
                fm += w * s / (nd * 2)
                thr = thr * seg
            hit = gr >= 0
            px = d[0] * far; py = r + d[1] * far; pz = d[2] * far
            rr = np.sqrt(px * px + py * py + pz * pz)
            mus = (px * sun[..., 0] + py * sun[..., 1]) / rr
            L2 += (thr * self.trans(rr - RE, mus) * np.maximum(mus, 0)[..., None] * 0.3 / np.pi) * hit[..., None] / (nd * 2)
        self.M = L2 / (1 - fm)

    def trans(self, h, mu):
        a = np.sqrt(np.clip(h, 0, RT - RE) / (RT - RE)) * (self.T.shape[0] - 1)
        b = (np.clip(mu, -0.3, 1) + 0.3) / 1.3 * (self.T.shape[1] - 1)
        return bil(self.T, a, b)

    def multi(self, h, mu):
        a = np.clip(h / self.mh[-1], 0, 1) * (self.M.shape[0] - 1)
        b = (np.clip(mu, -0.25, 1) + 0.25) / 1.25 * (self.M.shape[1] - 1)
        return bil(self.M, a, b)

    def look(self, dx, dy, dz, sun, g=0.8, n=48):
        """What the air sends down along each direction, from the ground."""
        r0 = RE + 0.05
        top, _ = out_of(np.full_like(dx, r0), np.maximum(dy, 0.0))
        c = dx * sun[0] + dy * sun[1] + dz * sun[2]
        pr = 3 / (16 * np.pi) * (1 + c * c)
        pm = 3 / (8 * np.pi) * (1 - g * g) * (1 + c * c) / ((2 + g * g) * (1 + g * g - 2 * g * c) ** 1.5)
        L = np.zeros(dx.shape + (3,))
        thr = np.ones(dx.shape + (3,))
        prev = np.zeros_like(dx)
        for i in range(n):
            t = top * ((i + 1) / n) ** 2
            tm = (t + prev) * 0.5
            dt = (t - prev)[..., None]
            px = dx * tm; py = r0 + np.maximum(dy, 0) * tm; pz = dz * tm
            rr = np.sqrt(px * px + py * py + pz * pz)
            mus = (px * sun[0] + py * sun[1] + pz * sun[2]) / rr
            sr, sm, ex = medium(rr - RE, self.haze)
            S = (sr * pr[..., None] + sm * pm[..., None]) * self.trans(rr - RE, mus) + (sr + sm) * self.multi(rr - RE, mus)
            seg = np.exp(-ex * dt)
            L += thr * S * (1 - seg) / ex
            thr = thr * seg
            prev = t
        return L


def bil(T, a, b):
    i = np.clip(a.astype(int), 0, T.shape[0] - 2)
    j = np.clip(b.astype(int), 0, T.shape[1] - 2)
    u, v = (a - i)[..., None], (b - j)[..., None]
    return (T[i, j] * (1 - v) + T[i, j + 1] * v) * (1 - u) + (T[i + 1, j] * (1 - v) + T[i + 1, j + 1] * v) * u


def sat(c, k):
    g = (c * np.array([0.2126, 0.7152, 0.0722])).sum(-1, keepdims=True)
    return np.maximum(0, g + (c - g) * k)


def tone(c):
    """Something like the game's own picture (filmic, a bit of extra colour)."""
    c = sat(c * 1.05, 1.12)
    a, b, cc, d, e = 2.51, 0.03, 2.43, 0.59, 0.14
    c = np.clip(c * 0.62 * (a * c * 0.62 + b) / (c * 0.62 * (cc * c * 0.62 + d) + e), 0, 1)
    return (np.clip(c, 0, 1) ** (1 / 2.2) * 255).astype(np.uint8)


def sun_dir(el, az):
    e, a = np.radians(el), np.radians(az)
    return np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])


def shoot(clouds, air, s, look_az, look_el, fov=75, w=960, h=540, sunc=(0.92, 0.85, 0.75), amb=(0.27, 0.36, 0.52)):
    a, e = np.radians(look_az), np.radians(look_el)
    f = np.array([np.sin(a) * np.cos(e), np.sin(e), np.cos(a) * np.cos(e)])
    r = np.cross(f, [0, 1, 0]); r /= np.linalg.norm(r)
    u = np.cross(r, f)
    t = np.tan(np.radians(fov) / 2)
    xs, ys = np.meshgrid((np.arange(w) + 0.5) / w * 2 - 1, 1 - (np.arange(h) + 0.5) / h * 2)
    d = f + r * (xs * t * w / h)[..., None] + u * (ys * t)[..., None]
    d /= np.linalg.norm(d, axis=-1, keepdims=True)
    x, y, z = d[..., 0], np.maximum(d[..., 1], 0.001), d[..., 2]
    base = sample(air, x, y, z)
    c = sample(clouds, x, y, z)
    near = c[..., 3:4]
    lit = c[..., 0:1] * np.array(sunc) + c[..., 1:2] * np.array(amb)
    hor = sample(air, x, np.maximum(y, 0.02), z)
    col = base * (1 - c[..., 2:3]) + lit * near + hor * c[..., 2:3] * (1 - near)
    sd = (d * sun_dir(s["el"], s["az"])).sum(-1)
    col += (np.array([1.0, 0.9, 0.75]) * (np.maximum(sd, 0) ** 400)[..., None] * 0.8 + (sd > 0.99996)[..., None] * 20.0) * (1 - c[..., 2:3])
    col[d[..., 1] < 0] = (0.18, 0.2, 0.2)
    return tone(col)


def noise3(x, y, z, seed):
    """Smooth 3D noise, -1..1."""
    rng = np.random.default_rng(seed)
    t = rng.uniform(-1, 1, (32, 32, 32)).astype(np.float32)
    ix, iy, iz = np.floor(x).astype(int), np.floor(y).astype(int), np.floor(z).astype(int)
    fx, fy, fz = x - ix, y - iy, z - iz
    fx, fy, fz = [f * f * (3 - 2 * f) for f in (fx, fy, fz)]
    g = lambda a, b, c: t[(ix + a) & 31, (iy + b) & 31, (iz + c) & 31]
    m = lambda a, b, f: a + (b - a) * f
    return m(m(m(g(0, 0, 0), g(1, 0, 0), fx), m(g(0, 1, 0), g(1, 1, 0), fx), fy),
             m(m(g(0, 0, 1), g(1, 0, 1), fx), m(g(0, 1, 1), g(1, 1, 1), fx), fy), fz)


def fbm3(x, y, z, oct, seed):
    v, a = 0, 0.5
    for i in range(oct):
        v = v + a * noise3(x, y, z, seed + i)
        x, y, z = x * 2.07 + 5.3, y * 2.07 + 1.7, z * 2.07 + 9.1
        a *= 0.5
    return v


def night_air(n, moon):
    """Deep blue, lighter towards the horizon and round the moon, and the Milky Way across it."""
    x, y, z = [a.astype(np.float64) for a in dirs(n)]
    t = np.sqrt(y)[..., None]
    c = np.array([0.075, 0.105, 0.215]) * (1 - t) ** 2.2 + np.array([0.010, 0.018, 0.062]) * (1 - (1 - t) ** 2.2)
    m = np.maximum(0, x * moon[0] + y * moon[1] + z * moon[2])[..., None]
    c = c + np.array([0.055, 0.066, 0.105]) * m ** 9 + np.array([0.14, 0.16, 0.22]) * m ** 160
    # the band: along a great circle; denser and warmer in the middle, with dust in front of it
    pole = np.array([0.62, 0.42, -0.66]); pole /= np.linalg.norm(pole)
    off = x * pole[0] + y * pole[1] + z * pole[2] + 0.05 * fbm3(x * 2.2, y * 2.2, z * 2.2, 3, 5)
    along = np.maximum(0, x * 0.75 + y * 0.35 + z * 0.92 * 0.6)
    body = np.exp(-(off / 0.20) ** 2) * (0.35 + 0.65 * along)
    lumps = 0.55 + 0.9 * fbm3(x * 5, y * 5, z * 5, 5, 31)
    dust = np.exp(-((off + 0.02) / 0.055) ** 2) * np.clip(0.75 + 1.6 * fbm3(x * 6, y * 6, z * 6, 5, 77), 0, 1)
    w = np.clip(body * np.clip(lumps, 0, 2) * (1 - 0.8 * dust), 0, None)
    col = np.array([0.060, 0.066, 0.100]) * w[..., None] + np.array([0.030, 0.020, 0.012]) * (w * along ** 3)[..., None]
    return c + col * np.clip(y * 3 - 0.15, 0, 1)[..., None]


def moon_picture(n=256):
    g = (np.arange(n) + 0.5) / n * 2 - 1
    x, y = np.meshgrid(g, g)
    r2 = x * x + y * y
    z = np.sqrt(np.maximum(0, 1 - r2))
    seas = np.clip(0.5 + 1.5 * fbm3(x * 1.6 + 3, y * 1.6 + 4, z * 1.6, 4, 3), 0, 1)
    seas = seas * seas * (3 - 2 * seas)
    tone_ = 0.95 - 0.40 * seas + 0.10 * fbm3(x * 9, y * 9, z * 9, 3, 9)
    rng = np.random.default_rng(4)
    for _ in range(70):
        a, q = rng.uniform(0, 6.283), np.sqrt(rng.uniform(0, 0.9))
        cx, cy, cr = np.cos(a) * q, np.sin(a) * q, 0.02 + 0.09 * rng.uniform() ** 3
        d = np.hypot(x - cx, y - cy) / cr
        tone_ += 0.16 * np.exp(-((d - 1) / 0.22) ** 2) - 0.10 * (d < 1) * (1 - d * d)
        if cr > 0.07:
            tone_ += 0.09 * np.exp(-d / 3.5) * np.clip(np.cos(np.arctan2(y - cy, x - cx) * 11 + a) , 0, 1)
    tone_ = np.clip(tone_ * (0.80 + 0.20 * z), 0, 1)
    al = np.clip((1 - np.sqrt(r2)) * n / 2.5, 0, 1)
    rgb = np.stack([tone_, tone_ * 0.985, tone_ * 0.94], -1)
    return Image.fromarray((np.concatenate([rgb, al[..., None]], -1) * 255).astype(np.uint8))


def write_hdr(path, a):
    """Radiance's own format, plain (not run-length packed)."""
    h, w = a.shape[:2]
    m = np.maximum(a.max(-1), 1e-32)
    e = np.floor(np.log2(m)) + 1
    s = np.ldexp(1.0, (8 - e).astype(int))
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = np.clip(np.floor(a * s[..., None]), 0, 255)
    out[..., 3] = np.clip(e + 128, 0, 255)
    with open(path, "wb") as f:
        f.write(b"#?RADIANCE\nFORMAT=32-bit_rle_rgbe\n\n-Y %d +X %d\n" % (h, w))
        f.write(out.tobytes())


def main():
    spp = os.environ.get("SKY_SPP", "4")
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(TMP, exist_ok=True)
    exe = os.path.join(TMP, "make_sky")
    subprocess.run(["gcc", "-O3", "-march=native", "-ffast-math", "-fopenmp", "-o", exe, os.path.join(HERE, "make_sky.c"), "-lm"], check=True)
    for name in sys.argv[1:] or list(SKIES) + ["moon"]:
        if name == "moon":
            moon_picture().save(os.path.join(OUT, "moon.png"))
            continue
        s = SKIES[name]
        n = int(os.environ.get("SKY_N", s["n"]))
        sun = sun_dir(s["el"], s["az"])
        if name == "night":
            a = night_air(512, sun)
        else:
            x, y, z = dirs(256)
            a = Air(s["haze"]).look(x.astype(float), y.astype(float), z.astype(float), sun)
            a = sat(a * np.array(s["k"]), s["sat"])
        print("%s: straight up %s, low %s" % (name, a[len(a) // 2, len(a) // 2].round(3), a[2, len(a) // 2].round(3)))
        write_hdr(os.path.join(OUT, "%s_air.hdr" % name), a.astype(np.float32))
        if os.environ.get("SKY_AIR"):
            continue
        raw = os.path.join(TMP, "sky_%s.raw" % name)
        subprocess.run([exe, raw] + [str(x) for x in (n, s["el"], s["az"], s["seed"], s["much"], s["big"], s["wisps"], spp)], check=True)
        cl = np.fromfile(raw, np.float32).reshape(n, n, 4)
        os.remove(raw)
        print("  sun light 50/90/99/99.9%%: %s" % np.percentile(cl[::4, ::4, 0][cl[::4, ::4, 2] > 0.5], [50, 90, 99, 99.9]).round(2),
              "covered %.0f%%" % (100 * cl[..., 2].mean()))
        im = np.stack([np.sqrt(np.clip(cl[..., 0] / 4, 0, 1)), np.clip(cl[..., 1] / 1.25, 0, 1), np.clip(cl[..., 2], 0, 1), np.clip(cl[..., 3], 0, 1)], -1)
        Image.fromarray((im * 255 + 0.5).astype(np.uint8)).save(os.path.join(OUT, "%s_clouds.png" % name))
        prev = os.environ.get("SKY_PREVIEW")
        if prev:
            os.makedirs(prev, exist_ok=True)
            pics = [shoot(cl, a, s, s["az"] + o, e) for o, e in ((180, 24), (90, 24), (-90, 24), (0, 24), (150, 45), (45, 50))]
            top = np.concatenate(pics[:2], 1); mid = np.concatenate(pics[2:4], 1); bot = np.concatenate(pics[4:], 1)
            Image.fromarray(np.concatenate([top, mid, bot], 0)).save(os.path.join(prev, "%s.jpg" % name), quality=92)


if __name__ == "__main__":
    main()
