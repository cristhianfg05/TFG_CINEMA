extends RefCounted

const TRASH_LAYOUT_REVISION := 3

# All monetary amounts are integer cents.
const COSTS := {
	"quick_hands": [20,45,85,140,200], "reinforced_bag": [25,60,125,260,450],
	"sealed_bags": [0,125,275,500,800], "sprint": [50,110,220,400,650],
	"multi_pickup": [95,220,400,700], "manual_reach": [35,90,165,275],
	"recycle_value": [0,0,0,0], "all_seeing_eye": [0,250,500],
	"vacuum_reach": [200,450,800,1300], "vacuum_battery": [175,400,700,1100],
	"vacuum_recharge": [150,350,600,1000],
	"broom_speed": [45,110], "broom_width": [50,125],
}
const OBJECTIVE_REWARDS := {
	"room_01_clean":50, "room_02_clean":100, "room_03_clean":100,
	"room_04_clean":150, "lobby_clean":100, "movies_reactivated":100,
	"documents_found":100,
	"collectibles_found":150,
	"movie_watched_room_01":25, "movie_watched_room_02":25,
	"movie_watched_room_03":25, "movie_watched_room_04":25,
}

static func money(cents: int) -> String:
	var magnitude := absi(cents)
	return ("-" if cents < 0 else "") + "%d,%02d" % [magnitude / 100, magnitude % 100]

static func percent(done: int, total: int) -> float:
	if total <= 0:
		return 100.0
	if done >= total:
		return 100.0
	return minf(99.99, roundf(float(maxi(0, done)) * 10000.0 / total) / 100.0)
