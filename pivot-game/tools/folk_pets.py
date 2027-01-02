"""Dogs and cats, out of the same kit as the people (make_folk.py): one mesh, the same bones with
other jobs (arms are front legs), and a tail. scripts/pet.gd moves them."""
import folk_kit as K
from folk_kit import *  # noqa: F401,F403


def pet(F, leg=0.30, long=0.50, fat=0.105, chest=1.12, head=0.088, snout=0.10, ears="flop", ear=1.0, tail="plume", coat="#C98F4E",
        under="#EBD6AE", mask=None, socks=None, nose="#17110E", collar="#D2402F", fluff=0.004, neck=0.13, back=None, eye="#2A1A10", tongue=True, cat=False):
    by = leg + fat * 0.86
    zr, zf = long * 0.5, -long * 0.5
    H = np.array([0.0, by + neck, zf - neck * 0.55])
    AT["Hips"] = np.array([0.0, by, zr * 0.55])
    AT["Chest"] = np.array([0.0, by, zf * 0.35])
    AT["Head"] = np.array([0.0, by + neck * 0.55, zf - neck * 0.12])
    AT["Lids"] = AT["Look"] = H.copy()
    AT["Mouth"] = H + (0, -head * 0.42, -head * 0.35)
    AT["Tail"] = np.array([0.0, by + fat * 0.62, zr + fat * 0.45])
    F.base["hair"] = coat
    back = back or shade(coat, -0.18)
    rng = np.random.default_rng(7)

    def fur(v, n_y=None, lo=by - fat * 0.75, hi=by - fat * 0.1):
        t = ss(hi, lo, v[:, 1])[:, None]
        u = ss(by + fat * 0.45, by + fat * 0.95, v[:, 1])[:, None]
        c = hexc(coat) * (1 - t) + hexc(under) * t
        return c * (1 - u) + hexc(back) * u

    def body_wt(v):
        t = ss(zr * 0.45, zf * 0.45, v[:, 2])
        return [("Chest", t), ("Hips", 1 - t)]

    # the trunk: rump, waist, ribs, breast
    zs = np.linspace(zr, zf, 11)
    k = np.linspace(0, 1, 11)
    ry = fat * np.interp(k, [0, 0.12, 0.4, 0.72, 0.9, 1.0], [0.72, 0.95, 0.86, 1.0 * chest, 1.02 * chest, 0.80])
    rx = ry * np.interp(k, [0, 0.4, 0.75, 1.0], [0.86, 0.84, 0.88, 0.80])
    cy = by + fat * np.interp(k, [0, 0.4, 0.8, 1.0], [0.02, 0.06, -0.06, 0.04])
    shag = lambda i, a: fluff * (np.sin(a * 5 + i * 1.7) + 0.6 * np.sin(a * 11 - i * 2.3))
    p = loft([(0, cy[i], zs[i]) for i in range(11)], rx, ry, 26, front=(0, 1, 0), bulge=shag, cap0=0.7, cap1=0.6)
    F.add(p, fur(p.v), FUR, body_wt, 0.9)
    # the neck
    a, b = np.array([0, by + fat * 0.25, zf + fat * 0.30]), H + (0, -head * 0.15, head * 0.30)
    p = loft(bezier([a, (a + b) / 2 + (0, 0.02, 0.015), b], 8), np.linspace(fat * 0.70, head * 0.74, 8), np.linspace(fat * 0.78, head * 0.78, 8), 20, front=(0, 0, -1), bulge=shag, cap0=False, cap1=False)
    ln = np.linalg.norm(b - a)
    dd = (b - a) / ln
    nw = lambda v: (lambda t: [("Chest", 1 - t), ("Head", t)])(ss(0.25, 0.8, (v - a) @ dd / ln))
    c = np.tile(hexc(coat), (len(p.v), 1))
    f_ = ss(0.0, -0.03, p.v[:, 2] - (a[2] + b[2]) / 2)[:, None] * ss(by + neck * 0.9, by, p.v[:, 1])[:, None]
    F.add(p, c * (1 - f_) + hexc(under) * f_, FUR, nw, 0.9)
    # the collar
    m = a + (b - a) * 0.62
    F.add(ring(m, dd, head * 0.80, 0.007, 26, 7), collar, PLAIN, "Head", 0.5)
    F.add(disc(m + unit(np.cross((1, 0, 0), dd)) * -(head * 0.80 + 0.008) + (0, -0.014, 0), (0, 0.15, -1), 0.013, 0.004, 14), "#E8C35A", METAL, "Head", 0.3)
    # the head: skull, muzzle, nose
    def skull(D, P):
        x, y, f = D[:, 0], D[:, 1], -D[:, 2]
        k = 1 + 0.07 * np.exp(-((y - 0.45) / 0.4) ** 2) - 0.16 * ss(0.0, 0.9, f) * ss(-0.5, 0.2, y) * (0.5 if cat else 1.0)
        return P * k[:, None]
    p = ball(H, (head * (1.12 if cat else 0.98), head * 0.94, head * 1.0), 30, 20, deform=skull)
    c = np.tile(hexc(coat), (len(p.v), 1))
    r = p.v - H
    if mask:
        t = (np.exp(-(r[:, 0] / (head * 0.30)) ** 2) * ss(0.1 * head, -0.5 * head, r[:, 2]))[:, None]
        c = c * (1 - t) + hexc(mask) * t
    t = (ss(-0.1 * head, -0.75 * head, r[:, 1]))[:, None]
    c = c * (1 - t) + hexc(under) * t
    F.add(p, c, FUR, "Head", 0.9)
    skull_part = p
    q0 = H + (0, -head * 0.26, -head * 0.50)
    tip = H + (0, -head * 0.36, -head * 0.80 - snout * 0.74)
    w0, w1 = head * (0.60 if not cat else 0.52), head * (0.36 if not cat else 0.40)
    p = loft([q0, q0 * 0.5 + tip * 0.5, tip * 0.85 + q0 * 0.15, tip], [w0 * 1.08, (w0 + w1) * 0.52, w1 * 1.06, w1 * 0.92], [head * 0.52, head * 0.41, head * 0.33, head * 0.27], 20, front=(0, 1, 0), cap0=False, cap1=0.6)
    F.add(p, mask or under, FUR, "Head", 0.9)
    F.add(ball(tip + (0, head * 0.17, -head * 0.13), (head * (0.20 if not cat else 0.11), head * 0.14, head * 0.13), 14, 9), nose, EYE, "Head", 0.25)
    # the jaw, and what hangs out of it
    j0, j1 = q0 + (0, -head * 0.30, head * 0.05), tip + (0, -head * 0.26, head * 0.16)
    F.add(loft([j0, (j0 + j1) / 2, j1], [w0 * 0.72, w1 * 0.86, w1 * 0.66], [head * 0.13, head * 0.11, head * 0.08], 16, front=(0, 1, 0), cap0=0.4, cap1=0.6), under, FUR, "Mouth", 0.9)
    if tongue:
        F.add(strand([j0 * 0.4 + j1 * 0.6 + (0, head * 0.10, 0), j1 + (0.004, head * 0.12, -head * 0.12), j1 + (0.010, -head * 0.32, -head * 0.22)], head * 0.40, head * 0.10, 8, 8, front=(0, 1, 0), tip=0.75, root=0.9), "#E07A86", EYE, "Mouth", 0.35)
    # eyes
    for s in (-1, 1):
        x = head * (0.44 if not cat else 0.46)
        q, nn = front_of(skull_part, s * x, H[1] + head * 0.10)
        er = head * (0.20 if not cat else 0.24)
        c0 = q + (0, 0, er * 0.45)
        if cat:
            F.add(ball(c0, er, 16, 10), "#B9D24A", EYE, "Head", 0.08)
            F.add(ball(c0 + (0, 0, -er * 0.55), (er * 0.24, er * 0.72, er * 0.52), 10, 8), "#0B0908", EYE, "Look", 0.06)
        else:
            F.add(ball(c0, er, 16, 10), eye, EYE, "Head", 0.06)
        F.add(ball(c0 + (-0.30 * er, 0.42 * er, -0.86 * er), er * 0.20, 8, 5), "#FFFFFF", EYE, "Head", 0.05)
        # the lid over it
        p = ball(c0, er * 1.10, 14, 8, rot((1, 0, 0), 0.25), lo=0.30)
        F.add(p, shade(coat, -0.22), FUR, "Lids", 0.9)
        if not cat:
            F.add(ball(q + (s * 0.0, er * 1.55, 0.004), (er * 0.8, er * 0.36, er * 0.4), 10, 6), shade(coat, 0.18), FUR, "Head", 0.9)
        # ears
        e0, _ = hit(skull_part, H + (s * head * 0.62, head * 2.0, head * 0.16), (0, -1, 0), 1.0)
        if e0 is None:
            e0 = H + np.array([s * head * 0.6, head * 0.7, 0.0])
        ec = shade(coat, -0.28)
        if ears == "flop":
            o = e0 + (0, -0.006, 0)
            F.add(strand([o, o + (s * head * 0.55, head * 0.12, 0), o + (s * head * 0.82, -head * 0.6 * ear, -head * 0.02), o + (s * head * 0.52, -head * 1.45 * ear, -head * 0.12)], head * 0.72 * ear, 0.017, 11, 10, front=(s, 0.2, 0), tip=0.62, root=0.55), ec, FUR, "Head", 0.92)
        else:
            o = e0 + (0, -0.010, 0)
            up = np.array([s * 0.22, 1.0, 0.06])
            hgt = head * (1.0 if not cat else 0.80) * ear
            for (dz, col, w, th, h2) in ((0.0, coat, 0.74, 0.020, 1.0), (-0.009, "#E8B7A6", 0.46, 0.012, 0.80)):
                F.add(strand([o + (0, 0, dz), o + up * hgt * 0.5 * h2 + (0, 0, dz), o + up * hgt * h2 + (0, 0, dz)], head * w, th, 8, 10, front=(0, 0, -1), tip=0.12, root=1.0), col, FUR, "Head", 0.92)
        if cat:
            for i in range(3):
                b0 = tip + (s * head * 0.22, head * (0.05 - 0.07 * i), head * 0.10)
                F.add(strand([b0, b0 + (s * head * 0.6, head * (0.10 - 0.10 * i), 0), b0 + (s * head * 1.15, head * (0.12 - 0.20 * i), 0.01)], 0.0022, 0.0022, 6, 5), "#F4F1EA", HAIR, "Head", 0.6)
    # legs
    sock = socks or under
    for s, n in ((-1, "L"), (1, "R")):
        x = fat * 0.52 * s
        paw = np.array([fat * 0.30, fat * 0.20, fat * 0.42])
        sh, el, wr = np.array([x, by - fat * 0.10, zf * 0.72]), np.array([x * 1.06, leg * 0.62, zf * 0.66]), np.array([x * 1.06, leg * 0.17 + 0.01, zf * 0.74])
        AT["Arm" + n], AT["Fore" + n], AT["Hand" + n] = sh, el, wr
        path = np.concatenate([bezier([sh, (sh + el) / 2 + (0, 0, 0.005), el], 5), bezier([el, (el + wr) / 2, wr, wr + (0, -wr[1] * 0.55, -0.006)], 7)[1:]])
        rr = fat * np.interp(np.linspace(0, 1, len(path)), [0, 0.16, 0.32, 0.5, 0.85, 1], [0.26, 0.42, 0.40, 0.28, 0.23, 0.26])
        def lw(v, n=n, u="Arm", d="Fore", h="Hand", ey=el[1], wy=wr[1]):
            k1, k2 = ss(ey + 0.02, ey - 0.02, v[:, 1]), ss(wy + 0.012, wy - 0.012, v[:, 1])
            return [(u + n, 1 - k1), (d + n, k1 * (1 - k2)), (h + n, k1 * k2)]
        p = loft(path, rr, rr * 1.12, 14, bulge=lambda i, a: fluff * 0.5 * np.sin(a * 5 + i * 2.1), cap0=0.9, cap1=0.3)
        c = np.tile(hexc(coat), (len(p.v), 1))
        t = ss(leg * 0.52, leg * 0.30, p.v[:, 1])[:, None]
        F.add(p, c * (1 - t) + hexc(sock) * t, FUR, lw, 0.9)
        F.add(ball((wr[0], paw[1] * 0.95, wr[2] - paw[2] * 0.42), paw, 14, 9), sock, FUR, "Hand" + n, 0.9)
        # behind: a ham, a knee forwards, a hock backwards
        hp, kn, hk = np.array([x, by + fat * 0.02, zr * 0.70]), np.array([x * 1.16, leg * 0.64, zr * 0.52]), np.array([x * 1.12, leg * 0.30, zr * 0.98])
        AT["Leg" + n], AT["Shin" + n], AT["Foot" + n] = hp, kn, hk
        ft = np.array([x * 1.12, 0.012, zr * 0.86])
        path = np.concatenate([bezier([hp, (hp + kn) / 2 + (0, 0.0, 0.0), kn], 5), bezier([kn, kn * 0.35 + hk * 0.65 + (0, 0, -0.004), hk], 5)[1:], bezier([hk, (hk + ft) / 2, ft], 4)[1:]])
        rr = fat * np.interp(np.linspace(0, 1, len(path)), [0, 0.14, 0.32, 0.55, 0.75, 1], [0.34, 0.58, 0.52, 0.28, 0.20, 0.22])
        def hw(v, n=n, ky=kn[1], hy=hk[1]):
            k1, k2 = ss(ky + 0.03, ky - 0.02, v[:, 1]), ss(hy + 0.018, hy - 0.014, v[:, 1])
            return [("Leg" + n, 1 - k1), ("Shin" + n, k1 * (1 - k2)), ("Foot" + n, k1 * k2)]
        p = loft(path, rr * 0.86, rr * 1.18, 16, bulge=lambda i, a: fluff * 0.5 * np.sin(a * 5 + i * 1.3), cap0=0.9, cap1=0.3)
        c = np.tile(hexc(coat), (len(p.v), 1))
        t = ss(leg * 0.45, leg * 0.22, p.v[:, 1])[:, None]
        F.add(p, c * (1 - t) + hexc(sock) * t, FUR, hw, 0.9)
        F.add(ball((ft[0], paw[1] * 0.95, ft[2] - paw[2] * 0.42), paw, 14, 9), sock, FUR, "Foot" + n, 0.9)
    # the tail
    t0 = AT["Tail"] - (0, 0.012, 0.03)
    if tail == "plume":
        F.add(strand([t0, t0 + (0, 0.05, 0.12), t0 + (0, 0.17, 0.22), t0 + (0, 0.27, 0.16)], fat * 0.72, fat * 0.86, 13, 14, front=(0, 0, 1), tip=0.2, root=0.42), coat, FUR, "Tail", 0.92)
    elif tail == "whip":
        F.add(strand([t0, t0 + (0, 0.03, 0.12), t0 + (0, 0.10, 0.22), t0 + (0, 0.20, 0.26)], fat * 0.32, fat * 0.32, 12, 10, front=(0, 0, 1), tip=0.35, root=0.9), coat, FUR, "Tail", 0.92)
    elif tail == "cat":
        F.add(strand([t0, t0 + (0, -0.01, 0.12), t0 + (0, 0.06, 0.24), t0 + (0, 0.26, 0.20), t0 + (0, 0.30, 0.30)], fat * 0.46, fat * 0.46, 16, 11, front=(0, 0, 1), tip=0.8, root=0.85), coat, FUR, "Tail", 0.92)
    elif tail == "pom":
        F.add(strand([t0, t0 + (0, 0.04, 0.05), t0 + (0, 0.12, 0.08)], fat * 0.22, fat * 0.22, 7, 8, front=(0, 0, 1), tip=0.9, root=0.9), coat, FUR, "Tail", 0.92)
        F.add(ball(t0 + (0, 0.15, 0.09), fat * 0.52, 18, 12, deform=lambda D, P: P * (1 + 0.10 * np.sin(D[:, 0] * 14) * np.sin(D[:, 1] * 14 + 1) )[:, None]), coat, FUR, "Tail", 0.95)
    else:
        F.add(ball(t0 + (0, 0.02, 0.03), fat * 0.36, 14, 10), coat, FUR, "Tail", 0.92)
    return H


