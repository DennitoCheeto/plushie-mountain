class_name Short
extends RefCounted
## Writes big numbers short: 999, 1.2K, 34M, 5.6B, 7T. It always rounds down, so it never shows
## more than there is.

const SUFFIXES: Array[String] = ["", "K", "M", "B", "T", "Qa", "Qi"]


static func number(value: int) -> String:
	if value < 0:
		return "-" + number(-value)
	if value < 1000:
		return str(value)
	var step: int = 0
	var unit: int = 1
	while value >= unit * 1000 and step < SUFFIXES.size() - 1:
		unit *= 1000
		step += 1
	# Tenths of a unit, rounded down.
	@warning_ignore("integer_division")
	var tenths: int = value / (unit / 10)
	if tenths < 100:
		@warning_ignore("integer_division")
		var whole: int = tenths / 10
		if tenths % 10 == 0:
			return "%d%s" % [whole, SUFFIXES[step]]
		return "%d.%d%s" % [whole, tenths % 10, SUFFIXES[step]]
	@warning_ignore("integer_division")
	return "%d%s" % [value / unit, SUFFIXES[step]]


## The whole number with a comma every three digits: 2,023,170.
static func full(value: int) -> String:
	var digits: String = str(absi(value))
	var text: String = ""
	while digits.length() > 3:
		text = "," + digits.right(3) + text
		digits = digits.left(-3)
	return ("-" if value < 0 else "") + digits + text
