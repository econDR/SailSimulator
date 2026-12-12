extends SceneTree

## Headless checks for tiller sense, wind drive, and tack seating.
## Uses preload so a fresh clone works before .godot class cache exists.

const BoatPhysicsScript := preload("res://scripts/boat_physics.gd")
const ScenariosScript := preload("res://scripts/scenarios.gd")


func _init() -> void:
	var failed := 0
	failed += _check_tiller_sense()
	failed += _check_drive_on_reach()
	failed += _check_sheet_matters()
	failed += _check_current_drifts()
	failed += _check_released_tiller_follows_load()
	failed += _check_reverse_prop_walk()
	failed += _check_garda_default()
	failed += _check_tiller_before_heading()
	if failed == 0:
		print("PHYSICS_OK")
		quit(0)
	else:
		print("PHYSICS_FAIL ", failed)
		quit(1)


func _boat(heading_deg: float, sheet: float):
	var p = BoatPhysicsScript.new()
	p.apply_scenario({
		"heading_deg": heading_deg,
		"speed_kn": 4.5,
		"main_sheet": sheet,
		"jib_sheet": sheet,
		"wind_from_deg": 0.0,
		"wind_kn": 12.0,
		"current": Vector2.ZERO,
	})
	return p


func _check_tiller_sense() -> int:
	var p = _boat(90.0, 0.45)
	var h0: float = p.heading
	for i in 90:
		p.set_tiller_input(-deg_to_rad(0.3))
		p.step(1.0 / 60.0)
	# Tiller to port should turn the bow to starboard (heading increases).
	if p.tiller >= 0.0 or p.rudder <= 0.0:
		print("FAIL tiller/rudder signs ", p.tiller, " ", p.rudder)
		return 1
	if p.heading <= h0 + deg_to_rad(1.0):
		print("FAIL tiller left did not turn starboard. heading ", rad_to_deg(p.heading), " from ", rad_to_deg(h0), " yaw ", p.yaw_rate)
		return 1
	print("OK tiller left turns starboard, delta deg ", rad_to_deg(p.heading - h0))
	return 0


func _check_drive_on_reach() -> int:
	var p = _boat(90.0, 0.48)
	var s0: float = p.speed
	for i in 240:
		p.step(1.0 / 60.0)
	print("reach speed ", p.knots(p.speed), " from ", p.knots(s0), " drive ", p.drive_n, " aws ", p.knots(p.aws), " awa ", rad_to_deg(p.awa), " point ", p.point_of_sail)
	if p.speed < 1.5:
		print("FAIL boat did not carry way on a reach")
		return 1
	if p.drive_n <= 0.0:
		print("FAIL reach drive not positive ", p.drive_n)
		return 1
	print("OK reach carries way")
	return 0


func _check_sheet_matters() -> int:
	var tight = _boat(45.0, 0.12)
	var eased = _boat(45.0, 0.85)
	for i in 180:
		tight.step(1.0 / 60.0)
		eased.step(1.0 / 60.0)
	print("close hauled tight ", tight.knots(tight.speed), " eased ", eased.knots(eased.speed), " tight luff ", tight.main_luff, " eased luff ", eased.main_luff)
	if eased.speed >= tight.speed and not eased.main_luff:
		print("FAIL eased sail on the beat should be slower or luffing")
		return 1
	print("OK sheet trim changes beat performance")
	return 0


func _check_current_drifts() -> int:
	var still = _boat(90.0, 0.48)
	var drift = _boat(90.0, 0.48)
	drift.current = Vector2(0.8, 0.0)
	for i in 180:
		still.step(1.0 / 60.0)
		drift.step(1.0 / 60.0)
	print("still x ", still.pos.x, " drift x ", drift.pos.x, " still sog ", still.sog, " drift sog ", drift.sog)
	if drift.pos.x <= still.pos.x + 1.0:
		print("FAIL current did not set the boat")
		return 1
	print("OK current sets the track")
	return 0


