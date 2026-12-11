extends SceneTree

## Headless checks for tiller sense, wind drive, and tack seating.


func _init() -> void:
	var failed := 0
	failed += _check_tiller_sense()
	failed += _check_drive_on_reach()
	failed += _check_sheet_matters()
	failed += _check_current_drifts()
	if failed == 0:
		print("PHYSICS_OK")
		quit(0)
	else:
		print("PHYSICS_FAIL ", failed)
		quit(1)


func _boat(heading_deg: float, sheet: float) -> BoatPhysics:
	var p := BoatPhysics.new()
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
	var p := _boat(90.0, 0.45)
	var h0 := p.heading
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
	var p := _boat(90.0, 0.48)
	var s0 := p.speed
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
	var tight := _boat(45.0, 0.12)
	var eased := _boat(45.0, 0.85)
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
	var still := _boat(90.0, 0.48)
	var drift := _boat(90.0, 0.48)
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
