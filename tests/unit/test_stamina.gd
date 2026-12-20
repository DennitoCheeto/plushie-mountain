extends GutTest
## Spec 08 §4 (#146): your fist's stamina. Full punches spend it, a fist that does nothing for a moment
## gets it back, and the skill tree makes more of it.

var _gear: Upgrades
var _stamina: Stamina


func before_each() -> void:
	_gear = Upgrades.new(Main.SHOP, Main.TREE)
	_stamina = Stamina.new(_gear)


func test_it_lasts_about_six_seconds_and_comes_back_in_about_twelve() -> void:
	assert_true(_stamina.is_full(), "a new game starts rested")
	assert_almost_eq(_seconds_until_tired(), 6.0, 0.5)
	assert_almost_eq(_seconds_until_rested(), 12.0 + Stamina.PAUSE, 0.5)


func test_weak_punches_cost_nothing_but_do_not_let_it_rest() -> void:
	_stamina.share = 0.0
	for i: int in 100:
		_stamina.punch(0.1, false)
	assert_eq(_stamina.share, 0.0)
	assert_false(_stamina.is_enough(0.2), "still tired")


## The thing aimed at often slides away: one frame without a punch on its way is no rest.
func test_the_gaps_between_two_punches_are_no_rest() -> void:
	_stamina.share = 0.0
	for i: int in 100:
		_stamina.punch(0.2, false)
		_stamina.rest(0.05)
	assert_eq(_stamina.share, 0.0)
	_stamina.rest(Stamina.PAUSE)
	assert_gt(_stamina.share, 0.0, "a real pause is")


func test_one_long_frame_rests_no_more_than_many_short_ones() -> void:
	_stamina.share = 0.0
	_stamina.rest(2.0)
	var long: float = _stamina.share
	var other: Stamina = Stamina.new(_gear)
	other.share = 0.0
	for i: int in 200:
		other.rest(0.01)
	assert_almost_eq(long, other.share, 0.005)


func test_the_tree_gives_more_stamina_and_a_shorter_rest() -> void:
	var bare: float = _stamina.full_seconds()
	var rest: float = _stamina.rest_seconds()
	var last: float = bare
	_gear.tree.load_save({"strong_fist": 1, "workshop": 1, "factory": 1})
	for level: Array in [["deep_breath", 1], ["deep_breath", 2], ["iron_arms", 1]]:
		_gear.tree.set_level(StringName(level[0]), level[1])
		assert_gt(_stamina.full_seconds(), last * 1.2, "%s %d" % level)
		last = _stamina.full_seconds()
	assert_eq(_stamina.rest_seconds(), rest)
	_gear.tree.set_level(&"second_wind", 1)
	assert_lt(_stamina.rest_seconds(), rest * 0.8)
	assert_almost_eq(_seconds_until_tired(), last, 0.5, "and it really lasts that long")


func test_a_tired_punch_always_takes_something() -> void:
	assert_eq(_stamina.tired_most(), 1.0, "bare hands")
	_gear.tree.load_save({"strong_fist": 3, "shockwave": 1, "giant_fist": 2, "quake_fist": 2})
	assert_gt(_stamina.tired_most(), 1.0)
	assert_lt(_stamina.tired_most(), _gear.fist_most())


func test_it_is_saved_and_older_saves_start_rested() -> void:
	_stamina.share = 0.35
	var loaded: Stamina = Stamina.new(_gear)
	loaded.load_save(_stamina.to_save())
	assert_eq(loaded.share, 0.35)
	loaded.load_save({})
	assert_eq(loaded.share, 1.0)
	loaded.load_save({"share": 7.0})
	assert_eq(loaded.share, 1.0, "never more than full")


func _seconds_until_tired() -> float:
	var punch: float = Main.RULES.pull_seconds * _gear.pull_factor()
	var time: float = 0.0
	while _stamina.is_enough(punch) and time < 100.0:
		_stamina.punch(0.05, true)
		time += 0.05
	return time


func _seconds_until_rested() -> float:
	var time: float = 0.0
	while not _stamina.is_full() and time < 100.0:
		_stamina.rest(0.05)
		time += 0.05
	return time
