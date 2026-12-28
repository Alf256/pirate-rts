extends GdUnitTestSuite
## Le petit cadran : le soleil le jour, la lune la nuit, et un passage sans saut.


func test_the_sun_is_up_by_day_and_the_moon_by_night() -> void:
	var balance := Balance.new()
	var noon: float = balance.day_duration / 2.0
	var midnight: float = balance.day_duration + balance.twilight_duration + balance.night_duration / 2.0
	assert_float(DayDial.sun_turn(balance, noon)).is_equal_approx(0.0, 0.001)
	assert_float(DayDial.sun_turn(balance, midnight)).is_equal_approx(PI, 0.001)


func test_the_wheel_never_jumps_nor_goes_back() -> void:
	var balance := Balance.new()
	var length: float = balance.day_duration + balance.night_duration + 2.0 * balance.twilight_duration
	var last: float = DayDial.sun_turn(balance, 0.0)
	for second: int in range(1, int(length * 2.0)):
		var turn: float = DayDial.sun_turn(balance, second)
		assert_float(angle_difference(last, turn)).is_between(0.0, 0.1)
		last = turn
