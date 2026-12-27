class_name CathedralTranseptSky
## Where the sun and moon stand, worked out from the computer's clock. Good to a
## degree or two, which is as well as the clock's hands can show it.
##
## Angles are in degrees. Times are seconds since 1970, in universal time.

const DAY := 86400.0
const MONTH := 29.530588 ## Days from one new moon to the next.
const NEW_MOON := 947182440.0 ## One of them: January 6, 2000, 18:14.
## Where the sun enters each constellation, in degrees along its path (the boundaries of 1930, for the year 2000).
const PATH: Array[float] = [28.7, 53.4, 90.1, 118.0, 138.2, 173.9, 217.8, 241.1, 247.7, 266.6, 299.7, 327.7, 351.6]
const CONSTELLATIONS: Array[String] = ["Aries", "Taurus", "Gemini", "Cancer", "Leo", "Virgo", "Libra", "Scorpius", "Ophiuchus", "Sagittarius", "Capricornus", "Aquarius", "Pisces"]
const TILT := 23.44
const SEASONS: Array[String] = ["Advent", "Christmas", "Epiphany", "Lent", "Easter", "Pentecost"]
const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]


static func now() -> float:
	return Time.get_unix_time_from_system()


## The local time as a share of the day, from 0 at midnight.
static func day_share(at: float) -> float:
	var bias := float(Time.get_time_zone_from_system().bias) * 60.0
	return fposmod(at + bias, DAY) / DAY


## How far along its yearly path the sun is, from 0 at the March equinox.
static func sun(at: float) -> float:
	var days := (at - 946728000.0) / DAY # From noon on January 1, 2000.
	var from_perigee := deg_to_rad(fposmod(357.529 + 0.98560028 * days, 360.0))
	return fposmod(280.459 + 0.98564736 * days + 1.915 * sin(from_perigee) + 0.02 * sin(2.0 * from_perigee), 360.0)


## The same, measured along the equator, as the stars on the clock's disc are.
static func right_ascension(at: float) -> float:
	var along := deg_to_rad(sun(at))
	return fposmod(rad_to_deg(atan2(sin(along) * cos(deg_to_rad(TILT)), cos(along))), 360.0)


## The moon's age in days.
static func age(at: float) -> float:
	return fposmod((at - NEW_MOON) / DAY, MONTH)


## Clockwise from the top: the sun, the moon, and the March equinox on the disc of stars.
static func sun_angle(at: float) -> float:
	return fposmod(day_share(at) * 360.0 + 180.0, 360.0)


static func moon_angle(at: float) -> float:
	return fposmod(sun_angle(at) - age(at) / MONTH * 360.0, 360.0)


static func star_angle(at: float) -> float:
	return fposmod(sun_angle(at) + right_ascension(at), 360.0)


static func year_angle(at: float) -> float:
	var local := at + float(Time.get_time_zone_from_system().bias) * 60.0
	var date := Time.get_datetime_dict_from_unix_time(int(local))
	var first := Time.get_unix_time_from_datetime_string("%04d-01-01T00:00:00" % date.year)
	return fposmod((local - first) / DAY / 365.0 * 360.0, 360.0)


static func moon_words(at: float) -> String:
	var days := age(at)
	var words := "New moon"
	if days > 1.0 and days < 6.4:
		words = "Waxing crescent moon"
	elif days >= 6.4 and days < 8.4:
		words = "First quarter moon"
	elif days >= 8.4 and days < 13.8:
		words = "Waxing gibbous moon"
	elif days >= 13.8 and days < 15.8:
		words = "Full moon"
	elif days >= 15.8 and days < 21.1:
		words = "Waning gibbous moon"
	elif days >= 21.1 and days < 23.1:
		words = "Last quarter moon"
	elif days >= 23.1 and days < 28.5:
		words = "Waning crescent moon"
	return "%s. %d days old." % [words, roundi(days)]


static func hour_words(at: float) -> String:
	var minutes := floori(day_share(at) * 1440.0)
	var hour := minutes / 60
	return "%d:%02d %s." % [(hour + 11) % 12 + 1, minutes % 60, "at night" if hour < 5 or hour > 20 else "in the morning" if hour < 12 else "in the afternoon" if hour < 18 else "in the evening"]


