class_name QuarterMileSim
extends RefCounted

# Tuned simulation constants (stock Pippin Pup ~18.2s @ ~122 km/h):
const QUARTER_MILE_M := 402.336
const SUB_STEP_S := 0.005
const WATTS_PER_HP := 745.7
const MIN_FORCE_SPEED := 3.0
const TRACTION_COEFF := 0.55
const GRAVITY := 9.81
const DRAG_COEFF := 0.4
const LAUNCH_GOOD_MIN := 3000.0
const LAUNCH_GOOD_MAX := 4000.0
const LAUNCH_EFFECT_M := 30.0
const WHEELSPIN_TRACTION_MULT := 0.60
const BOG_FORCE_MULT := 0.70
const PERFECT_SHIFT_WINDOW_RPM := 300.0
const PERFECT_SHIFT_BOOST := 1.03
const PERFECT_SHIFT_DURATION := 0.5
const IDLE_RPM := 900.0
const MAX_SIM_TIME_S := 60.0

var _setup: CarSetup
var _launched: bool = false
var _throttle: bool = false
var _gear_idx: int = 0
var _speed: float = 0.0
var _distance: float = 0.0
var _elapsed: float = 0.0
var _rpm: float = IDLE_RPM
var _reaction_time: float = 0.0
var _jumped: bool = false
var _launch_quality: String = "good"
var _perfect_shifts: int = 0
var _boost_timer: float = 0.0
var _overrev_seconds: float = 0.0
var _top_speed_mps: float = 0.0
var _finished: bool = false
var _accum: float = 0.0

func _init(p_setup: CarSetup) -> void:
	_setup = p_setup
	_rpm = IDLE_RPM

func launch(launch_rpm: float, reaction_time: float) -> void:
	_launched = true
	_reaction_time = reaction_time
	_jumped = reaction_time < 0.0
	if launch_rpm > LAUNCH_GOOD_MAX:
		_launch_quality = "wheelspin"
	elif launch_rpm < LAUNCH_GOOD_MIN:
		_launch_quality = "bog"
	else:
		_launch_quality = "good"
	_rpm = IDLE_RPM

func set_throttle(held: bool) -> void:
	_throttle = held

func shift() -> void:
	if not _launched or _finished:
		return
	if _gear_idx >= _setup.gear_ratios.size() - 1:
		return
	if _rpm >= _setup.shift_light_rpm and _rpm <= _setup.shift_light_rpm + PERFECT_SHIFT_WINDOW_RPM:
		_perfect_shifts += 1
		_boost_timer = PERFECT_SHIFT_DURATION
	_gear_idx += 1
	_rpm = _rpm_for_speed(_speed, _gear_idx)

func step(dt: float) -> void:
	if _finished or dt <= 0.0:
		return
	if not _launched:
		# Staging revving
		if _throttle:
			_rpm = minf(_setup.redline_rpm, _rpm + 3600.0 * dt)
		else:
			_rpm = maxf(IDLE_RPM, _rpm - 2800.0 * dt)
		return
	_accum += dt
	while _accum >= SUB_STEP_S and not _finished:
		_step_fixed(SUB_STEP_S)
		_accum -= SUB_STEP_S

func _rpm_for_speed(v: float, g_idx: int) -> float:
	var circ := 2.0 * PI * _setup.tyre_radius_m
	var ratio := _setup.gear_ratios[g_idx] * _setup.final_drive
	var wheel_rps := v / maxf(circ, 0.01)
	return maxf(IDLE_RPM, wheel_rps * ratio * 60.0)

func _max_speed_for_gear(g_idx: int) -> float:
	var circ := 2.0 * PI * _setup.tyre_radius_m
	var ratio := _setup.gear_ratios[g_idx] * _setup.final_drive
	return (_setup.redline_rpm / 60.0) / maxf(ratio, 0.01) * circ

