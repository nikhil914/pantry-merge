class_name Streak
extends RefCounted
## Days in a row with Today's specials done. Up to two freezes cover missed days by themselves;
## one comes back every seven days played. Best streak and days played never go down.

const MAX_FREEZES: int = 2
const REFILL_EVERY: int = 7

var current: int = 0
var best: int = 0
var total_days: int = 0
var freezes: int = MAX_FREEZES
## Day number of the last day counted, or -1.
var last_day: int = -1
var since_refill: int = 0
## Freezes used since the player last saw a note about it.
var freeze_note: int = 0


## Covers days missed before today with freezes, or restarts the run when there are not enough.
## Returns how many freezes it used. A clock moved backwards changes nothing.
func settle(today: int) -> int:
	if last_day < 0 or today <= last_day + 1:
		return 0
	var missed: int = today - last_day - 1
	if missed <= freezes:
		freezes -= missed
		last_day = today - 1
		freeze_note += missed
		return missed
	current = 0
	return 0


## Counts today. Returns true when today is new.
func complete(today: int) -> bool:
	settle(today)
	if last_day >= 0 and today <= last_day:
		return false
	current = current + 1 if last_day >= 0 and today == last_day + 1 and current > 0 else 1
	last_day = today
	best = maxi(best, current)
	total_days += 1
	since_refill += 1
	if since_refill >= REFILL_EVERY:
		since_refill = 0
		freezes = mini(MAX_FREEZES, freezes + 1)
	return true


func done_on(day: int) -> bool:
	return last_day == day


## The streak to show today, without changing anything.
func shown(today: int) -> int:
	if last_day < 0:
		return 0
	var missed: int = today - last_day - 1
	if missed > freezes:
		return 0
	return current


## Reads and clears the freeze note.
func take_note() -> int:
	var n: int = freeze_note
	freeze_note = 0
	return n


func to_dict() -> Dictionary:
	return {"current": current, "best": best, "total": total_days, "freezes": freezes, "last": last_day, "refill": since_refill, "note": freeze_note}


func from_dict(d: Variant) -> void:
	if not d is Dictionary:
		return
	var s: Dictionary = d
	current = maxi(0, int(s.get("current", 0)))
	best = maxi(current, int(s.get("best", 0)))
	total_days = maxi(0, int(s.get("total", 0)))
	freezes = clampi(int(s.get("freezes", MAX_FREEZES)), 0, MAX_FREEZES)
	last_day = int(s.get("last", -1))
	since_refill = maxi(0, int(s.get("refill", 0)))
	freeze_note = maxi(0, int(s.get("note", 0)))
