extends GdUnitTestSuite
## Le jour et la nuit, déduits du temps de la partie.

var _balance: Balance


func before_test() -> void:
	_balance = Balance.new()


func test_a_match_starts_in_full_day() -> void:
	assert_float(DayCycle.night_share(_balance, 0.0)).is_equal(0.0)
	assert_float(DayCycle.night_share(_balance, _balance.day_duration)).is_equal(0.0)


func test_night_falls_after_a_twilight() -> void:
	var dusk: float = _balance.day_duration
	assert_float(DayCycle.night_share(_balance, dusk + _balance.twilight_duration / 2.0)).is_equal_approx(0.5, 0.001)
	assert_float(DayCycle.night_share(_balance, dusk + _balance.twilight_duration)).is_equal(1.0)
	assert_float(DayCycle.night_share(
		_balance, dusk + _balance.twilight_duration + _balance.night_duration
	)).is_equal(1.0)


func test_the_sun_rises_again_every_day() -> void:
	var length: float = (
		_balance.day_duration + _balance.night_duration + 2.0 * _balance.twilight_duration
	)
	assert_float(DayCycle.night_share(_balance, length - _balance.twilight_duration / 2.0)).is_equal_approx(0.5, 0.001)
	for time: float in [0.0, 100.0, _balance.day_duration + 40.0]:
		assert_float(DayCycle.night_share(_balance, length * 3.0 + time)).is_equal_approx(
			DayCycle.night_share(_balance, time), 0.001
		)


func test_nights_are_shorter_than_days() -> void:
	assert_float(_balance.night_duration).is_less(_balance.day_duration)


func test_durations_are_those_alf_asked_for() -> void:
	assert_float(_balance.day_duration).is_equal(300.0)
	assert_float(_balance.twilight_duration).is_equal(60.0)
	assert_float(_balance.night_duration).is_equal(240.0)


func test_sight_changes_during_the_whole_minute() -> void:
	var dawn: float = _balance.day_duration + _balance.twilight_duration + _balance.night_duration
	for start: float in [_balance.day_duration, dawn]:
		for second: int in 60:
			assert_float(absf(
				DayCycle.vision_share(_balance, start + second + 1)
				- DayCycle.vision_share(_balance, start + second)
			)).is_equal_approx((1.0 - _balance.night_vision) / 60.0, 0.0001)


func test_morning_runs_from_the_middle_of_the_night() -> void:
	var middle: float = (
		_balance.day_duration + _balance.twilight_duration + _balance.night_duration / 2.0
	)
	assert_bool(DayCycle.is_morning(_balance, middle - 1.0)).is_false()
	assert_bool(DayCycle.is_morning(_balance, middle + 1.0)).is_true()
	assert_bool(DayCycle.is_morning(_balance, _balance.day_duration + 1.0)).is_false()


func test_a_trial_shortens_days_and_nights() -> void:
	var trial: Balance = Balance.trial()
	assert_float(trial.twilight_duration).is_equal_approx(20.0, 0.001)
	assert_float(trial.day_duration).is_equal_approx(_balance.day_duration / 3.0, 0.001)
	assert_float(trial.night_duration).is_equal_approx(_balance.night_duration / 3.0, 0.001)


func test_each_night_has_its_moon_then_the_cycle_starts_again() -> void:
	var length: float = (
		_balance.day_duration + _balance.night_duration + 2.0 * _balance.twilight_duration
	)
	var moons: Array[DayCycle.Moon] = []
	for night: int in 5:
		var dusk: float = length * night + _balance.day_duration
		moons.append(DayCycle.moon(_balance, dusk))
		# La lune ne change pas pendant la nuit.
		assert_int(DayCycle.moon(_balance, length * (night + 1) - 0.1)).is_equal(moons[night])
	assert_array(moons).is_equal([
		DayCycle.Moon.CRESCENT, DayCycle.Moon.HALF, DayCycle.Moon.FULL, DayCycle.Moon.HALF,
		DayCycle.Moon.CRESCENT,
	])


func test_the_moon_does_not_change_how_far_one_sees() -> void:
	var length: float = (
		_balance.day_duration + _balance.night_duration + 2.0 * _balance.twilight_duration
	)
	var midnight: float = (
		_balance.day_duration + _balance.twilight_duration + _balance.night_duration / 2.0
	)
	for night: int in 4:
		assert_float(DayCycle.vision_share(_balance, length * night + midnight)).is_equal_approx(
			_balance.night_vision, 0.001
		)