static func _local(at: float) -> Dictionary:
	return Time.get_datetime_dict_from_unix_time(int(at + float(Time.get_time_zone_from_system().bias) * 60.0))


## Days since 1970 of a date.
static func day_of(year: int, month: int, day: int) -> int:
	return int(Time.get_unix_time_from_datetime_string("%04d-%02d-%02dT00:00:00" % [year, month, day]) / DAY)


## Easter Day in the calendar of the Western churches, as a day since 1970.
static func easter(year: int) -> int:
	var a := year % 19
	var b := year / 100
	var c := year % 100
	var h := (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
	var l := (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
	var m := (a + 11 * h + 22 * l) / 451
	var both := h + l - 7 * m + 114
	return day_of(year, both / 31, both % 31 + 1)


## The first of the four Sundays before Christmas.
static func advent(year: int) -> int:
	var christmas := day_of(year, 12, 25)
	return christmas - posmod(christmas + 4, 7) - 21 if posmod(christmas + 4, 7) > 0 else christmas - 28


## The season of the church's year and how much of it has gone: [0 to 5, 0 to 1].
static func season(at: float) -> Array:
	var date := _local(at)
	var today := day_of(date.year, date.month, date.day)
	var feast := easter(date.year)
	var starts: Array[int] = [advent(int(date.year) - 1), day_of(int(date.year) - 1, 12, 25), day_of(date.year, 1, 6), feast - 46, feast, feast + 49,
			advent(date.year), day_of(date.year, 12, 25), day_of(int(date.year) + 1, 1, 6)]
	for i: int in range(starts.size() - 2, -1, -1):
		if today >= starts[i]:
			return [i % 6, float(today - starts[i]) / (starts[i + 1] - starts[i])]
	return [0, 0.0]


## Clockwise from the start of Advent.
static func season_angle(at: float) -> float:
	var now_ := season(at)
	return (int(now_[0]) + float(now_[1])) * 60.0


static func season_words(at: float) -> String:
	var names: Array[String] = ["It is Advent.", "It is the season of Christmas.", "It is the season of Epiphany.", "It is Lent.", "It is the season of Easter.", "It is the season after Pentecost."]
	var date := _local(at)
	var today := day_of(date.year, date.month, date.day)
	var next := easter(date.year)
	if today > next:
		next = easter(int(date.year) + 1)
	var day := Time.get_datetime_dict_from_unix_time(next * int(DAY))
	return "%s %s" % [names[int(season(at)[0])], "Today is Easter Day." if today == next else "The next Easter Day is %s %d." % [MONTHS[int(day.month) - 1], day.day]]


static func date_words(at: float) -> String:
	var date := _local(at)
	var today := day_of(date.year, date.month, date.day)
	var words := "%s %d." % [MONTHS[int(date.month) - 1], date.day]
	var feast := easter(date.year)
	var kept: Dictionary[int, String] = {day_of(date.year, 12, 25): "Christmas Day", day_of(date.year, 1, 6): "The Epiphany", day_of(date.year, 6, 29): "Saint Peter and Saint Paul",
			day_of(date.year, 11, 1): "All Saints", day_of(date.year, 11, 2): "All Souls", day_of(date.year, 3, 25): "The Annunciation", day_of(date.year, 3, 19): "Saint Joseph", day_of(date.year, 12, 6): "Saint Nicholas",
			feast - 46: "Ash Wednesday", feast - 7: "Palm Sunday", feast - 2: "Good Friday", feast: "Easter Day", feast + 39: "Ascension Day", feast + 49: "Pentecost"}
	if kept.has(today):
		words += " %s." % kept[today]
	return words


static func star_words(at: float) -> String:
	var along := sun(at)
	var which := 12
	for i: int in PATH.size():
		if along >= PATH[i]:
			which = i
	if along < PATH[0]:
		which = 12
	return "The sun is in front of the stars of %s." % CONSTELLATIONS[which]
