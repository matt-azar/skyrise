class_name CathedralTranseptSky
## Where the sun and moon stand, worked out from the computer's clock. Good to a
## degree or two, which is as well as the clock's hands can show it.
##
## Angles are in degrees. Times are seconds since 1970, in universal time.

const DAY := 86400.0
const MONTH := 29.530588 ## Days from one new moon to the next.
const NEW_MOON := 947182440.0 ## One of them: January 6, 2000, 18:14.
const LAG := 40.0 ## How far the moon is past the top when the tide is high at Sund.
const SIGNS: Array[String] = ["Ram", "Bull", "Twins", "Crab", "Lion", "Virgin", "Scales", "Scorpion", "Archer", "Goat", "Water Bearer", "Fishes"]


static func now() -> float:
	return Time.get_unix_time_from_system()


## The local time as a share of the day, from 0 at midnight.
static func day_share(at: float) -> float:
	var bias := float(Time.get_time_zone_from_system().bias) * 60.0
	return fposmod(at + bias, DAY) / DAY


## How far round the stars the sun is, from 0 at the start of the Ram.
static func sun(at: float) -> float:
	var days := (at - 946728000.0) / DAY # From noon on January 1, 2000.
	var from_perigee := deg_to_rad(fposmod(357.529 + 0.98560028 * days, 360.0))
	return fposmod(280.459 + 0.98564736 * days + 1.915 * sin(from_perigee) + 0.02 * sin(2.0 * from_perigee), 360.0)


## The moon's age in days.
static func age(at: float) -> float:
	return fposmod((at - NEW_MOON) / DAY, MONTH)


## Clockwise from the top: the sun, the moon, and the start of the Ram.
static func sun_angle(at: float) -> float:
	return fposmod(day_share(at) * 360.0 + 180.0, 360.0)


static func moon_angle(at: float) -> float:
	return fposmod(sun_angle(at) - age(at) / MONTH * 360.0, 360.0)


static func ram_angle(at: float) -> float:
	return fposmod(sun_angle(at) + sun(at), 360.0)


## Clockwise from high water. Two tides follow each round of the moon.
static func tide_angle(at: float) -> float:
	return fposmod((moon_angle(at) - LAG) * 2.0, 360.0)


static func year_angle(at: float) -> float:
	var local := at + float(Time.get_time_zone_from_system().bias) * 60.0
	var date := Time.get_datetime_dict_from_unix_time(int(local))
	var first := Time.get_unix_time_from_datetime_string("%04d-01-01T00:00:00" % date.year)
	return fposmod((local - first) / DAY / 365.0 * 360.0, 360.0)


static func moon_words(at: float) -> String:
	var days := age(at)
	var words := "New moon"
	if days > 1.0 and days < 6.4:
		words = "A thin moon, growing"
	elif days >= 6.4 and days < 8.4:
		words = "Half a moon, growing"
	elif days >= 8.4 and days < 13.8:
		words = "Most of a moon, growing"
	elif days >= 13.8 and days < 15.8:
		words = "Full moon"
	elif days >= 15.8 and days < 21.1:
		words = "Most of a moon, going"
	elif days >= 21.1 and days < 23.1:
		words = "Half a moon, going"
	elif days >= 23.1 and days < 28.5:
		words = "A thin moon, going"
	return "%s. %d days old." % [words, roundi(days)]


static func tide_words(at: float) -> String:
	var angle := tide_angle(at)
	if angle < 20.0 or angle > 340.0:
		return "High water at Sund."
	if absf(angle - 180.0) < 20.0:
		return "Low water at Sund."
	var hours := (360.0 - angle if angle > 180.0 else 180.0 - angle) / 360.0 * 12.42
	return "The tide at Sund is %s for another %s." % ["coming in" if angle > 180.0 else "going out", "hour" if hours < 1.5 else "%d hours" % roundi(hours)]


static func hour_words(at: float) -> String:
	var minutes := floori(day_share(at) * 1440.0)
	var hour := minutes / 60
	return "%d:%02d %s." % [(hour + 11) % 12 + 1, minutes % 60, "at night" if hour < 5 or hour > 20 else "in the morning" if hour < 12 else "in the afternoon" if hour < 18 else "in the evening"]


static func date_words(at: float) -> String:
	var local := at + float(Time.get_time_zone_from_system().bias) * 60.0
	var date := Time.get_datetime_dict_from_unix_time(int(local))
	var months: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	if date.month == 12 and date.day == 13:
		return "December 13. Saint Maren's day."
	return "%s %d." % [months[int(date.month) - 1], date.day]


static func star_words(at: float) -> String:
	return "The sun is in the %s." % SIGNS[floori(sun(at) / 30.0) % 12]
