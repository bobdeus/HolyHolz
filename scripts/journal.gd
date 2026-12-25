extends Node

const PATH := "user://save.cfg"
const BOOST_COST := 200
const MAX_BOOSTS := 3
const BOOST_SECONDS := 12
var file := ConfigFile.new()
var unlocked := 0
var sound := true
var haptics := true
# Draw the world with solid 3D models instead of the paintings. Gameplay is identical either way.
var three_d := false
var coins := 0

func _ready() -> void:
	if file.load(PATH) != OK:
		file.load(PATH + ".bak")
	# Version one used the original route index. Its value is also the stable save ID.
	var saved_id: int = file.get_value("progress","unlocked_id",file.get_value("progress","unlocked",0))
	unlocked = 1
	for i in Routes.STAGES.size():
		if Routes.save_id(i) == saved_id:
			unlocked = maxi(1,i)
			break
	sound = file.get_value("settings", "sound", true)
	haptics = file.get_value("settings", "haptics", true)
	three_d = file.get_value("settings", "three_d", false)
	coins = maxi(0, file.get_value("progress", "coins", 0))

func stars(stage: int) -> int:
	return clampi(file.get_value("stars", str(Routes.save_id(stage)), 0), 0, 3)

func best(stage: int) -> int:
	return maxi(0, file.get_value("scores", str(Routes.save_id(stage)), 0))

func buy_loadout(speed: int, magnet: int) -> bool:
	var count := speed + magnet
	if speed < 0 or magnet < 0 or count > MAX_BOOSTS or count * BOOST_COST > coins:
		return false
	if count == 0:
		return true
	coins -= count * BOOST_COST
	if persist():
		return true
	coins += count * BOOST_COST
	file.set_value("progress","coins",coins)
	return false

func finish(stage: int, earned: int, score: int) -> int:
	var reward := earned * 4 + maxi(0, earned - stars(stage)) * 6
	coins += reward
	if earned > 0:
		unlocked = maxi(unlocked, mini(stage + 1, Routes.STAGES.size() - 1))
	file.set_value("stars", str(Routes.save_id(stage)), maxi(stars(stage), earned))
	file.set_value("scores", str(Routes.save_id(stage)), maxi(best(stage), score))
	persist()
	return reward

func persist() -> bool:
	file.set_value("meta", "save_version", 2)
	file.set_value("progress", "unlocked_id", Routes.save_id(unlocked))
	file.set_value("progress", "coins", coins)
	file.set_value("settings", "sound", sound)
	file.set_value("settings", "haptics", haptics)
	file.set_value("settings", "three_d", three_d)
	if file.save(PATH + ".new") != OK:
		push_warning("Could not write field journal.")
		return false
	var dir := DirAccess.open("user://")
	if dir.file_exists("save.cfg"):
		if dir.rename("save.cfg", "save.cfg.bak") != OK:
			return false
	if dir.rename("save.cfg.new", "save.cfg") != OK:
		push_warning("Could not replace field journal.")
		return false
	return true
