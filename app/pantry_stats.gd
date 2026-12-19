class_name PantryStats
extends RefCounted
## Local play counts and personal bests. Nothing here leaves the phone.

var merges: int = 0
var served: int = 0
var fresh: int = 0
var two_item: int = 0
var crate_taps: int = 0
## Items made at the top of their family.
var tops: int = 0
var coins_earned: int = 0
## Merges per family, for the favourite.
var chain_merges: Array[int] = []
## Orders served on the day in day_key, and the best day so far.
var day_key: String = ""
var served_today: int = 0
var best_day: int = 0
## Fastest fresh order in seconds from when it appeared, 0 for none yet.
var fastest_fresh: float = 0.0
var days_played: int = 0
var last_played: String = ""
## Days all of Today's specials were done.
var specials_days: int = 0


func touch_day(key: String) -> bool:
	if key == last_played:
		return false
	last_played = key
	days_played += 1
	return true


func on_merge(chain: int, is_top: bool) -> void:
	merges += 1
	while chain_merges.size() <= chain:
		chain_merges.append(0)
	if chain >= 0:
		chain_merges[chain] += 1
	if is_top:
		tops += 1


## Records a served order. Returns {"best_day": bool, "fastest": bool} for new personal bests.
func on_serve(key: String, was_fresh: bool, seconds: float, items: int, coins: int) -> Dictionary:
	if key != day_key:
		day_key = key
		served_today = 0
	served += 1
	served_today += 1
	coins_earned += coins
	if items >= 2:
		two_item += 1
	var out: Dictionary = {"best_day": false, "fastest": false}
	if served_today > best_day:
		out["best_day"] = best_day > 0
		best_day = served_today
	if was_fresh:
		fresh += 1
		if fastest_fresh <= 0.0 or seconds < fastest_fresh:
			out["fastest"] = fastest_fresh > 0.0
			fastest_fresh = maxf(0.1, seconds)
	return out


func today_served(key: String) -> int:
	return served_today if key == day_key else 0


## Family with the most merges, or -1.
func favourite() -> int:
	var best: int = -1
	var most: int = 0
	for i: int in chain_merges.size():
		if chain_merges[i] > most:
			most = chain_merges[i]
			best = i
	return best


func to_dict() -> Dictionary:
	return {
		"merges": merges, "served": served, "fresh": fresh, "two": two_item, "taps": crate_taps, "tops": tops,
		"coins": coins_earned, "chains": chain_merges.duplicate(), "day": day_key, "today": served_today,
		"best_day": best_day, "fastest": fastest_fresh, "days": days_played, "last": last_played, "specials": specials_days,
	}


func from_dict(d: Variant) -> void:
	if not d is Dictionary:
		return
	var s: Dictionary = d
	merges = int(s.get("merges", 0))
	served = int(s.get("served", 0))
	fresh = int(s.get("fresh", 0))
	two_item = int(s.get("two", 0))
	crate_taps = int(s.get("taps", 0))
	tops = int(s.get("tops", 0))
	coins_earned = int(s.get("coins", 0))
	chain_merges.clear()
	for v: Variant in s.get("chains", []):
		chain_merges.append(int(v))
	day_key = str(s.get("day", ""))
	served_today = int(s.get("today", 0))
	best_day = int(s.get("best_day", 0))
	fastest_fresh = float(s.get("fastest", 0.0))
	days_played = int(s.get("days", 0))
	last_played = str(s.get("last", ""))
	specials_days = int(s.get("specials", 0))
