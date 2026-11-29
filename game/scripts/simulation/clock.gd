extends RefCounted
## Game calendar (Gregorian, with leap years). Advances one hour at a time.

const MONTH_NAMES := ["January", "February", "March", "April", "May", "June",
	"July", "August", "September", "October", "November", "December"]
const DAYS_IN_MONTH := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]

var year := 1824
var month := 4
var day := 1
var hour := 6
var total_hours := 0


static func is_leap(y: int) -> bool:
	return (y % 4 == 0 and y % 100 != 0) or y % 400 == 0


static func days_in(y: int, m: int) -> int:
	if m == 2 and is_leap(y):
		return 29
	return DAYS_IN_MONTH[m - 1]


## Moves forward one hour. Returns which boundaries were crossed.
func advance_hour() -> Dictionary:
	var old_season := season()
	var crossed := {"day": false, "month": false, "year": false, "season": false}
	total_hours += 1
	hour += 1
	if hour >= 24:
		hour = 0
		day += 1
		crossed["day"] = true
		if day > days_in(year, month):
			day = 1
			month += 1
			crossed["month"] = true
			if month > 12:
				month = 1
				year += 1
				crossed["year"] = true
	crossed["season"] = season() != old_season
	return crossed


func season() -> String:
	if month == 12 or month <= 2:
		return "winter"
	if month <= 5:
		return "spring"
	if month <= 8:
		return "summer"
	return "autumn"


static func format_date(y: int, m: int, d: int) -> String:
	return "%d %s %d" % [d, MONTH_NAMES[clampi(m, 1, 12) - 1], y]


func date_text() -> String:
	return "%d %s %d" % [day, MONTH_NAMES[month - 1], year]


func short_date_text() -> String:
	return "%d %s %d" % [day, MONTH_NAMES[month - 1].substr(0, 3), year]


func time_text() -> String:
	return "%02d:00" % hour


func to_dict() -> Dictionary:
	return {"year": year, "month": month, "day": day, "hour": hour, "total_hours": total_hours}


func from_dict(d: Dictionary) -> void:
	year = int(d.get("year", 1824))
	month = int(d.get("month", 4))
	day = int(d.get("day", 1))
	hour = int(d.get("hour", 6))
	total_hours = int(d.get("total_hours", 0))
