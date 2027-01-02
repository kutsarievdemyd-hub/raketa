## Where jobs begin and end that isn't a house, a quay or a station: the farms, the lighthouse, the villas...
## Each of them: what it's called, the middle of the bay the things go in, which way that lies (its rows run
## away from the truck), and where the truck waits and how it stands. Found and checked with PIVOT_LOOK=sites
## (autotest.gd): seven metres by nine of open ground, and room for the truck.
extends RefCounted

const LIST := {
	# the country
	"farm1": ["Backache Farm", Vector3(-764.0, 5.91, -28.0), 1.16, Vector3(-756.1, 5.90, -24.5), -3.07],
	"farm2": ["Stiff Neck Dairy", Vector3(-852.0, 5.83, 480.0), 0.00, Vector3(-852.0, 5.83, 492.0), -3.14],
	"farm3": ["Sore Thumb Orchard", Vector3(-676.0, 4.10, 388.0), 0.70, Vector3(-669.5, 4.10, 395.7), -1.45],
	"diner": ["the roadside diner", Vector3(-448.0, 0.60, 329.0), -1.18, Vector3(-456.3, 0.98, 332.4), 1.57],
	"sawmill": ["the sawmill", Vector3(-1015.0, 9.06, -157.0), 0.01, Vector3(-1014.8, 8.72, -139.2), -1.49],
	"camp": ["the camp site", Vector3(-1046.0, 3.67, 66.0), 1.96, Vector3(-1036.8, 3.67, 62.2), 0.00],
	"pier": ["the lake", Vector3(-1084.0, 3.67, 72.0), 1.18, Vector3(-1075.7, 4.16, 75.4), -1.57],
	"scrap": ["the scrapyard", Vector3(-501.0, 1.86, -118.0), 3.14, Vector3(-501.0, 1.86, -127.0), 0.00],
	"couch": ["the Giant Couch", Vector3(-914.0, 5.15, -250.0), -2.40, Vector3(-920.4, 5.15, -256.4), 0.79],
	"quarry": ["the quarry", Vector3(-1326.0, 2.00, 38.0), -0.79, Vector3(-1332.4, 2.00, 44.4), 1.57],
	# the city, and the hills behind it
	"quayside": ["Pier 9", Vector3(41.0, 0.00, 341.0), 3.14, Vector3(41.0, 0.00, 332.4), -1.57],
	"forecourt": ["the station", Vector3(234.0, 0.00, 113.0), -1.91, Vector3(221.1, 0.00, 108.4), 0.00],
	"arrivals": ["the airport", Vector3(-194.0, 0.00, 102.0), 1.57, Vector3(-175.0, 0.00, 102.0), -1.57],
	"eastend": ["the east end", Vector3(252.0, 0.00, -64.0), -0.72, Vector3(245.6, 0.00, -56.8), -1.57],
	"police": ["the police station", Vector3(-176.0, 0.00, 148.0), 1.57, Vector3(-169.1, 0.00, 151.4), -3.14],
	"depot": ["the depot", Vector3(-178.0, 0.00, 201.0), 0.81, Vector3(-169.1, 0.00, 209.5), -3.14],
	"beach": ["the Pier Pressure", Vector3(150.0, 0.00, -130.0), -0.45, Vector3(146.0, 0.00, -121.8), 1.57],
	"yacht": ["the Yacht Sea Club", Vector3(304.0, 0.00, 139.0), -1.11, Vector3(285.1, 0.00, 148.3), 0.0],
	"ship": ["the Ever Given Up", Vector3(650.0, 0.00, 210.0), 2.33, Vector3(672.0, 0.00, 189.1), -1.57],
	"plots": ["the allotments", Vector3(311.0, 0.00, 208.0), -2.43, Vector3(304.6, 0.14, 200.6), 1.58],
	"market": ["the flea market", Vector3(313.0, 0.00, 16.0), -2.39, Vector3(306.6, 0.15, 9.2), 1.58],
	"cinema": ["the drive-in", Vector3(-186.0, 0.00, 260.0), 1.98, Vector3(-169.1, 0.00, 252.7), -3.14],
	"mount": ["Mount Returnmore", Vector3(828.0, 0.00, 42.0), -1.57, Vector3(799.0, 0.00, 42.0), 1.57],
	"golf": ["the Crusty Country Club", Vector3(538.0, 2.72, 321.0), 2.75, Vector3(542.6, 2.36, 309.9), -0.79],
	"tudor": ["Wonky Manor", Vector3(442.0, 8.85, 220.0), 0.81, Vector3(450.6, 9.68, 228.2), 1.28],
	"glass": ["the Glass House", Vector3(420.9, 19.11, 272.2), 0.07, Vector3(429.2, 19.89, 275.6), 2.36],
	"castle": ["Faulty Towers", Vector3(410.0, 22.88, 324.0), 2.46, Vector3(410.9, 22.55, 314.2), 0.76],
	"glass2": ["Open Plan", Vector3(442.0, 21.95, 338.0), -3.09, Vector3(428.6, 22.86, 324.6), 1.50],
	"haul": ["the house on the lorry", Vector3(426.9, 4.46, 387.7), -0.74, Vector3(426.4, 3.40, 403.3), -2.27],
	"frame": ["Coming Soon", Vector3(456.0, 5.20, 448.0), 2.89, Vector3(452.6, 6.26, 439.7), 0.00],
	"tudor2": ["Crooked Acre", Vector3(644.0, 25.23, 444.0), 0.29, Vector3(661.7, 24.48, 452.0), 1.78],
	"glass3": ["Full Disclosure", Vector3(734.0, 29.61, 376.0), -1.02, Vector3(734.0, 29.61, 385.0), -3.14],
	# the other islands
	"light": ["the lighthouse", Vector3(316.0, 4.60, 710.0), -2.36, Vector3(309.6, 4.60, 703.6), -3.14],
	"covequay": ["the Cove's quay", Vector3(30.0, 0.00, 776.0), 0.75, Vector3(36.4, 0.00, 782.9), 1.57],
	"row": ["Barnacle Row", Vector3(-40.0, 0.00, 780.0), 1.27, Vector3(-31.5, 0.00, 789.1), -1.57],
	"kipper": ["The Kipper's Rest", Vector3(-54.0, 0.00, 932.0), 3.14, Vector3(-54.0, 0.00, 923.0), 0.00],
	"wreck": ["The Uninsured", Vector3(8.0, 0.70, 1094.0), 1.96, Vector3(16.3, 0.70, 1090.6), 1.57],
	"stools": ["Stoolhenge", Vector3(-162.0, 25.96, 850.0), 1.19, Vector3(-155.2, 25.86, 852.7), -0.43],
	"horn": ["the foghorn", Vector3(122.0, 17.70, 1044.0), -0.91, Vector3(115.0, 17.70, 1049.5), 1.35],
	"airstrip": ["Palm Isle's airstrip", Vector3(-214.0, 0.00, -698.0), 1.11, Vector3(-207.1, 0.00, -694.6), -3.14],
	"resort": ["The All Exclusive", Vector3(-122.0, 0.00, -798.0), -1.95, Vector3(-136.9, 0.00, -804.0), 0.00],
	"lookout": ["the lookout", Vector3(-537.0, 20.32, -696.0), -0.39, Vector3(-540.4, 19.41, -687.7), 2.36],
	"square": ["Chillblaine square", Vector3(738.0, 0.00, -564.0), 3.14, Vector3(738.0, 0.01, -572.9), -1.57],
	"lift": ["the ski lift", Vector3(790.0, 0.00, -611.0), -1.57, Vector3(773.1, 0.01, -616.0), 0.00],
	"igloo": ["the igloos", Vector3(934.0, 4.00, -666.0), 0.00, Vector3(934.0, 4.00, -637.0), -3.14],
	"summit": ["the summit", Vector3(852.0, 128.01, -934.0), 0.79, Vector3(858.4, 128.01, -927.6), 2.36],
	"lava": ["LAVALAND", Vector3(742.0, 0.00, 662.0), 3.14, Vector3(742.0, 0.09, 646.5), -1.57],
	# by the islands' stations
	"palmstop": ["Palm Point", Vector3(-104.0, 0.0, -695.0), -1.57, Vector3(-120.0, 0.0, -695.0), 0.0],
	"snowstop": ["Numb Toe Halt", Vector3(704.0, 0.0, -532.0), 3.14, Vector3(704.0, 0.0, -546.0), 0.0],
	"lavastop": ["Hot Foot Station", Vector3(767.0, 0.27, 638.0), 3.14, Vector3(767.0, 0.0, 648.0), 0.0],
	"covestop": ["the Cove station", Vector3(225.0, 0.0, 862.0), 3.14, Vector3(225.0, 0.0, 850.0), 0.0],
	"haunt": ["the haunted house", Vector3(708.0, 0.00, 704.0), 3.13, Vector3(734.8, 0.00, 692.9), -0.79],
}
## What's marked of it: across it, and away from the truck.
const LAY := [-3.3, 3.3, -1.6, 3.7]


## A place as the ports and stations are told (islands.gd): {"name", "cargo", "away", "lay", "spawn", "face", "yaw",
## "truck", "truck_yaw"}. Nothing, if there's no such place.
static func hub(v: String) -> Dictionary:
	if not LIST.has(v):
		return {}
	var e: Array = LIST[v]
	var away := Basis(Vector3.UP, float(e[2])) * Vector3.FORWARD
	return {"name": e[0], "cargo": e[1], "away": away, "lay": LAY, "face": away, "spawn": (e[1] as Vector3) - away * 3.3,
		"yaw": float(e[2]), "truck": e[3], "truck_yaw": float(e[4])}