def curls(F, coat, H, head, by, fat, zf, zr, leg):
    """A poodle's pompoms."""
    def pom(c, r, w):
        F.add(ball(c, r, 26, 18, deform=lambda D, P: P * (1 + 0.075 * np.sin(D[:, 0] * 17 + 1) * np.sin(D[:, 1] * 17) * np.sin(D[:, 2] * 17 + 2))[:, None]), coat, FUR, w, 0.97)
    pom(H + (0, head * 0.85, head * 0.1), head * 0.86, "Head")
    pom((0, by + fat * 0.05, zf * 0.62), (fat * 1.22, fat * 1.25, fat * 1.05), "Chest")
    pom((0, by + fat * 0.10, zr * 0.86), (fat * 1.05, fat * 0.95, fat * 0.72), "Hips")
    for s, n in ((-1, "L"), (1, "R")):
        pom(AT["Hand" + n] + (0, 0.022, 0), fat * 0.46, "Fore" + n)
        pom(AT["Foot" + n] + (0, 0.0, 0), fat * 0.46, "Shin" + n)


def retriever(F):
    pet(F)


def corgi(F):
    pet(F, leg=0.135, long=0.50, fat=0.108, head=0.086, snout=0.075, ears="up", ear=1.25, tail="stub", coat="#D08B42", under="#F8F1E4", mask="#F8F1E4", collar="#3E7FC1", neck=0.12)


