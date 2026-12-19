class_name DayKey
extends RefCounted
## Local calendar days as "YYYY-MM-DD" keys and day numbers, and the shared daily seed.


static func today() -> String:
	return from_dict(Time.get_date_dict_from_system())


static func from_dict(d: Dictionary) -> String:
	return "%04d-%02d-%02d" % [int(d.get("year", 1970)), int(d.get("month", 1)), int(d.get("day", 1))]


static func is_valid(key: String) -> bool:
	var parts: PackedStringArray = key.split("-")
	return parts.size() == 3 and parts[0].length() == 4 and parts[0].is_valid_int() and parts[1].is_valid_int() and parts[2].is_valid_int()


## Days since 1970-01-01 for a key, or -1 if it is not a date.
static func day_number(key: String) -> int:
	if not is_valid(key):
		return -1
	return int(floor(float(Time.get_unix_time_from_datetime_string(key + "T00:00:00")) / 86400.0))


static func from_number(n: int) -> String:
	return from_dict(Time.get_date_dict_from_unix_time(n * 86400))


## Same seed for everyone on the same date, offline.
static func seed_for(game: String, key: String) -> int:
	return absi(hash(game + "-daily-" + key)) % 1000000007
