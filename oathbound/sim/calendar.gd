class_name Calendar
extends RefCounted
## Days are Julian Day Numbers; dates are shown in the Julian calendar.

static func day(year: int, month: int, dom: int) -> int:
	var a: int = (14 - month) / 12
	var y: int = year + 4800 - a
	var m: int = month + 12 * a - 3
	return dom + (153 * m + 2) / 5 + 365 * y + y / 4 - 32083

static func ymd(jdn: int) -> Array[int]:
	var c: int = jdn + 32082
	var d: int = (4 * c + 3) / 1461
	var e: int = c - (1461 * d) / 4
	var m: int = (5 * e + 2) / 153
	return [d - 4800 + m / 10, m + 3 - 12 * (m / 10), e - (153 * m + 2) / 5 + 1]

static func age(birth: int, today: int) -> int:
	var b := ymd(birth)
	var t := ymd(today)
	var years: int = t[0] - b[0]
	if t[1] < b[1] or (t[1] == b[1] and t[2] < b[2]):
		years -= 1
	return years

static func text(jdn: int) -> String:
	var p := ymd(jdn)
	const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June",
		"July", "August", "September", "October", "November", "December"]
	return "%d %s %d" % [p[2], MONTHS[p[1] - 1], p[0]]