def dachshund(F):
    pet(F, leg=0.095, long=0.62, fat=0.082, head=0.070, snout=0.115, ears="flop", ear=0.95, tail="whip", coat="#6B3E22", under="#A8693A", collar="#E3B24A", neck=0.115, fluff=0.0015)


def poodle(F):
    H = pet(F, leg=0.30, long=0.38, fat=0.082, head=0.072, snout=0.095, ears="flop", ear=1.15, tail="pom", coat="#F2EDE4", under="#F2EDE4", collar="#E0568F", neck=0.15, back="#F2EDE4", fluff=0.002)
    curls(F, "#F4F0E8", H, 0.072, 0.30 + 0.082 * 0.86, 0.082, -0.19, 0.19, 0.30)


def tomcat(F):
    pet(F, leg=0.165, long=0.32, fat=0.070, chest=1.0, head=0.074, snout=0.012, ears="up", ear=1.0, tail="cat", coat="#8A8478", under="#EDE8DE", back="#5C564C", mask="#EDE8DE", collar="#D2402F", neck=0.085, fluff=0.002, tongue=False, cat=True, nose="#D98A86")


PETS = {"dog_gold": retriever, "dog_corgi": corgi, "dog_sausage": dachshund, "dog_poodle": poodle, "cat_grey": tomcat}
