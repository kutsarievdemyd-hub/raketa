## A person: one skinned mesh (assets/folk, made by tools/make_folk.py), poses, and eyes that
## follow you about. Whoever puts one somewhere says what it is doing (`act`) or how far it has
## walked (`gait`); Folk.tick moves them all: the near ones every frame, the far ones now and then.
extends Node3D

const Art = preload("res://scripts/art.gd")
const Self = preload("res://scripts/folk.gd")

enum {HIPS, CHEST, HEAD, LIDS, LOOK, MOUTH, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R, LEG_L, SHIN_L, FOOT_L, LEG_R, SHIN_R, FOOT_R}
const BONES := 18
const PARENT := [-1, 0, 1, 2, 2, 2, 1, 6, 7, 1, 9, 10, 0, 12, 13, 0, 15, 16]
## where the joints of a grown-up of 1.76 m are (what the poses below are written for)
const JOINT := [Vector3(0, 0.86, 0), Vector3(0, 1.02, 0), Vector3(0, 1.31, 0), Vector3(0, 1.512, -0.128), Vector3(0, 1.512, -0.128), Vector3(0, 1.405, -0.16),
	Vector3(-0.176, 1.182, 0), Vector3(-0.236, 0.945, 0), Vector3(-0.290, 0.722, 0), Vector3(0.176, 1.182, 0), Vector3(0.236, 0.945, 0), Vector3(0.290, 0.722, 0),
	Vector3(-0.09, 0.82, 0), Vector3(-0.095, 0.455, 0), Vector3(-0.097, 0.085, 0.015), Vector3(0.09, 0.82, 0), Vector3(0.095, 0.455, 0), Vector3(0.097, 0.085, 0.015)]

