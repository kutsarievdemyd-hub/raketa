## Achievements: little trophies for doing things right, and for doing them very wrong.
## Unlocked ones are kept in the career save. Each player unlocks their own
## (the results of an online job count for everyone who was there).
## The ids are kept stable so they can be mapped 1:1 to Steam achievements later.
extends RefCounted

const Career = preload("res://scripts/career.gd")
const Jobs = preload("res://scripts/jobs.gd")

## id -> [title, how to get it]
const LIST := {
	"hired": ["You're Hired!", "Finish your first job."],
	"banana": ["Banana Victim", "Slip on a banana."],
	"flip": ["Insurance Fraud", "Tip the truck over."],
	"modern_art": ["Modern Art", "Break something. Call it art."],
	"public_enemy": ["Public Enemy", "Get a bill from the city."],
	"fired": ["Fired.", "Get fired by a client."],
	"five_star": ["Grandma's Favourite", "Finish a job with 5 stars."],
	"not_a_scratch": ["Not A Scratch", "Deliver everything in 95%+ condition."],
	"speed": ["Speed Demon", "Finish a job in under half the time."],
	"night_owl": ["Night Owl", "Finish a night job."],
	"regular": ["Regular Customer", "Finish 10 jobs."],
	"higgins_out": ["She Finally Moved Out", "Move Mrs. Higgins out of Apt \"9\"."],
	"star_collector": ["Star Collector", "Collect 100 stars."],
	"small_business": ["Small Business Owner", "Have $10,000 in the bank."],
	"career_mover": ["Career Mover", "Earn stars on all one hundred jobs."],
	"post_round": ["The Knack", "Finish a job with three stops or more."],
	"ghosts": ["Who You Gonna Call? Movers.", "Deliver haunted cargo. All of it."],
	"swan": ["Swan Lake", "Deliver melting ice with more than 80% of it left."],
	"hot_stuff": ["Finders, Keepers, Movers", "Deliver stolen goods. The police were busy."],
	"world_tour": ["Seen The World", "Finish a job in town, in the hills, in the country and on the islands."],
	"sea_legs": ["Sea Legs", "Deliver a job by boat."],
	"all_aboard": ["All Aboard", "Deliver a job by train."],
	"frequent_flyer": ["Frequent Flyer", "Deliver a job by plane."],
	"glug": ["Glug Glug", "Drive something into the sea."],
	"window_shopping": ["Window Shopping", "Drive into a shop. Through the front."],
	"grand_theft": ["Grand Theft Moving", "Take somebody's car in free roam."],
	"busted": ["Busted", "Get arrested. Smile for the camera."],
	"getaway": ["Moved On", "Shake off the police with three stars or more."],
	"holy_cow": ["Holy Cow", "Send a cow flying. She's fine. She's furious."],
	"goose_chase": ["Wild Goose Chase", "Get pecked by a goose."],
	"extra_seating": ["Extra Seating", "Bolt a couch to the roof of a car."],
	"overqualified": ["Overqualified", "Reach level 10 in anything at all."],
	"sorry_granny": ["Sorry, Granny", "Beat Granny's lap at the kart track."],
	"drive_through": ["Drive-Through Cinema", "Drive through the screen of the drive-in. It was a good film, too."],
	"deep_end": ["Off The Deep End", "Deliver a vehicle to the municipal pool."],
	"granny_claps": ["Even Granny Clapped", "Get five points or more from Granny for a dive."],
}


static func has(id: String) -> bool:
	Career._load()
	return Career.data.get("ach", {}).has(id)


static func count() -> int:
	Career._load()
	return Career.data.get("ach", {}).size()


## Unlocks an achievement; true if it is new (then a toast pops up).
static func unlock(id: String) -> bool:
	if not LIST.has(id) or has(id):
		return false
	if not Career.data.has("ach"):
		Career.data["ach"] = {}
	Career.data["ach"][id] = int(Time.get_unix_time_from_system())
	Career.save()
	var net = Engine.get_main_loop().root.get_node_or_null("Net")
	if net != null:
		net.achievement_toast(LIST[id][0], LIST[id][1])
	return true


## Everything a finished job can unlock, read from the results the host sends everyone.
static func from_results(r: Dictionary, job: Dictionary) -> void:
	var won: bool = bool(r.get("won", false))
	if r.get("flips", 0) > 0:
		unlock("flip")
	if r.get("sunk", 0) > 0:
		unlock("glug")
	if r.get("broke", false):
		unlock("modern_art")
	if r.has("city_bill"):
		unlock("public_enemy")
	if not won:
		unlock("fired")
		return
	unlock("hired")
	match String(job.get("transport", "")):
		"ship":
			unlock("sea_legs")
		"train":
			unlock("all_aboard")
		"plane":
			unlock("frequent_flyer")
	if int(r.get("stars", 0)) >= 5:
		unlock("five_star")
	var perfect: bool = int(r.get("missing", 1)) == 0
	for l in r.get("lines", []):
		if int(l[1]) < 95:
			perfect = false
	if perfect:
		unlock("not_a_scratch")
	if float(r.get("time", 1e9)) < float(r.get("par", 0.0)) * 0.5:
		unlock("speed")
	var twists: Array = job.get("twists", [])
	if "night" in twists:
		unlock("night_owl")
	if job.get("drop") is Array and (job["drop"] as Array).size() >= 3:
		unlock("post_round")
	var all_there: bool = int(r.get("missing", 1)) == 0
	if "haunted" in twists and all_there:
		unlock("ghosts")
	if "hot" in twists and all_there:
		unlock("hot_stuff")
	if "melts" in twists and all_there and (r.get("lines", []) as Array).all(func(l) -> bool: return int(l[1]) >= 80):
		unlock("swan")
	if str(job.get("pickup", "")) == "higgins":
		unlock("higgins_out")
	Career._load()
	if int(Career.data.get("jobs_done", 0)) >= 10:
		unlock("regular")
	if Career.total_stars() >= 100:
		unlock("star_collector")
	if Career.money() >= 10000:
		unlock("small_business")
	var all := true
	var seen := {}
	for j in Jobs.count():
		if Career.stars(j) == 0:
			all = false
		else:
			seen[Jobs.land(Jobs.get_job(j))] = true
	if all:
		unlock("career_mover")
	if seen.size() >= 4:
		unlock("world_tour")
