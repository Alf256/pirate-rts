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


func test_a_trial_shortens_days_and_nights() -> void:
	var trial: Balance = Balance.trial()
	assert_float(trial.day_duration).is_equal_approx(_balance.day_duration / 3.0, 0.001)
	assert_float(trial.night_duration).is_equal_approx(_balance.night_duration / 3.0, 0.001)