func _rpm_power_factor(r: float) -> float:
	# Smooth power curve peaking near shift_light_rpm so early shifting loses power.
	var norm := clampf(r / maxf(_setup.shift_light_rpm, 1000.0), 0.2, 1.15)
	if norm <= 1.0:
		return 0.72 + 0.28 * pow(norm, 1.2)
	return 1.0 - 0.15 * (norm - 1.0)

func _step_fixed(dt: float) -> void:
	_elapsed += dt
	if _boost_timer > 0.0:
		_boost_timer = maxf(0.0, _boost_timer - dt)

	var max_v_gear := _max_speed_for_gear(_gear_idx)
	var at_limiter := _speed >= max_v_gear - 0.05

	var drive_force := 0.0
	if _throttle and not at_limiter:
		var power_mult := _rpm_power_factor(_rpm)
		drive_force = (_setup.hp * WATTS_PER_HP * power_mult) / maxf(_speed, MIN_FORCE_SPEED)
		if _boost_timer > 0.0:
			drive_force *= PERFECT_SHIFT_BOOST
		if _distance < LAUNCH_EFFECT_M and _launch_quality == "bog":
			drive_force *= BOG_FORCE_MULT
		if _gear_idx == 0 or (_distance < LAUNCH_EFFECT_M and _launch_quality == "wheelspin"):
			var traction := _setup.grip * TRACTION_COEFF * _setup.mass_kg * GRAVITY
			if _distance < LAUNCH_EFFECT_M and _launch_quality == "wheelspin":
				traction *= WHEELSPIN_TRACTION_MULT
			drive_force = minf(drive_force, traction)

	if _throttle and at_limiter:
		_overrev_seconds += dt
		_rpm = _setup.redline_rpm

	var drag := DRAG_COEFF * _speed * _speed
	var net_force := drive_force - drag
	var accel := net_force / maxf(_setup.mass_kg, 100.0)
	_speed = maxf(0.0, _speed + accel * dt)
	if _speed > max_v_gear:
		_speed = max_v_gear
	if _speed > _top_speed_mps:
		_top_speed_mps = _speed

	_distance += _speed * dt
	if not (_throttle and at_limiter):
		_rpm = minf(_setup.redline_rpm, _rpm_for_speed(_speed, _gear_idx))

	if _distance >= QUARTER_MILE_M:
		_finished = true
	elif _elapsed >= MAX_SIM_TIME_S:
		_finished = true

func rpm() -> float:
	return _rpm

func gear() -> int:
	return _gear_idx + 1

func speed_mps() -> float:
	return _speed

func distance_m() -> float:
	return _distance

func shift_light_on() -> bool:
	return _gear_idx < _setup.gear_ratios.size() - 1 and _rpm >= _setup.shift_light_rpm

func is_finished() -> bool:
	return _finished

func result() -> RunResult:
	var r := RunResult.new()
	r.reaction_time = _reaction_time
	r.elapsed_time = _elapsed
	r.quarter_mile_time = maxf(0.0, _reaction_time) + _elapsed
	r.top_speed_kmh = _top_speed_mps * 3.6
	r.jumped = _jumped
	r.launch_quality = _launch_quality
	r.perfect_shifts = _perfect_shifts
	r.overrev_seconds = _overrev_seconds
	r.finished = _finished and _distance >= QUARTER_MILE_M
	return r

static func run(setup: CarSetup, inputs: RunInputs) -> RunResult:
	var sim := QuarterMileSim.new(setup)
	sim.launch(inputs.launch_rpm, inputs.reaction_time)
	sim.set_throttle(true)
	var max_gears := setup.gear_ratios.size()
	while not sim.is_finished():
		if sim._gear_idx < max_gears - 1 and inputs.shift_rpms.size() > 0:
			var target_rpm: float = inputs.shift_rpms[mini(sim._gear_idx, inputs.shift_rpms.size() - 1)]
			if sim._rpm >= target_rpm:
				sim.shift()
		sim._step_fixed(SUB_STEP_S)
	return sim.result()
