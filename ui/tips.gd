class_name Tips
extends RefCounted
## First-run tips, one at a time. Each hides for good once its action happens.

const CRATE: String = "crate"
const MERGE: String = "merge"
const SERVE: String = "serve"
const ALL: Array[String] = [CRATE, MERGE, SERVE]

var done: Array[String] = []


func from_array(a: Variant) -> void:
	done.clear()
	if a is Array:
		for v: Variant in a:
			if ALL.has(str(v)) and not done.has(str(v)):
				done.append(str(v))


func to_array() -> Array:
	return done.duplicate()


func is_done(id: String) -> bool:
	return done.has(id)


## Records that the player did the thing a tip teaches. Returns true when this is new.
func mark(id: String) -> bool:
	if done.has(id) or not ALL.has(id):
		return false
	done.append(id)
	return true


func all_done() -> bool:
	return done.size() == ALL.size()


## The tip to show now, or "" for none.
func current(has_pair: bool, has_ready_order: bool) -> String:
	if not is_done(CRATE):
		return CRATE
	if not is_done(MERGE) and has_pair:
		return MERGE
	if not is_done(SERVE) and has_ready_order:
		return SERVE
	return ""


static func text(id: String) -> String:
	match id:
		CRATE:
			return Strings.TIP_CRATE
		MERGE:
			return Strings.TIP_MERGE
		SERVE:
			return Strings.TIP_SERVE
	return ""