func _check_released_tiller_follows_load() -> int:
	var p = _boat(45.0, 0.16)
	p.helm_held = true
	for i in 180:
		p.helm_held = true
		p.step(1.0 / 60.0)
	var held: float = p.tiller
	var load: float = p.helm_load
	p.helm_held = false
	for i in 90:
		p.helm_held = false
		p.step(1.0 / 60.0)
	print("released tiller ", rad_to_deg(held), " -> ", rad_to_deg(p.tiller), " load was ", load, " heel ", rad_to_deg(p.heel), " weather ", p.weather_helm, " tack ", p.tack_side)
	if absf(p.tiller - held) < deg_to_rad(0.4):
		print("FAIL released tiller did not follow the rudder load")
		return 1
	print("OK released tiller follows hydrodynamic load")
	return 0


func _check_reverse_prop_walk() -> int:
	var p = BoatPhysicsScript.new()
	p.apply_scenario({
		"heading_deg": 90.0,
		"speed_kn": 0.2,
		"main_sheet": 0.7,
		"jib_sheet": 0.7,
		"wind_from_deg": 15.0,
		"wind_kn": 6.0,
		"current": Vector2.ZERO,
		"engine": true,
		"throttle": -0.85,
	})
	var h0: float = p.heading
	p.tiller = deg_to_rad(1.5)
	var peak := 0.0
	for i in 150:
		p.helm_held = false
		p.step(1.0 / 60.0)
		peak = maxf(peak, absf(p.tiller))
	print("reverse heading delta ", rad_to_deg(wrapf(p.heading - h0, -PI, PI)), " tiller ", rad_to_deg(p.tiller), " peak ", rad_to_deg(peak), " speed ", p.knots(p.speed), " load ", p.helm_load)
	if p.speed >= -0.2:
		print("FAIL reverse did not gather sternway")
		return 1
	if peak < deg_to_rad(6.0):
		print("FAIL released tiller did not run away in reverse")
		return 1
	# Right-handed prop in reverse walks the stern to port, bow to starboard.
	if wrapf(p.heading - h0, -PI, PI) <= deg_to_rad(1.0):
		print("FAIL reverse prop walk did not turn the bow to starboard")
		return 1
	print("OK reverse prop walk and tiller runaway")
	return 0


func _check_garda_default() -> int:
	var scenarios: Array = ScenariosScript.all()
	var first: Dictionary = scenarios[0]
	if float(first.wind_kn) < 12.0 or float(first.wind_kn) > 16.0:
		print("FAIL default breeze outside Alto Garda training range")
		return 1
	if str(first.name).find("Ora") < 0:
		print("FAIL default scenario is not the Alto Garda Ora")
		return 1
	print("OK default breeze is Alto Garda Ora")
	return 0


func _check_tiller_before_heading() -> int:
	# Input must move the tiller immediately; heading only after physics integrates rudder force.
	var p = _boat(90.0, 0.45)
	var h0: float = p.heading
	p.set_tiller_input(-deg_to_rad(20.0))
	if absf(p.tiller + deg_to_rad(20.0)) > deg_to_rad(0.2):
		print("FAIL tiller did not take input before step")
		return 1
	if absf(p.heading - h0) > 1e-9:
		print("FAIL heading changed from tiller input before physics step")
		return 1
	p.step(1.0 / 60.0)
	var after_one := absf(wrapf(p.heading - h0, -PI, PI))
	for i in 40:
		p.helm_held = true
		p.step(1.0 / 60.0)
	var after_many := absf(wrapf(p.heading - h0, -PI, PI))
	print("tiller-first: tiller ", rad_to_deg(p.tiller), " heading delta 1f ", rad_to_deg(after_one), " after ", rad_to_deg(after_many))
	if after_one >= after_many * 0.85 and after_many > deg_to_rad(2.0):
		print("FAIL heading did not lag the tiller")
		return 1
	if after_many < deg_to_rad(1.5):
		print("FAIL rudder physics did not turn the boat")
		return 1
	print("OK input moves tiller first; heading lags via rudder physics")
	return 0