## What people do with themselves. hips: how far they're moved (m); chest, head, hip: turned, in
## degrees; l, r: where the hands are (m, as if 1.76 m tall), el, er: which way the elbows point;
## hl, hr: the hands turned at the wrist; fl, fr: where the ankles are, kl, kr: which way the
## knees point. What isn't said stays as it is in "stand".
const POSES := {
	"stand": {"l": Vector3(-0.232, 0.735, -0.05), "r": Vector3(0.232, 0.735, -0.05), "el": Vector3(-0.35, 0, 1), "er": Vector3(0.35, 0, 1)},
	"lean": {"hip": Vector3(0, 0, 3), "chest": Vector3(0, 0, -5), "l": Vector3(-0.21, 0.90, 0.06), "r": Vector3(0.26, 0.76, -0.04), "el": Vector3(-1, 0, 0.5), "er": Vector3(0.4, 0, 1), "fl": Vector3(-0.15, 0.085, -0.03)},
	"akimbo": {"l": Vector3(-0.20, 0.915, -0.055), "r": Vector3(0.20, 0.915, -0.055), "el": Vector3(-1, 0, 0.25), "er": Vector3(1, 0, 0.25), "hl": Vector3(50, 0, 20), "hr": Vector3(50, 0, -20), "chest": Vector3(3, 0, 0)},
	"cross": {"l": Vector3(0.075, 1.075, -0.235), "r": Vector3(-0.085, 1.115, -0.205), "el": Vector3(-1, -0.6, 0), "er": Vector3(1, -0.6, 0)},
	"behind": {"l": Vector3(-0.045, 0.80, 0.19), "r": Vector3(0.045, 0.80, 0.19), "el": Vector3(-1, 0, 0.6), "er": Vector3(1, 0, 0.6), "chest": Vector3(3, 0, 0)},
	"clasp": {"l": Vector3(-0.045, 0.93, -0.235), "r": Vector3(0.045, 0.93, -0.235), "el": Vector3(-1, -0.3, 0.6), "er": Vector3(1, -0.3, 0.6)},
	"till": {"l": Vector3(-0.19, 0.98, -0.33), "r": Vector3(0.17, 1.00, -0.36), "el": Vector3(-1, -0.4, 0.5), "er": Vector3(1, -0.4, 0.5), "chest": Vector3(-5, 0, 0), "head": Vector3(-6, 0, 0)},
	"work": {"l": Vector3(-0.13, 1.00, -0.36), "r": Vector3(0.12, 1.02, -0.38), "el": Vector3(-1, -0.5, 0.4), "er": Vector3(1, -0.5, 0.4), "chest": Vector3(-9, 0, 0), "head": Vector3(-20, 0, 0)},
	"reach": {"l": Vector3(-0.20, 1.02, -0.30), "r": Vector3(0.16, 1.50, -0.40), "el": Vector3(-1, -0.4, 0.5), "er": Vector3(1, -0.8, 0), "head": Vector3(12, 0, 0)},
	"phone": {"r": Vector3(0.185, 1.385, -0.10), "er": Vector3(0.8, -1, -0.35), "hr": Vector3(-14, 0, 0), "head": Vector3(-2, 0, -7), "arms": "r"},
	"phone2": {"r": Vector3(0.10, 1.17, -0.34), "er": Vector3(0.9, -1, 0.2), "hr": Vector3(0, 70, 0), "head": Vector3(-15, -8, 0), "arms": "r"},
	"coffee": {"r": Vector3(0.17, 1.10, -0.30), "er": Vector3(0.7, -1, 0.3), "arms": "r"},
	"sip": {"r": Vector3(0.10, 1.33, -0.26), "er": Vector3(1, -0.8, 0), "head": Vector3(8, 0, 0), "arms": "r"},
	"clipboard": {"l": Vector3(-0.12, 1.06, -0.25), "el": Vector3(-1, -0.6, 0.3), "head": Vector3(-8, 0, 0), "arms": "l"},
	"leash": {"r": Vector3(0.20, 0.92, -0.32), "er": Vector3(0.6, -0.6, 0.8), "arms": "r"},
	"balloon": {"r": Vector3(0.20, 1.24, -0.20), "er": Vector3(0.8, -1, 0), "arms": "r"},
	"cane": {"r": Vector3(0.27, 0.80, -0.16), "er": Vector3(0.6, 0, 1), "arms": "r"},
	"bag": {"arms": ""},
	"pram": {"l": Vector3(-0.13, 1.02, -0.30), "r": Vector3(0.13, 1.02, -0.30), "hl": Vector3(-46, 0, 0), "hr": Vector3(-46, 0, 0), "el": Vector3(-1, -0.5, 0.6), "er": Vector3(1, -0.5, 0.6), "arms": "lr"},
	"plank": {"r": Vector3(0.265, 1.265, -0.29), "er": Vector3(0.7, -1, -0.1), "hr": Vector3(-20, 0, 0), "arms": "r"},
	"map": {"l": Vector3(-0.155, 1.12, -0.34), "r": Vector3(0.155, 1.12, -0.34), "el": Vector3(-1, -0.8, 0.2), "er": Vector3(1, -0.8, 0.2), "head": Vector3(-16, 0, 0), "arms": "lr"},
	"tray": {"l": Vector3(-0.23, 1.16, -0.30), "el": Vector3(-0.6, -1, 0.2), "arms": "l"},
	"wave": {"r": Vector3(0.36, 1.58, -0.06), "er": Vector3(1, -0.7, 0), "arms": "r"},
	"fist": {"r": Vector3(0.31, 1.44, -0.22), "er": Vector3(1, -0.7, 0), "chest": Vector3(-4, 0, 0), "head": Vector3(4, 0, 0), "arms": "r"},
	"scared": {"l": Vector3(-0.17, 1.47, -0.15), "r": Vector3(0.17, 1.47, -0.15), "el": Vector3(-1, -0.4, -0.4), "er": Vector3(1, -0.4, -0.4), "chest": Vector3(8, 0, 0), "head": Vector3(-4, 0, 0), "hips": Vector3(0, -0.07, 0.03), "arms": "lr"},
	"cower": {"hips": Vector3(0, -0.36, 0.06), "chest": Vector3(-38, 0, 0), "head": Vector3(-24, 0, 0), "l": Vector3(-0.12, 1.16, -0.42), "r": Vector3(0.12, 1.16, -0.42), "el": Vector3(-1, -0.6, 0), "er": Vector3(1, -0.6, 0), "fl": Vector3(-0.14, 0.085, -0.02), "fr": Vector3(0.14, 0.085, -0.02)},
	"cheer": {"l": Vector3(-0.30, 1.66, -0.08), "r": Vector3(0.30, 1.66, -0.08), "el": Vector3(-1, -0.4, 0), "er": Vector3(1, -0.4, 0), "chest": Vector3(6, 0, 0), "head": Vector3(8, 0, 0)},
	# seated: the hips where a chair of 0.46 m has them
	"sit": {"hips": Vector3(0, -0.315, 0), "chest": Vector3(-3, 0, 0), "l": Vector3(-0.13, 0.72, -0.30), "r": Vector3(0.13, 0.72, -0.30), "el": Vector3(-1, -0.2, 0.6), "er": Vector3(1, -0.2, 0.6), "fl": Vector3(-0.12, 0.085, -0.40), "fr": Vector3(0.12, 0.085, -0.40), "kl": Vector3(-0.1, 1, -0.6), "kr": Vector3(0.1, 1, -0.6)},
	"slouch": {"hips": Vector3(0, -0.36, -0.10), "hip": Vector3(18, 0, 0), "chest": Vector3(6, 0, 0), "head": Vector3(-16, 0, 0), "l": Vector3(-0.30, 0.76, -0.16), "r": Vector3(0.30, 0.76, -0.16), "el": Vector3(-1, 0, 0.6), "er": Vector3(1, 0, 0.6), "fl": Vector3(-0.17, 0.085, -0.62), "fr": Vector3(0.14, 0.085, -0.66), "kl": Vector3(-0.2, 1, -0.3), "kr": Vector3(0.2, 1, -0.3)},
	"desk": {"hips": Vector3(0, -0.315, 0), "chest": Vector3(-8, 0, 0), "head": Vector3(-8, 0, 0), "l": Vector3(-0.13, 0.80, -0.40), "r": Vector3(0.13, 0.80, -0.40), "el": Vector3(-1, -0.4, 0.5), "er": Vector3(1, -0.4, 0.5), "fl": Vector3(-0.12, 0.085, -0.38), "fr": Vector3(0.12, 0.085, -0.38), "kl": Vector3(-0.1, 1, -0.6), "kr": Vector3(0.1, 1, -0.6)},
	"eat": {"hips": Vector3(0, -0.315, 0), "chest": Vector3(-10, 0, 0), "head": Vector3(-10, 0, 0), "l": Vector3(-0.17, 0.80, -0.36), "r": Vector3(0.10, 1.02, -0.30), "el": Vector3(-1, -0.4, 0.5), "er": Vector3(1, -0.4, 0.3), "fl": Vector3(-0.12, 0.085, -0.30), "fr": Vector3(0.12, 0.085, -0.38), "kl": Vector3(-0.1, 1, -0.6), "kr": Vector3(0.1, 1, -0.6)},
	"drive": {"hips": Vector3(0, -0.42, 0.02), "hip": Vector3(10, 0, 0), "chest": Vector3(2, 0, 0), "head": Vector3(-8, 0, 0), "l": Vector3(-0.17, 0.90, -0.43), "r": Vector3(0.17, 0.90, -0.43), "el": Vector3(-1, -0.7, 0.3), "er": Vector3(1, -0.7, 0.3), "hl": Vector3(-10, 0, 0), "hr": Vector3(-10, 0, 0), "fl": Vector3(-0.13, 0.13, -0.62), "fr": Vector3(0.13, 0.13, -0.62), "kl": Vector3(-0.15, 1, -0.3), "kr": Vector3(0.15, 1, -0.3)},
	# (on the floor of a kart: the legs out in front, knees out to the sides)
	"kart": {"hips": Vector3(0, -0.66, 0.02), "hip": Vector3(20, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(-14, 0, 0), "l": Vector3(-0.15, 0.56, -0.40), "r": Vector3(0.15, 0.56, -0.40), "el": Vector3(-1, -0.6, 0.3), "er": Vector3(1, -0.6, 0.3), "hl": Vector3(-10, 0, 0), "hr": Vector3(-10, 0, 0),
		"fl": Vector3(-0.17, 0.20, -0.64), "fr": Vector3(0.17, 0.20, -0.64), "kl": Vector3(-0.45, 1, -0.2), "kr": Vector3(0.45, 1, -0.2), "toes": Vector3(48, 0, 0)},
	"along": {"hips": Vector3(0, -0.42, 0.02), "hip": Vector3(10, 0, 0), "chest": Vector3(2, 0, 0), "head": Vector3(-8, 0, 0), "l": Vector3(-0.15, 0.66, -0.30), "r": Vector3(0.15, 0.66, -0.30), "el": Vector3(-1, -0.4, 0.5), "er": Vector3(1, -0.4, 0.5), "fl": Vector3(-0.13, 0.13, -0.62), "fr": Vector3(0.13, 0.13, -0.58), "kl": Vector3(-0.15, 1, -0.3), "kr": Vector3(0.15, 1, -0.3)},
	# on a ride: arms in the air, and holding on for dear life
	"crash": {"hips": Vector3(0, -0.42, 0.04), "hip": Vector3(10, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(-14, 0, 0), "l": Vector3(-0.15, 1.08, -0.24), "r": Vector3(0.15, 1.10, -0.24), "el": Vector3(-1, -0.7, 0), "er": Vector3(1, -0.7, 0), "hl": Vector3(20, 0, 0), "hr": Vector3(20, 0, 0), "fl": Vector3(-0.13, 0.13, -0.62), "fr": Vector3(0.13, 0.13, -0.62), "kl": Vector3(-0.15, 1, -0.3), "kr": Vector3(0.15, 1, -0.3)},
	"whee": {"hips": Vector3(0, -0.315, 0), "hip": Vector3(6, 0, 0), "chest": Vector3(6, 0, 0), "head": Vector3(8, 0, 0), "l": Vector3(-0.31, 1.40, -0.12), "r": Vector3(0.31, 1.40, -0.12), "el": Vector3(-1, -0.3, 0), "er": Vector3(1, -0.3, 0), "fl": Vector3(-0.14, 0.12, -0.50), "fr": Vector3(0.14, 0.12, -0.46), "kl": Vector3(-0.1, 1, -0.5), "kr": Vector3(0.1, 1, -0.5)},
	"eek": {"hips": Vector3(0, -0.315, 0), "hip": Vector3(8, 0, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-20, 0, 0), "l": Vector3(-0.09, 1.16, -0.20), "r": Vector3(0.09, 1.18, -0.20), "el": Vector3(-1, -0.7, 0), "er": Vector3(1, -0.7, 0), "fl": Vector3(-0.10, 0.20, -0.36), "fr": Vector3(0.10, 0.20, -0.36), "kl": Vector3(-0.1, 1, -0.5), "kr": Vector3(0.1, 1, -0.5)},
	"ride": {"hips": Vector3(0, -0.20, 0), "chest": Vector3(-22, 0, 0), "head": Vector3(18, 0, 0), "l": Vector3(-0.24, 1.0, -0.50), "r": Vector3(0.24, 1.0, -0.50), "el": Vector3(-1, -0.5, 0.2), "er": Vector3(1, -0.5, 0.2), "fl": Vector3(-0.13, 0.25, -0.10), "fr": Vector3(0.13, 0.25, -0.10), "kl": Vector3(-0.1, 0.3, -1), "kr": Vector3(0.1, 0.3, -1)},
	# on skis (the poles are part of the skis' model), and with skates on: pushing off with one foot, then the other
	"ski": {"hips": Vector3(0, -0.17, 0.05), "chest": Vector3(-27, 0, 0), "head": Vector3(20, 0, 0), "l": Vector3(-0.30, 0.97, -0.36), "r": Vector3(0.30, 0.97, -0.36), "el": Vector3(-1, -0.3, 0.7), "er": Vector3(1, -0.3, 0.7),
		"fl": Vector3(-0.125, 0.125, 0.0), "fr": Vector3(0.125, 0.125, 0.0), "kl": Vector3(-0.05, 0.3, -1), "kr": Vector3(0.05, 0.3, -1)},
	"skate": {"hips": Vector3(0.03, -0.13, 0.05), "hip": Vector3(0, 0, -4), "chest": Vector3(-26, -10, 4), "head": Vector3(19, 6, 0), "l": Vector3(-0.30, 0.92, -0.22), "r": Vector3(0.34, 0.86, 0.20), "el": Vector3(-1, -0.3, 0.6), "er": Vector3(1, -0.3, 0.4),
		"fl": Vector3(-0.30, 0.16, 0.42), "fr": Vector3(0.09, 0.085, -0.03), "kl": Vector3(-0.3, 0.2, -1), "kr": Vector3(0.05, 0.3, -1)},
	"skate2": {"hips": Vector3(-0.03, -0.13, 0.05), "hip": Vector3(0, 0, 4), "chest": Vector3(-26, 10, -4), "head": Vector3(19, -6, 0), "l": Vector3(-0.34, 0.86, 0.20), "r": Vector3(0.30, 0.92, -0.22), "el": Vector3(-1, -0.3, 0.4), "er": Vector3(1, -0.3, 0.6),
		"fl": Vector3(-0.09, 0.085, -0.03), "fr": Vector3(0.30, 0.16, 0.42), "kl": Vector3(-0.05, 0.3, -1), "kr": Vector3(0.3, 0.2, -1)},
	# (flat on their back on a couch, head towards +z, dead to the world)
	"sleep": {"hips": Vector3(0, -0.24, 0.06), "hip": Vector3(84, 0, 0), "chest": Vector3(-4, 0, 0), "head": Vector3(-26, 0, 14), "l": Vector3(-0.05, 0.80, 0.19), "r": Vector3(0.27, 0.70, 0.62), "el": Vector3(-1, -0.4, 0), "er": Vector3(1, 0.3, 0.2),
		"fl": Vector3(-0.10, 0.64, -0.66), "fr": Vector3(0.12, 0.74, -0.60), "kl": Vector3(-0.1, 1, 0.1), "kr": Vector3(0.3, 1, 0.1), "toes": Vector3(72, 0, 0)},
	"lie": {"l": Vector3(-0.42, 1.0, 0.0), "r": Vector3(0.46, 1.22, 0.02), "el": Vector3(-0.2, -1, 0), "er": Vector3(0.2, -1, 0), "head": Vector3(0, 24, 6), "fl": Vector3(-0.19, 0.10, 0.02), "fr": Vector3(0.14, 0.12, -0.10), "kr": Vector3(0.6, 0, -1)},
	"climb": {"l": Vector3(-0.24, 1.52, -0.30), "r": Vector3(0.24, 1.44, -0.32), "el": Vector3(-1, -0.6, 0), "er": Vector3(1, -0.6, 0), "fl": Vector3(-0.12, 0.34, -0.16), "fr": Vector3(0.11, 0.12, 0.08), "head": Vector3(18, 0, 0)},
	"flail": {"l": Vector3(-0.52, 1.34, -0.12), "r": Vector3(0.50, 1.42, -0.16), "el": Vector3(-0.3, -1, 0.3), "er": Vector3(0.3, -1, 0.3), "chest": Vector3(12, 0, 0), "head": Vector3(-14, 0, 0), "fl": Vector3(-0.22, 0.22, -0.28), "fr": Vector3(0.24, 0.14, 0.16)},
	"punch": {"l": Vector3(-0.16, 1.22, -0.24), "r": Vector3(0.05, 1.26, -0.50), "el": Vector3(-1, -0.8, 0), "er": Vector3(1, -0.3, 0), "chest": Vector3(-6, 26, 0), "head": Vector3(0, -14, 0)},
	"guard": {"l": Vector3(-0.12, 1.26, -0.30), "r": Vector3(0.14, 1.22, -0.24), "el": Vector3(-1, -0.9, 0), "er": Vector3(1, -0.9, 0), "chest": Vector3(-8, -14, 0), "hips": Vector3(0, -0.05, 0)},
	# after an accident: sitting in the road holding one's head; getting up, or down to somebody; the small of the back;
	# and those who saw it happen
	"dazed": {"hips": Vector3(0, -0.735, 0.06), "hip": Vector3(12, 0, 0), "chest": Vector3(-20, 5, 4), "head": Vector3(-14, 0, 12), "l": Vector3(-0.31, 0.12, 0.26), "r": Vector3(0.17, 0.72, -0.13), "el": Vector3(-0.6, 0, 1), "er": Vector3(1, -0.6, -0.3), "hl": Vector3(60, 0, 0),
		"fl": Vector3(-0.17, 0.085, -0.74), "fr": Vector3(0.20, 0.085, -0.56), "kl": Vector3(-0.2, 1, -0.2), "kr": Vector3(0.25, 1, -0.2)},
	"kneel": {"hips": Vector3(0, -0.43, 0.10), "chest": Vector3(-26, 0, 0), "head": Vector3(-12, 0, 0), "l": Vector3(-0.15, 0.50, -0.42), "r": Vector3(0.17, 0.46, -0.44), "el": Vector3(-1, 0, 0.6), "er": Vector3(1, 0, 0.6),
		"fl": Vector3(-0.12, 0.085, -0.30), "fr": Vector3(0.12, 0.12, 0.42), "kl": Vector3(-0.15, 0.6, -1), "kr": Vector3(0.1, -0.7, -1)},
	"hurt": {"hips": Vector3(0, -0.06, 0.06), "hip": Vector3(0, 0, 4), "chest": Vector3(-34, 0, 5), "head": Vector3(16, 0, 4), "l": Vector3(-0.15, 0.60, -0.20), "r": Vector3(0.10, 0.99, 0.20), "el": Vector3(-1, 0, 0.6), "er": Vector3(1, 0.2, 0.5), "fr": Vector3(0.13, 0.085, 0.10)},
	"ache": {"r": Vector3(0.10, 1.0, 0.17), "er": Vector3(1, 0, 0.5), "arms": "r"},
	"shock": {"l": Vector3(-0.10, 1.38, -0.22), "r": Vector3(0.10, 1.38, -0.22), "el": Vector3(-1, -0.7, 0), "er": Vector3(1, -0.7, 0), "hl": Vector3(20, 0, 0), "hr": Vector3(20, 0, 0), "chest": Vector3(5, 0, 0), "hips": Vector3(0, -0.03, 0.02), "arms": "lr"},
	"film": {"l": Vector3(-0.02, 1.33, -0.38), "r": Vector3(0.06, 1.37, -0.40), "el": Vector3(-1, -0.9, 0), "er": Vector3(1, -0.9, 0), "head": Vector3(-3, 0, 0), "arms": "lr"},
	# (the same with a bag in the other hand)
	"shock1": {"r": Vector3(0.05, 1.37, -0.23), "er": Vector3(1, -0.7, 0), "hr": Vector3(20, 0, 0), "chest": Vector3(5, 0, 0), "hips": Vector3(0, -0.03, 0.02), "arms": "r"},
	"film1": {"r": Vector3(0.05, 1.37, -0.40), "er": Vector3(1, -0.9, 0), "head": Vector3(-3, 0, 0), "arms": "r"},
	"point": {"l": Vector3(-0.20, 0.915, -0.055), "r": Vector3(0.21, 1.27, -0.47), "el": Vector3(-1, 0, 0.25), "er": Vector3(1, -0.4, 0), "hl": Vector3(50, 0, 20), "chest": Vector3(-5, 12, 0), "head": Vector3(2, -8, 0)},
	"carry": {"l": Vector3(-0.21, 0.98, -0.36), "r": Vector3(0.21, 0.98, -0.36), "el": Vector3(-1, -0.5, 0.6), "er": Vector3(1, -0.5, 0.6), "chest": Vector3(6, 0, 0), "arms": "lr"},
	"drill": {"l": Vector3(-0.05, 1.27, -0.37), "r": Vector3(0.055, 1.13, -0.27), "el": Vector3(-1, -0.7, 0.2), "er": Vector3(1, -0.5, 0.5), "chest": Vector3(-7, 6, 0), "head": Vector3(-4, -4, 5), "fl": Vector3(-0.14, 0.085, -0.16), "fr": Vector3(0.15, 0.085, 0.15)},
	"cook": {"l": Vector3(-0.16, 1.02, -0.36), "r": Vector3(0.08, 1.10, -0.42), "el": Vector3(-1, -0.5, 0.4), "er": Vector3(1, -0.5, 0.4), "chest": Vector3(-8, 0, 0), "head": Vector3(-20, 0, 0)},
}

const FRAMES := 32

static var _books := {}      # kind -> what its copies share
static var _poses := {}      # name -> [quaternions, how far the hips are moved, bones it says something about]
static var _gaits := {}      # name -> [[quaternions, hips], ... FRAMES of them, metres a cycle]
static var _mat: ShaderMaterial
static var all: Array = []   # everybody there is
const NEAR := 230.0          # m: further off than that nobody's drawn (with something to spare)
static var _close: Array = []        # who's nearer than that
static var _asked := 0               # whom of all it was that was asked last
static var _eye := Vector3.INF

var kind := ""
var sk: Skeleton3D
var mi: MeshInstance3D
var near_mesh: Mesh
var far_mesh: Mesh
var shade: MeshInstance3D    # what its shadow is made with
var size := 1.0
var stoop := 0.0
var girth := 0.0             # how far out the arms hang (radians)
var meta: Dictionary = {}

var doing := "stand"         # a pose, or a gait
var hold := ""               # what the arms do on top of that
var sits_with := false       # (sitting down, too: somebody on a chair with a phone)
var phase := 0.0             # of the gait, in cycles
var speed := 0.0             # m/s it's walking at (how far the legs go)
var looks := 0               # the number its looks were made from
var watching: Node3D = null  # whom it looks at, if they're in front
var talk := 0.0              # seconds of talking left
var quick := 9.0             # how fast it gets from one pose to the next
var idle := true             # shifts its weight, looks about
var still := false           # not even that (asleep; ragdolls)
var asleep := false          # eyes shut, head down, whatever it's doing
var mine := false            # whoever owns it moves it (a player, a driver), not tick()
var reach: Array = [null, null]   # left, right: where in the world its hands are to be (arms are elastic round here)
var twist := 0.0             # the trunk turned on the hips (radians)
var nod := 0.0               # the head up or down (radians)

var _q: Array = []
var _hip := Vector3.ZERO
var _t := 0.0
var _blink := 0.0
var _eyes := Vector2.ZERO
var _turn := Vector2.ZERO
var _glance := Vector2.ZERO
var _next := 0.0
var _due := randf() * 0.1
var _near := false
var _seed := 0.0
var _far := false
var _rk := PackedFloat32Array([0.0, 0.0])      # how much the arms follow `reach`
var _ra: Array = [Vector3.ZERO, Vector3.ZERO]
var _long := PackedFloat32Array([1.0, 1.0])


# ------------------------------------------------------------------ making them

static func material() -> ShaderMaterial:
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/folk.gdshader")
	return _mat


static func has(k: String) -> bool:
	return _books.has(k) or ResourceLoader.exists("res://assets/folk/%s.res" % k)


static func book(k: String) -> Dictionary:
	if _books.has(k):
		return _books[k]
	var mesh: ArrayMesh = load("res://assets/folk/%s.res" % k)
	var far: ArrayMesh = mesh.get_meta("far")
	mesh.surface_set_material(0, material())
	far.surface_set_material(0, material())
	var skin := Skin.new()
	var bones: Array = mesh.get_meta("bones")
	var at: Array = []
	for i in bones.size():
		var p: Array = bones[i][2]
		at.append(Vector3(p[0], p[1], p[2]))
		skin.add_bind(i, Transform3D(Basis(), -(at[i] as Vector3)))
	var b := {"mesh": mesh, "far": far, "shade": mesh.get_meta("shade", null), "skin": skin, "at": at, "meta": mesh.get_meta("folk")}
	_books[k] = b
	return b


static func make(k: String, looks := 0) -> Node3D:
	var f: Node3D = Self.new()
	f._setup(k, looks)
	return f


func _setup(k: String, looks_: int) -> void:
	looks = looks_
	kind = k
	name = k
	var b := book(k)
	meta = b["meta"]
	size = meta.get("scale", 1.0)
	stoop = meta.get("stoop", 0.0)
	girth = float(meta.get("girth", 0.0)) * 0.3
	hold = meta.get("hold", "")
	if not POSES.has(hold):
		hold = ""
	near_mesh = b["mesh"]
	far_mesh = b["far"]
	sk = Skeleton3D.new()
	# (it asks about its modifiers every frame otherwise: there are fifteen hundred of these, and none has any)
	sk.modifier_callback_mode_process = Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_MANUAL
	sk.name = "Bones"
	var at: Array = b["at"]
	var bones: Array = b["mesh"].get_meta("bones")
	for i in at.size():
		sk.add_bone("b%d" % i)
		var up := int(bones[i][1])
		if up >= 0:
			sk.set_bone_parent(i, up)
		sk.set_bone_rest(i, Transform3D(Basis(), at[i] - (at[up] if up >= 0 else Vector3.ZERO)))
	sk.reset_bone_poses()
	add_child(sk)
	mi = MeshInstance3D.new()
	mi.name = "Body"
	mi.mesh = near_mesh
	mi.skin = b["skin"]
	mi.set_meta("no_dent", true)
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	if b["shade"] != null:
		# (a silhouette casts the shadow: nobody counts the buttons on it)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var sh := MeshInstance3D.new()
		shade = sh
		sh.name = "Shade"
		sh.mesh = b["shade"]
		sh.skin = b["skin"]
		sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		sh.set_meta("no_dent", true)
		sk.add_child(sh)
		sh.skeleton = NodePath("..")
		if not k.begins_with("mover"):
			# (a dozen dots high, by then; your friends you can always see)
			mi.visibility_range_end = 180.0
			mi.visibility_range_end_margin = 8.0
			sh.visibility_range_end = 80.0
			sh.visibility_range_end_margin = 4.0
	_seed = float(looks % 977) * 0.731
	_t = _seed * 3.0
	_next = 1.0 + fposmod(_seed, 3.0)
	dye(looks)
	_q = (pose("stand")[0] as Array).duplicate()
	_apply(1.0, true)


## Out of sight, but its shadow stays where it was (your own, when you look out of its eyes).
func seen(on: bool) -> void:
	if shade != null:
		mi.visible = on
	else:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY


func no_shadow() -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if shade != null:
		shade.free()
		shade = null


func _enter_tree() -> void:
	all.append(self)
	_come_near()


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_come_near()


func _come_near() -> void:
	if not _near:
		_near = true
		_close.append(self)


func _exit_tree() -> void:
	all.erase(self)
	_close.erase(self)
	_near = false


const SKINS := ["#F6D3BC", "#EFC0A0", "#E3AC85", "#CF9A6E", "#B57F55", "#8A5A3B", "#5E3C29"]
const HAIRS := ["#1A1210", "#2A1912", "#3A2618", "#5A3A22", "#7A4A28", "#A8602E", "#C9954A", "#E0C27A", "#8A8480"]
const CLOTHS := ["#B8505A", "#C9883A", "#3E8A5A", "#2FA39A", "#3E6FA8", "#33475E", "#7A6A9A", "#5A6472", "#D9C49A", "#F2EBDD", "#8A9A5A", "#C2417A", "#4E9BC9", "#26282D", "#E3B24A", "#9A4A35"]
const TROUSERS := ["#3B5F8A", "#2F3F57", "#4A5568", "#8A7A55", "#26282D", "#5A4A3A", "#6B7A5A", "#C9B48A"]
## whose clothes are what they are, whatever the dice say
const UNIFORM := ["ped_chef", "ped_mechanic", "ped_doctor", "mover", "mover2", "mover3", "mover4", "client", "karen"]

static func _k(from: String, to: String) -> Vector3:
	var a := Color(from).srgb_to_linear()
	var b := Color(to).srgb_to_linear()
	return Vector3(b.r / maxf(a.r, 0.004), b.g / maxf(a.g, 0.004), b.b / maxf(a.b, 0.004))


## The same person twice in a street is one too many: other clothes, other hair. 0: as made.
func dye(looks_: int) -> void:
	if looks_ == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = looks_
	var base: Dictionary = meta.get("base", {})
	if not UNIFORM.has(kind):
		if base.has("top") and rng.randf() < 0.85:
			mi.set_instance_shader_parameter("top_k", _k(base["top"], CLOTHS[rng.randi() % CLOTHS.size()]))
		if base.has("bottom") and rng.randf() < 0.8:
			mi.set_instance_shader_parameter("bottom_k", _k(base["bottom"], TROUSERS[rng.randi() % TROUSERS.size()]))
	if kind == "ped_mime":
		return
	var tone := SKINS.find(base.get("skin", ""))
	if rng.randf() < 0.65:
		tone = rng.randi() % SKINS.size()
		mi.set_instance_shader_parameter("skin_k", _k(base.get("skin", SKINS[1]), SKINS[tone]))
		var old: bool = Color(base.get("hair", "#000000")).get_luminance() > 0.55
		if not old and base.has("hair"):
			var h: int = rng.randi() % (3 if tone >= 4 else HAIRS.size())
			mi.set_instance_shader_parameter("hair_k", _k(base["hair"], HAIRS[h]))


## The crew wear their own colour.
func colour(c: Color) -> void:
	var a := Color((meta.get("base", {}) as Dictionary).get("top", "#FFFFFF")).srgb_to_linear()
	var b := c.srgb_to_linear()
	mi.set_instance_shader_parameter("top_k", Vector3(b.r / maxf(a.r, 0.004), b.g / maxf(a.g, 0.004), b.b / maxf(a.b, 0.004)))


# ------------------------------------------------------------------ poses

static func _deg(v: Vector3) -> Quaternion:
	return Quaternion.from_euler(v * (PI / 180.0))


## Bends a limb so it ends at `target`: writes the two local turns into q. `up`: the turn of
## what it hangs on, `hinge`: the axis it bends about at rest.
static func _limb(q: Array, up: Quaternion, s: Vector3, a: int, target: Vector3, pole: Vector3, hinge: Vector3) -> void:
	var j0: Vector3 = JOINT[a]
	var j1: Vector3 = JOINT[a + 1]
	var j2: Vector3 = JOINT[a + 2]
	var la := j0.distance_to(j1)
	var lb := j1.distance_to(j2)
	var d := target - s
	var l := clampf(d.length(), absf(la - lb) + 0.01, la + lb - 0.0006)
	var dir := d.normalized()
	var x := (la * la - lb * lb + l * l) / (2.0 * l)
	var h := sqrt(maxf(la * la - x * x, 0.0))
	var out := pole - dir * pole.dot(dir)
	out = out.normalized() if out.length() > 0.001 else Vector3.RIGHT
	var e := s + dir * x + out * h
	var t := s + dir * l
	var da := (e - s).normalized()
	var db := (t - e).normalized()
	# the knee and the elbow bend away from where they point
	var ax := da.cross(db)
	ax = ax.normalized() if ax.length() > 0.02 else (-out).cross(dir).normalized() * -1.0
	var ga := _frame(da, ax) * _frame((j1 - j0).normalized(), hinge).inverse()
	var gb := _frame(db, ax) * _frame((j2 - j1).normalized(), hinge).inverse()
	var qa := ga.get_rotation_quaternion()
	q[a] = up.inverse() * qa
	q[a + 1] = qa.inverse() * gb.get_rotation_quaternion()


static func _frame(d: Vector3, h: Vector3) -> Basis:
	h = (h - d * h.dot(d)).normalized()
	return Basis(d, h, d.cross(h))


static func pose(n: String) -> Array:
	if not _poses.has(n):
		_poses[n] = solve(POSES[n])
	return _poses[n]


## The bones for a pose written like those above.
static func solve(p: Dictionary) -> Array:
	var st: Dictionary = POSES["stand"]
	var q: Array = []
	for i in BONES:
		q.append(Quaternion.IDENTITY)
	var arms: String = p.get("arms", "lr")
	var hips: Vector3 = p.get("hips", Vector3.ZERO)
	q[HIPS] = _deg(p.get("hip", Vector3.ZERO))
	q[CHEST] = _deg(p.get("chest", Vector3.ZERO))
	q[HEAD] = _deg(p.get("head", Vector3.ZERO))
	var hp: Vector3 = JOINT[HIPS] + hips
	var cq: Quaternion = q[HIPS] * q[CHEST]
	var cp: Vector3 = hp + q[HIPS] * (JOINT[CHEST] - JOINT[HIPS])
	for s in [["l", "el", "hl", ARM_L], ["r", "er", "hr", ARM_R]]:
		var a: int = s[3]
		_limb(q, cq, cp + cq * (JOINT[a] - JOINT[CHEST]), a, p.get(s[0], st[s[0]]), p.get(s[1], st[s[1]]), Vector3.RIGHT)
		q[a + 2] = _deg(p.get(s[2], Vector3.ZERO))
	for s in [["fl", "kl", LEG_L, -1.0], ["fr", "kr", LEG_R, 1.0]]:
		var a: int = s[2]
		var foot: Vector3 = p.get(s[0], Vector3(0.1 * s[3], 0.085, 0.012))
		_limb(q, q[HIPS], hp + q[HIPS] * (JOINT[a] - JOINT[HIPS]), a, foot, p.get(s[1], Vector3(0.12 * s[3], 0, -1)), Vector3.LEFT)
		# the sole stays flat
		q[a + 2] = (q[HIPS] * q[a] * q[a + 1]).inverse() * _deg(p.get("toes", Vector3(0, -7.0 * s[3], 0)))
	return [q, hips, arms if p.has("arms") else ""]


## Legs and arms of somebody walking: `reach` degrees each way, `bend` of the knee when it
## swings through, `arm` degrees of the arms, `elbow` bent, `lean` forwards.
const GAITS := {
	"walk": [25.0, 52.0, 22.0, 16.0, 2.0], "stroll": [19.0, 42.0, 13.0, 12.0, 0.0], "old": [12.0, 26.0, 8.0, 18.0, 9.0],
	"limp": [15.0, 30.0, 9.0, 34.0, 15.0], "run": [38.0, 88.0, 42.0, 92.0, 9.0], "flee": [42.0, 98.0, 20.0, 60.0, 12.0], "march": [27.0, 48.0, 30.0, 8.0, -2.0],
	"crawl": [], "tread": [], "frog": []}      # (these three in the water: _stroke)

static func gait_book(n: String) -> Array:
	if _gaits.has(n):
		return _gaits[n]
	if SWIMS.has(n):
		var strokes: Array = []
		for f in FRAMES:
			strokes.append(solve(_stroke(n, TAU * f / FRAMES)))
		_gaits[n] = [strokes, SWIMS[n]]
		return _gaits[n]
	var g: Array = GAITS[n]
	var reach: float = deg_to_rad(g[0])
	var run := n == "run" or n == "flee"
	var frames: Array = []
	for f in FRAMES:
		var ph := TAU * f / FRAMES
		var q: Array = []
		for i in BONES:
			q.append(Quaternion.IDENTITY)
		var c := cos(ph)
		q[HIPS] = Quaternion.from_euler(Vector3(-deg_to_rad(g[4]) * 0.4, deg_to_rad(5.0 if not run else 8.0) * c, deg_to_rad(2.6) * sin(ph)))
		q[CHEST] = Quaternion.from_euler(Vector3(-deg_to_rad(g[4]) * 0.6, -deg_to_rad(9.0 if not run else 15.0) * c, -deg_to_rad(3.4) * sin(ph)))
		q[HEAD] = Quaternion.from_euler(Vector3(deg_to_rad(g[4]) * 0.7, deg_to_rad(4.0 if not run else 7.0) * c, deg_to_rad(0.8) * sin(ph)))
		for s in [[LEG_R, 0.0, ARM_L, 1.0], [LEG_L, PI, ARM_R, -1.0]]:
			var a: float = fposmod(ph + s[1], TAU)          # 0: this heel comes down, PI: this toe leaves
			var th := reach * (cos(a) + (0.16 if not run else 0.22))
			var kn := deg_to_rad(5.0)
			if n == "limp" and s[0] == LEG_L:
				th *= 0.45              # (the bad leg: it's hardly put down)
				kn += deg_to_rad(14.0)
			if a > PI * 0.86:                           # swinging through
				var u := (a - PI * 0.86) / (TAU - PI * 0.86)
				kn += deg_to_rad(g[1]) * pow(sin(PI * pow(u, 0.82)), 1.4)
			else:                                       # taking the weight
				var u := a / (PI * 0.86)
				kn += deg_to_rad(11.0 if not run else 26.0) * pow(sin(PI * u), 2.0) * (1.0 - 0.4 * u)
			q[s[0]] = Quaternion.from_euler(Vector3(th, 0, 0.0))
			q[s[0] + 1] = Quaternion.from_euler(Vector3(-kn, 0, 0))
			# the foot: toes up as the heel lands, flat, then it rolls off
			var flat := -(th - kn)
			var ft := flat
			if a < PI * 0.22:
				ft = flat + deg_to_rad(17.0) * (1.0 - a / (PI * 0.22))
			elif a > PI * 0.72 and a < PI * 1.15:
				ft = flat - deg_to_rad(38.0 if not run else 50.0) * smoothstep(PI * 0.72, PI * 1.02, a)
			elif a >= PI * 1.15:
				ft = lerpf(flat - deg_to_rad(38.0), flat + deg_to_rad(17.0), smoothstep(PI * 1.15, PI * 1.75, a))
			q[s[0] + 2] = Quaternion.from_euler(Vector3(ft, -0.12 * (1.0 if s[0] == LEG_R else -1.0), 0))
			# the arm of the other side goes with it
			var sw: float = deg_to_rad(g[2]) * c * s[3]
			var inw: float = (0.13 if not run else 0.04) * (1.0 if s[2] == ARM_L else -1.0)
			q[s[2]] = Quaternion.from_euler(Vector3(sw - 0.05, 0, inw))
			q[s[2] + 1] = Quaternion.from_euler(Vector3(deg_to_rad(g[3]) + maxf(0.0, sw) * 0.7, 0, inw * 0.5))
		frames.append([q, Vector3.ZERO])
	# the hips ride at whatever height keeps a foot on the ground
	var hs := PackedFloat32Array()
	for f in FRAMES:
		var low := 9.0
		for l in [LEG_L, LEG_R]:
			for tip in [Vector3(0, -0.085, 0.06), Vector3(0, -0.085, -0.10), Vector3(0, -0.07, -0.17)]:
				low = minf(low, _reach(frames[f][0], l, tip).y)
		hs.append(-low)
	for f in FRAMES:      # (and doesn't jump from one foot to the other)
		var h := (hs[(f + FRAMES - 1) % FRAMES] + hs[f] * 2.0 + hs[(f + 1) % FRAMES]) * 0.25
		if run:           # off the ground between the steps
			h += 0.05 * absf(sin(TAU * f / FRAMES - 0.35))
		frames[f][1] = Vector3(0.012 * sin(TAU * f / FRAMES), h, 0)
	# how far one goes in a cycle: twice what a foot travels while it's down
	var z0: float = _reach(frames[1][0], LEG_R, Vector3(0, -0.085, 0)).z
	var z1: float = _reach(frames[int(FRAMES * 0.43)][0], LEG_R, Vector3(0, -0.085, 0)).z
	var way := (z1 - z0) / 0.40 * (1.0 if not run else 1.25)
	_gaits[n] = [frames, way]
	return _gaits[n]


const SWIMS := {"crawl": 2.3, "tread": 1.0, "frog": 2.1}      # (metres a stroke)

## Somebody swimming, `a` of the way round a stroke (rad), as if they stood upright: what's overhead here is ahead of them
## once they lie in the water, and what's in front is below. Written like POSES.
static func _stroke(n: String, a: float) -> Dictionary:
	var out := {}
	for s in [["l", "el", "fl", "kl", -1.0, 0.0], ["r", "er", "fr", "kr", 1.0, PI]]:
		var x: float = s[4]
		var b: float = a + s[5]
		var hand: Vector3
		var elbow: Vector3
		var foot: Vector3
		var knee := Vector3(0.12 * x, 0, -1)
		match n:
			"crawl":
				# over the top, in ahead, down and back past the hip
				var pull := sin(b) > 0.0
				hand = Vector3(x * (0.17 - 0.10 * maxf(0.0, sin(b))) + x * 0.12 * maxf(0.0, -sin(b)), 1.20 + 0.45 * cos(b), -(0.40 if pull else 0.26) * sin(b) - 0.04)
				elbow = Vector3(x, 0.2, -0.3) if pull else Vector3(x * 0.8, 0.3, 1)
				foot = Vector3(x * 0.09, 0.10, 0.15 * sin(a * 3.0 + s[5]))
			"tread":
				hand = Vector3(x * (0.40 + 0.11 * sin(a * 2.0)), 1.10 + 0.03 * cos(a * 2.0), -0.27 + 0.07 * cos(a * 2.0))
				elbow = Vector3(x, -0.8, 0.5)
				foot = Vector3(x * (0.15 + 0.09 * cos(b)), 0.24 + 0.09 * sin(b), -0.06 + 0.16 * sin(b))
				knee = Vector3(0.5 * x, 0, -1)
			_:
				# glide; pull; gather; kick
				var u := a / TAU
				hand = _between(u, [[0.0, Vector3(0.05, 1.62, -0.10)], [0.28, Vector3(0.06, 1.63, -0.10)], [0.50, Vector3(0.47, 1.28, -0.14)], [0.66, Vector3(0.13, 1.06, -0.27)], [0.84, Vector3(0.05, 1.42, -0.24)], [1.0, Vector3(0.05, 1.62, -0.10)]])
				foot = _between(u, [[0.0, Vector3(0.07, 0.10, 0.02)], [0.48, Vector3(0.07, 0.11, 0.03)], [0.70, Vector3(0.17, 0.46, 0.10)], [0.82, Vector3(0.38, 0.30, 0.04)], [1.0, Vector3(0.07, 0.10, 0.02)]])
				hand.x *= x
				foot.x *= x
				elbow = Vector3(x, 0.1, -0.2)
				knee = Vector3(0.9 * x, 0, -0.7)
		out[s[0]] = hand
		out[s[1]] = elbow
		out[s[2]] = foot
		out[s[3]] = knee
	match n:
		"crawl":
			out["chest"] = Vector3(7, 16.0 * sin(a), 0)
			out["head"] = Vector3(46, 0, 0)
			out["toes"] = Vector3(-62, 0, 0)
		"tread":
			out["chest"] = Vector3(-4, 0, 0)
			out["toes"] = Vector3(-24, 0, 0)
		_:
			out["head"] = Vector3(40, 0, 0)
			out["toes"] = Vector3(-50, 0, 0)
	return out


static func _between(u: float, keys: Array) -> Vector3:
	for i in range(1, keys.size()):
		if u <= float(keys[i][0]):
			return (keys[i - 1][1] as Vector3).lerp(keys[i][1], smoothstep(float(keys[i - 1][0]), float(keys[i][0]), u))
	return keys[-1][1]


## Where a point on the foot of leg `l` is.
static func _reach(q: Array, l: int, tip: Vector3) -> Vector3:
	var a: Quaternion = q[HIPS]
	var p: Vector3 = JOINT[HIPS] + a * (JOINT[l] - JOINT[HIPS])
	a = a * (q[l] as Quaternion)
	p += a * (JOINT[l + 1] - JOINT[l])
	a = a * (q[l + 1] as Quaternion)
	p += a * (JOINT[l + 2] - JOINT[l + 1])
	a = a * (q[l + 2] as Quaternion)
	return p + a * tip


## Metres one cycle of its walk covers (two steps).
static func stride(n: String) -> float:
	return gait_book(n)[1]


# ------------------------------------------------------------------ what they do

func act(n: String) -> void:
	doing = n


## Walking, having come `dist` metres in all: the feet don't slide.
func walk(n: String, dist: float) -> void:
	doing = n
	phase = dist / (stride(n) * size)


## Talking for `secs` seconds (the bubble is voice.gd's business).
func speak(secs: float) -> void:
	talk = maxf(talk, secs)


var _punch := 0.0

## Turns the head this far (radians, + is left), whatever else is going on.
func glance(yaw: float) -> void:
	_glance = Vector2(yaw / 0.8, 0.0)
	_next = 2.0


## Throws a punch (on top of whatever else it's doing).
func swing() -> void:
	_punch = 0.42


var _gape := 0.0

## A mouth that stays open for a while.
func open_wide(secs: float) -> void:
	_gape = secs
	sk.set_bone_pose_scale(MOUTH, Vector3.ONE)
	sk.set_bone_pose_position(MOUTH, sk.get_bone_rest(MOUTH).origin)


## One of `from` (name -> how likely).
static func pick(from: Dictionary, rng: RandomNumberGenerator) -> String:
	var sum := 0.0
	for k in from:
		sum += float(from[k])
	var x := rng.randf() * sum
	for k in from:
		x -= float(from[k])
		if x <= 0.0:
			return k
	return from.keys()[0]


## Sits it in a seat: `eyes` is where its eyes go, `k` how big it is.
func seat_at(eyes: Vector3, p: String, k: float) -> void:
	hold = ""
	act(p)
	_apply(1.0, true)
	k /= maxf(size, 0.9)
	transform = Transform3D(Basis.from_scale(Vector3.ONE * k), eyes - eyes_in(p) * k * size)


## No head (your own, seen through its eyes).
func headless() -> void:
	sk.set_bone_pose_scale(HEAD, Vector3.ONE * 0.001)
	_bare = true

var _bare := false


## Where the eyes are in a pose (metres, somebody 1.76 m tall).
static func eyes_in(n: String) -> Vector3:
	var p := pose(n)
	var q: Quaternion = p[0][HIPS]
	var at: Vector3 = JOINT[HIPS] + p[1]
	at += q * (JOINT[CHEST] - JOINT[HIPS])
	q *= p[0][CHEST]
	at += q * (JOINT[HEAD] - JOINT[CHEST])
	q *= p[0][HEAD]
	return at + q * (JOINT[LOOK] - JOINT[HEAD])


## ...and where the hips are.
static func hips_in(n: String) -> Vector3:
	return JOINT[HIPS] + pose(n)[1]


## Moves everybody. `eye`: where the camera is, `look`: which way it looks. (Whoever's behind it, and not so
## near that their shadow falls into the picture, only moves now and then.)
static func tick(delta: float, eye: Vector3, look := Vector3.ZERO) -> void:
	# (who's near is asked a few at a time, unless one's suddenly somewhere else)
	var n := all.size()
	var some := n if eye.distance_squared_to(_eye) > 225.0 else mini(n / 45 + 2, n)
	_eye = eye
	for k in some:
		_asked = _asked + 1 if _asked + 1 < n else 0
		var f: Node3D = all[_asked]
		if f.mine or not f.is_visible_in_tree() or f.global_position.distance_squared_to(eye) > NEAR * NEAR:
			f._near = false
		else:
			f._come_near()
	var i := 0
	while i < _close.size():
		var f: Node3D = _close[i]
		if not f._near or f.mine or not f.is_visible_in_tree():
			# (hidden: it says so itself when it's seen again)
			_close[i] = _close[-1]
			_close.pop_back()
			f._near = false
			continue
		i += 1
		f._due += delta
		var off: Vector3 = f.global_position - eye
		var d2 := off.length_squared()
		# seconds from one step to the next
		var need := 0.0 if d2 < 200.0 else 0.0125 if d2 < 400.0 else 0.03 if d2 < 1600.0 else 0.062 if d2 < 4900.0 else 0.125
		if f._due < need:
			continue
		if d2 > 80.0 and f._due < 0.19 and off.dot(look) < 0.42 * sqrt(d2) and look != Vector3.ZERO:
			continue
		f._step(f._due, d2)
		f._due = 0.0


func _step(delta: float, d2: float) -> void:
	if far_mesh != null:
		var far := d2 > (900.0 if _far else 1100.0)
		if far != _far:
			_far = far
			mi.mesh = far_mesh if far else near_mesh
	if still:
		return
	_t += delta
	_apply(delta, false, d2)


func _apply(delta: float, now: bool, d2: float = 0.0) -> void:
	var to: Array
	var hip: Vector3
	var going := GAITS.has(doing)
	if going:
		var g := gait_book(doing)
		var x := fposmod(phase, 1.0) * FRAMES
		var fr: Array = g[0][int(x) % FRAMES]
		to = fr[0]
		hip = fr[1]
	else:
		var p := pose(doing)
		to = p[0]
		hip = p[1]
	var k := 1.0 if now else 1.0 - exp(-delta * (22.0 if going else quick))
	_hip = _hip.lerp(hip * size, k)
	sk.set_bone_pose_position(HIPS, sk.get_bone_rest(HIPS).origin + _hip)
	# what the hands are holding comes on top, but not over a pose that uses them
	var over: Array = []
	var arms := ""
	if hold != "" and (going or doing == "stand" or doing == "lean" or sits_with and doing == "sit"):
		over = pose(hold)
		arms = over[2]
	if _punch > 0.0:
		# back, out, and home again
		_punch -= delta
		var p := pose("punch" if _punch < 0.30 else "guard")
		var kp := 1.0 - exp(-delta * 26.0)
		for i in [CHEST, HEAD, ARM_L, FORE_L, HAND_L, ARM_R, FORE_R, HAND_R]:
			_q[i] = (_q[i] as Quaternion).slerp(p[0][i], kp)
			sk.set_bone_pose_rotation(i, _q[i])
		for i in [HIPS, LEG_L, SHIN_L, FOOT_L, LEG_R, SHIN_R, FOOT_R]:
			_q[i] = (_q[i] as Quaternion).slerp(to[i], k)
			sk.set_bone_pose_rotation(i, _q[i])
		_face(delta, going)
		return
	var breath := sin(_t * 1.7 + _seed) * 0.012
	var hang := girth if going or doing == "stand" else 0.0
	for i in BONES:
		if i == LIDS or i == LOOK or i == MOUTH:
			continue
		var t: Quaternion = to[i]
		if arms != "" and i >= ARM_L and i <= HAND_R:
			if (i <= HAND_L and arms.contains("l")) or (i >= ARM_R and arms.contains("r")):
				t = over[0][i]
			elif i == ARM_L:
				t = Quaternion(Vector3.BACK, -hang) * t
			elif i == ARM_R:
				t = Quaternion(Vector3.BACK, hang) * t
		elif i == ARM_L and hang != 0.0:
			t = Quaternion(Vector3.BACK, -hang) * t
		elif i == ARM_R and hang != 0.0:
			t = Quaternion(Vector3.BACK, hang) * t
		elif i == CHEST:
			t = Quaternion(Vector3.UP, twist) * t * Quaternion(Vector3.RIGHT, breath - stoop)
		elif i == HEAD:
			if arms != "":
				t = t * (over[0][HEAD] as Quaternion)
			t = Quaternion(Vector3.UP, _turn.x) * t * Quaternion(Vector3.RIGHT, _turn.y + nod - breath + stoop * 0.8)
		var c: Quaternion = (_q[i] as Quaternion).slerp(t, k)
		_q[i] = c
		sk.set_bone_pose_rotation(i, c)
	if _rk[0] > 0.0 or _rk[1] > 0.0 or reach[0] != null or reach[1] != null:
		_arms(delta)
	if (now or d2 < 900.0) and not _bare:
		_face(delta, going)


const ARM_LONG := 0.4725     # shoulder to wrist
const PALM := 0.075          # wrist to the middle of the hand

## The hands go where `reach` says. If that's further than the arms are long, the arms are longer.
func _arms(delta: float) -> void:
	var inv := global_transform.affine_inverse()
	var up: Quaternion = (_q[HIPS] as Quaternion) * (_q[CHEST] as Quaternion)
	var cp: Vector3 = JOINT[HIPS] + _hip / size + (_q[HIPS] as Quaternion) * (JOINT[CHEST] - JOINT[HIPS])
	for i in 2:
		var a := ARM_L if i == 0 else ARM_R
		if reach[i] != null:
			var to: Vector3 = inv * (reach[i] as Vector3) / size
			_ra[i] = to if _rk[i] <= 0.0 else (_ra[i] as Vector3).lerp(to, 1.0 - exp(-delta * 40.0))
		_rk[i] = move_toward(_rk[i], 1.0 if reach[i] != null else 0.0, delta * 7.0)
		var k := smoothstep(0.0, 1.0, _rk[i])
		var x := 1.0
		if k > 0.0:
			var side := -1.0 if i == 0 else 1.0
			var s: Vector3 = cp + up * (JOINT[a] - JOINT[CHEST])
			var pole := Vector3(side * 0.7, -1.0, 0.25)
			var d: Vector3 = _ra[i] - s
			var l := maxf(d.length() - PALM, 0.05)
			var wrist: Vector3 = s + d.normalized() * l
			var q := _ik
			_limb(q, up, s, a, wrist, pole, Vector3.RIGHT)
			if l < ARM_LONG:
				# (the hand goes on where the forearm points: once more, with that)
				var fore: Quaternion = up * (q[a] as Quaternion) * (q[a + 1] as Quaternion)
				wrist = _ra[i] - (fore * (JOINT[a + 2] - JOINT[a + 1])).normalized() * PALM
				_limb(q, up, s, a, wrist, pole, Vector3.RIGHT)
			else:
				var j: Vector3 = JOINT[a + 2] - JOINT[a]
				x = lerpf(1.0, sqrt(maxf(l * l - j.x * j.x - j.z * j.z, 0.01)) / absf(j.y), k)
				var js := Vector3(j.x, j.y * x, j.z).normalized()
				q[a] = (q[a] as Quaternion) * Quaternion(js, j.normalized())
				q[a + 1] = Quaternion.IDENTITY
			sk.set_bone_pose_rotation(a, (_q[a] as Quaternion).slerp(q[a], k))
			sk.set_bone_pose_rotation(a + 1, (_q[a + 1] as Quaternion).slerp(q[a + 1], k))
			if x > 1.0:
				sk.set_bone_pose_rotation(a + 2, Quaternion.IDENTITY)
		if x != _long[i]:
			_long[i] = x
			sk.set_bone_pose_scale(a, Vector3(1.0, x, 1.0))
			sk.set_bone_pose_scale(a + 2, Vector3(1.0, 1.0 / x, 1.0))

static var _ik: Array = range(18).map(func(_i): return Quaternion.IDENTITY)


## Eyes, lids, mouth: only when you're near enough to see them.
func _face(delta: float, going: bool) -> void:
	_next -= delta
	if _next <= 0.0:
		_next = randf_range(1.4, 4.5)
		_glance = Vector2(randf_range(-0.5, 0.5), randf_range(-0.12, 0.1)) if idle and not going else Vector2(randf_range(-0.16, 0.16), randf_range(-0.08, 0.05))
		if randf() < 0.75:
			_blink = 0.16
	var want := _glance
	if is_instance_valid(watching):
		var l := global_transform.affine_inverse() * watching.global_position
		var e := Vector3(l.x, l.y + 1.45 - 1.5 * size, l.z)
		if e.length() < 7.0 / maxf(size, 0.5):
			var yaw := atan2(-e.x, -e.z)
			if absf(yaw) < 1.35:
				want = Vector2(clampf(yaw, -1.0, 1.0), clampf(atan2(e.y, Vector2(e.x, e.z).length()), -0.5, 0.4))
	_turn = _turn.lerp(want * 0.8, 1.0 - exp(-delta * 5.0))
	_eyes = _eyes.lerp((want - _turn) * 1.0, 1.0 - exp(-delta * 16.0))
	sk.set_bone_pose_position(LOOK, sk.get_bone_rest(LOOK).origin + Vector3(-clampf(_eyes.x, -0.5, 0.5) * 0.026, clampf(_eyes.y, -0.4, 0.4) * 0.022, 0.0) * size)
	_blink -= delta
	var shut := 1.0 if _blink > 0.0 else 0.0
	if doing == "sleep" or still or asleep:
		shut = 1.0
	sk.set_bone_pose_rotation(LIDS, Quaternion(Vector3.RIGHT, -1.25 * shut))
	talk = maxf(0.0, talk - delta)
	var open := 0.0
	if talk > 0.0:
		open = 0.25 + 0.75 * absf(sin(_t * 13.0) * sin(_t * 7.3 + 1.0))
	elif doing == "scared" or doing == "flail" or doing == "flee" or doing == "shock" or doing == "shock1" or _gape > 0.0:
		open = 1.0
	_gape = maxf(0.0, _gape - delta)
	sk.set_bone_pose_scale(MOUTH, Vector3(1.0, maxf(open, 0.02), 1.0))
	sk.set_bone_pose_position(MOUTH, sk.get_bone_rest(MOUTH).origin + Vector3(0, 0, 0.0 if open > 0.03 else 0.02) * size)
