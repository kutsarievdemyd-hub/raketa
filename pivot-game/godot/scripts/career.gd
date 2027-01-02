## Career progress, saved on this computer: best stars per job, money in the bank,
## total jobs done. The host's career is the one that counts in online games.
extends RefCounted

const Jobs = preload("res://scripts/jobs.gd")
const PATH := "user://career.json"

static var data: Dictionary = {}


static func _load() -> void:
	if not data.is_empty():
		return
	data = {"stars": {}, "money": 0, "jobs_done": 0}
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			for k in d:
				data[k] = d[k]


static func save() -> void:
	_load()
	if OS.get_cmdline_user_args().has("--autotest") or OS.get_cmdline_user_args().has("--shots") or OS.get_cmdline_user_args().has("--jobshots") or OS.get_cmdline_user_args().has("--steamshots") or OS.get_cmdline_user_args().has("--trailer") or OS.get_cmdline_user_args().has("--trailer2") or OS.get_cmdline_user_args().has("--trailer3"):
		return  # tests never touch the player's save
	# (into a second file first: should the lights go out half-way, the old one's still whole)
	var f := FileAccess.open(PATH + ".new", FileAccess.WRITE)
	if f == null:
		return
	var ok := f.store_string(JSON.stringify(data))
	f.close()
	if ok:
		DirAccess.rename_absolute(PATH + ".new", PATH)


## Everything there is (anybody may keep something of their own in it, and save()s it afterwards).
static func all() -> Dictionary:
	_load()
	return data


static func stars(job: int) -> int:
	_load()
	return int(data["stars"].get(str(job), 0))


static func total_stars() -> int:
	_load()
	var t := 0
	for k in data["stars"]:
		t += int(data["stars"][k])
	return t


static func money() -> int:
	_load()
	return int(data["money"])


static func unlocked(job: int) -> bool:
	# (what's been done once stays open, whatever it takes today)
	return total_stars() >= int(Jobs.get_job(job)["need"]) or stars(job) > 0


## A job finished: keep the best stars, bank the pay.
static func record(job: int, got_stars: int, pay: int) -> void:
	_load()
	var key := str(job)
	data["stars"][key] = maxi(int(data["stars"].get(key, 0)), got_stars)
	data["money"] = int(data["money"]) + pay
	data["jobs_done"] = int(data["jobs_done"]) + 1
	save()


## What the judge wants (there's never less than nothing in the bank).
static func pay_fine(much: int) -> void:
	_load()
	data["money"] = maxi(0, int(data["money"]) - much)
	save()


## At BODGE & DODGE's counter (garage.gd saves afterwards).
static func spend(much: int) -> void:
	_load()
	data["money"] = maxi(0, int(data["money"]) - much)


static func earn(much: int) -> void:
	_load()
	data["money"] = int(data["money"]) + much


## The next job worth playing: the first unlocked one without 5 stars.
static func next_job(after: int) -> int:
	var ids: Array = Jobs.order()
	var at := maxi(0, ids.find(after))
	for k in range(1, ids.size() + 1):
		var j: int = ids[(at + k) % ids.size()]
		if unlocked(j) and stars(j) < 5:
			return j
	return ids[(at + 1) % ids.size()]


static func reset() -> void:
	data = {"stars": {}, "money": 0, "jobs_done": 0}
	save()
