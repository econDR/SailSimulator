class_name BoatPhysics
extends RefCounted

## Educational sailing model for an ~11 m fractional sloop.
## World plane: x = east, y = north. Heading is compass radians:
## 0 = north, clockwise positive.
## Speeds inside the model are m/s. HUD converts to knots.
##
## Tiller sense (teaching point):
## tiller to port (negative) moves the rudder trailing edge to starboard,
## which turns the bow to starboard.

const KN := 0.514444
const RHO_AIR := 1.225
const MASS := 5400.0
## Higher yaw inertia so the bow lags the tiller: teaching point for control coupling.
const YAW_INERTIA := 42000.0
const LOA := 11.2
const MAIN_AREA := 27.5
const JIB_AREA := 21.0

## Tunable coefficients. Raise drive_gain for more speed, helm_weather for stronger weather helm.
var drive_gain := 1.0
var helm_weather := 1.0
var rudder_gain := 1.0
## Rudder torque felt at the tiller. Higher makes the free tiller move faster.
var tiller_load_gain := 1.0
var tiller_inertia := 0.55
var tiller_damping := 1.15
## Right-handed propeller: clockwise when seen from astern and going ahead.
var prop_hand := 1.0

var pos := Vector2.ZERO
var heading := 0.0
var speed := 0.0
var sway := 0.0
var yaw_rate := 0.0
var heel := 0.0
var heel_rate := 0.0
var leeway := 0.0

## Positive tiller angle = tiller moved to starboard, radians.
var tiller := 0.0
var tiller_rate := 0.0
## True while the helmsman is holding the tiller. When false, the load moves it.
var helm_held := true
## Signed load felt by the helmsman. Positive pushes the tiller toward starboard.
var helm_load := 0.0
var rudder := 0.0
var engine := false
## -1 reverse, 0 neutral, +1 ahead.
var throttle := 0.0
var prop_wash := 0.0
var main_sheet := 0.2
var jib_sheet := 0.18

var wind_from := 0.0
var wind_speed := 6.0
var current := Vector2.ZERO

var twa := 0.0
var awa := 0.0
var aws := 0.0
var tws := 0.0
var main_aoa := 0.0
var jib_aoa := 0.0
var main_luff := false
var jib_luff := false
var main_stall := false
var jib_stall := false
var drive_n := 0.0
var side_n := 0.0
var helm_moment := 0.0
var weather_helm := 0.0
var sog := 0.0
var cog := 0.0
var tack_side := 1.0
var in_irons := false
var point_of_sail := "Bolina stretta"
var hint := ""

var _sail_side := -1.0


func apply_scenario(s: Dictionary) -> void:
	pos = Vector2(0.0, 0.0)
	heading = deg_to_rad(float(s.heading_deg))
	speed = float(s.speed_kn) * KN
	sway = 0.0
	yaw_rate = 0.0
	heel = 0.0
	heel_rate = 0.0
	leeway = 0.0
	tiller = 0.0
	tiller_rate = 0.0
	helm_held = true
	helm_load = 0.0
	rudder = 0.0
	engine = bool(s.get("engine", false))
	throttle = float(s.get("throttle", 0.0))
	prop_wash = 0.0
	main_sheet = float(s.main_sheet)
	jib_sheet = float(s.jib_sheet)
	wind_from = deg_to_rad(float(s.wind_from_deg))
	wind_speed = float(s.wind_kn) * KN
	current = s.current
	_sail_side = -1.0
	tack_side = 1.0


func set_tiller_input(delta_rad: float) -> void:
	helm_held = true
	tiller = clampf(tiller + delta_rad, deg_to_rad(-34.0), deg_to_rad(34.0))
	tiller_rate = 0.0


func set_throttle(value: float) -> void:
	engine = true
	throttle = clampf(value, -1.0, 1.0)


func nudge_main(delta: float) -> void:
	main_sheet = clampf(main_sheet + delta, 0.0, 1.0)


func nudge_jib(delta: float) -> void:
	jib_sheet = clampf(jib_sheet + delta, 0.0, 1.0)


func step(dt: float) -> void:
	_update_prop(dt)
	_update_free_tiller(dt)
	# Direct linkage: tiller to starboard puts the rudder trailing edge to port.
	rudder = -tiller

	var fwd := Vector2(sin(heading), cos(heading))
	var stbd := Vector2(cos(heading), -sin(heading))
	var vel_water := fwd * speed + stbd * sway
	var vel_ground := vel_water + current

	# True wind: air velocity over ground. Meteorological direction is where it comes FROM.
	var air_vel := Vector2(-sin(wind_from), -cos(wind_from)) * wind_speed
	var apparent := air_vel - vel_ground
	aws = apparent.length()
	tws = wind_speed

	var wind_from_vec := -apparent
	if wind_from_vec.length() < 0.05:
		wind_from_vec = Vector2(-sin(wind_from), -cos(wind_from))
	var wind_from_heading := atan2(wind_from_vec.x, wind_from_vec.y)
	awa = wrapf(wind_from_heading - heading, -PI, PI)

	var true_from_vec := Vector2(sin(wind_from), cos(wind_from))
	var true_from_heading := atan2(true_from_vec.x, true_from_vec.y)
	twa = wrapf(true_from_heading - heading, -PI, PI)

	if absf(awa) > deg_to_rad(8.0):
		tack_side = signf(awa)
		var want_side := -tack_side
		_sail_side = lerpf(_sail_side, want_side, clampf(dt * 4.0, 0.0, 1.0))
		if absf(_sail_side) < 0.15:
			_sail_side = want_side * 0.15

	var main := _sail_force(main_sheet, MAIN_AREA, true)
	var jib := _sail_force(jib_sheet, JIB_AREA, false)
	main_aoa = main.aoa
	jib_aoa = jib.aoa
	main_luff = main.luff
	jib_luff = jib.luff
	main_stall = main.stall
	jib_stall = jib.stall

	var main_force: Vector2 = main.force
	var jib_force: Vector2 = jib.force
	var force: Vector2 = main_force + jib_force
	drive_n = force.dot(fwd) * drive_gain
	side_n = force.dot(stbd)

	var sog_vec := vel_ground
	sog = sog_vec.length()
	cog = atan2(sog_vec.x, sog_vec.y) if sog > 0.05 else heading

	# Hull resistance grows quickly near displacement speed.
	var hull_speed := 3.9
	var drag := 180.0 * speed * absf(speed) + 55.0 * speed
	if absf(speed) > hull_speed * 0.72:
		drag += 420.0 * pow(absf(speed) - hull_speed * 0.72, 2.0) * signf(speed)
	var thrust := 0.0
	if engine:
		thrust = throttle * (5200.0 if throttle >= 0.0 else 3800.0)
	var accel := (drive_n + thrust - drag) / MASS
	speed += accel * dt
	speed = clampf(speed, -2.2, hull_speed * 1.08)

	# Leeway from side force against keel lift, which needs speed.
	var keel := 9000.0 * speed * absf(speed) + 400.0
	var sway_target := clampf(side_n / keel, -1.4, 1.4)
	sway = lerpf(sway, sway_target, clampf(dt * 1.6, 0.0, 1.0))
	leeway = atan2(sway, maxf(absf(speed), 0.3))

	# Heel: side force heeling the boat to leeward, righting moment rises with heel.
	var target_heel := clampf(-side_n / 14500.0, deg_to_rad(-38.0), deg_to_rad(38.0))
	var heel_acc := (target_heel - heel) * 3.4 - heel_rate * 2.2
	heel_rate += heel_acc * dt
	heel += heel_rate * dt
	heel = clampf(heel, deg_to_rad(-42.0), deg_to_rad(42.0))

	# Rudder needs flow. Positive rudder (trailing edge starboard) yaws to starboard.
	# Flow past the rudder includes prop wash, so the engine still gives steerage.
	var flow := speed + prop_wash
	var rudder_force := rudder_gain * 2100.0 * flow * absf(flow) * sin(rudder * 1.15)
	var yaw_torque := rudder_force * 4.6
	yaw_torque += _prop_walk_torque()

	# Weather helm: heeled boat wants to round up, toward the wind.
	# Extra main drive aft of the keel adds weather helm; extra jib reduces it.
	var main_drive: float = main.drive
	var jib_drive: float = jib.drive
	var balance: float = main_drive - jib_drive * 0.85
	weather_helm = helm_weather * (absf(heel) * 1.35 + clampf(balance / 1800.0, -0.4, 0.8))
	weather_helm = clampf(weather_helm, -0.55, 1.4)
	var weather_torque := weather_helm * tack_side * (900.0 + absf(side_n) * 0.08)
	yaw_torque += weather_torque
	helm_moment = weather_torque - rudder_force * 4.6

	yaw_torque -= yaw_rate * (14000.0 + absf(speed) * 3500.0)
	yaw_rate += (yaw_torque / YAW_INERTIA) * dt
	yaw_rate = clampf(yaw_rate, -0.55, 0.55)
	heading = wrapf(heading + yaw_rate * dt, -PI, PI)

	pos += vel_ground * dt

	_refresh_helm_load()
	in_irons = absf(twa) < deg_to_rad(32.0) and speed < 1.6 and not engine
	point_of_sail = _point_name(absf(rad_to_deg(twa)))
	if engine and throttle < -0.1:
		point_of_sail = "Retromarcia"
	elif engine and throttle > 0.1:
		point_of_sail = "Marcia avanti"
	hint = _hint()


func _update_prop(dt: float) -> void:
	if not engine or absf(throttle) < 0.05:
		prop_wash = lerpf(prop_wash, 0.0, clampf(dt * 3.0, 0.0, 1.0))
		return
	# Ahead wash runs aft over the rudder and adds steerage.
	# Astern wash is weaker and strikes the rudder from behind.
	var target := throttle * (2.4 if throttle > 0.0 else 1.5)
	prop_wash = lerpf(prop_wash, target, clampf(dt * 2.5, 0.0, 1.0))


func _prop_walk_torque() -> float:
	if not engine or absf(throttle) < 0.05:
		return 0.0
	# Right-handed prop in reverse walks the stern to port, so the bow goes to starboard.
	# Ahead, the walk is weaker and the opposite way.
	if throttle < 0.0:
		return prop_hand * 4200.0 * absf(throttle)
	return -prop_hand * 700.0 * throttle


func _rudder_flow() -> Dictionary:
	# Water velocity relative to the hull, plus prop wash along the keel.
	var along := speed + prop_wash
	var lateral := sway - yaw_rate * 4.2
	if engine and throttle < -0.05:
		# Reverse swirl of a right-handed prop loads the starboard face and walks the stern to port.
		lateral += prop_hand * 0.55 * absf(throttle)
	var flow_speed := sqrt(along * along + lateral * lateral)
	return {"along": along, "lateral": lateral, "speed": flow_speed}


func _refresh_helm_load() -> void:
	var flow := _rudder_flow()
	var along: float = flow.along
	var lateral: float = flow.lateral
	var flow_speed: float = flow.speed
	var q := flow_speed * flow_speed
	# Inflow angle relative to the centerline. Ahead, water arrives from the bow.
	var inflow := 0.0
	if flow_speed > 0.05:
		if along >= 0.0:
			inflow = atan2(lateral, maxf(along, 0.05))
		else:
			inflow = atan2(lateral, minf(along, -0.05))
	var aoa := rudder - inflow
	# Ahead, the blade is stable: torque turns the rudder toward the flow, which
	# moves the tiller the other way. Astern, the same blade is unstable and runs away.
	var stable := 1.0 if along >= 0.0 else -1.15
	var rudder_torque := -stable * q * sin(clampf(aoa, -1.2, 1.2)) * 0.085
	# Linkage: rudder = -tiller, so a torque that decreases rudder angle increases tiller angle.
	var tiller_torque := -rudder_torque
	# Weather helm is felt as a pull toward leeward. Releasing it lets the boat round up.
	var weather_pull := 0.0
	if weather_helm > 0.0:
		weather_pull = -tack_side * weather_helm * q * 0.012
	elif weather_helm < 0.0:
		weather_pull = tack_side * absf(weather_helm) * q * 0.008
	# Sailing loads are scaled up so a released tiller moves at a readable pace.
	helm_load = (tiller_torque + weather_pull) * tiller_load_gain * 220.0
	if along < 0.0 and engine and throttle < -0.05:
		# Prop walk bias so a centered tiller still starts to run away in reverse.
		helm_load += prop_hand * 0.35 * absf(throttle) * maxf(q, 0.4)


func _update_free_tiller(dt: float) -> void:
	_refresh_helm_load()
	if helm_held:
		tiller_rate = 0.0
		return
	var accel := helm_load / maxf(tiller_inertia, 0.05) - tiller_rate * tiller_damping
	tiller_rate += accel * dt
	tiller_rate = clampf(tiller_rate, deg_to_rad(-42.0), deg_to_rad(42.0))
	tiller += tiller_rate * dt
	var limit := deg_to_rad(34.0)
	if tiller > limit:
		tiller = limit
		tiller_rate = minf(tiller_rate, 0.0)
	elif tiller < -limit:
		tiller = -limit
		tiller_rate = maxf(tiller_rate, 0.0)


func helm_load_label() -> String:
	if absf(helm_load) < 0.04:
		return "leggero"
	if helm_load > 0.0:
		return "tira a dritta %.2f" % helm_load
	return "tira a sinistra %.2f" % absf(helm_load)


func gear_label() -> String:
	if not engine:
		return "motore spento"
	if throttle > 0.1:
		return "motore, marcia avanti"
	if throttle < -0.1:
		return "motore, retromarcia, elica destrorsa"
	return "motore, folle"


func _sail_force(sheet: float, area: float, is_main: bool) -> Dictionary:
	var boom := deg_to_rad(lerpf(5.0, 82.0 if is_main else 74.0, sheet))
	var abs_awa := absf(awa)
	var aoa := abs_awa - boom
	var q := 0.5 * RHO_AIR * aws * aws * area
	var luff := false
	var stall := false
	var lift := 0.0
	var drag := 0.0

	if abs_awa < deg_to_rad(28.0):
		luff = true
		lift = 0.05
		drag = 0.18
	elif abs_awa > deg_to_rad(125.0):
		# Downwind: drag rises as the sail is eased square to the flow, within sheet range.
		var square := clampf(1.0 - absf(aoa) / deg_to_rad(70.0), 0.15, 1.0)
		lift = 0.25
		drag = 0.85 + 0.7 * square
		if sheet < 0.45:
			stall = true
			drag *= 0.72
	else:
		if aoa < deg_to_rad(4.5):
			luff = true
			lift = 0.12
			drag = 0.22
		elif aoa > deg_to_rad(19.0):
			stall = true
			var over := clampf((aoa - deg_to_rad(19.0)) / deg_to_rad(25.0), 0.0, 1.0)
			lift = lerpf(1.15, 0.45, over)
			drag = lerpf(0.28, 0.95, over)
		else:
			var a := clampf(aoa / deg_to_rad(16.0), 0.0, 1.0)
			lift = 0.35 + 1.15 * sin(a * PI * 0.5)
			drag = 0.08 + 0.22 * a * a

	var lift_n := q * lift
	var drag_n := q * drag
	# Apparent wind flow direction (where the air goes), world frame.
	var flow_dir := Vector2.ZERO
	if aws > 0.05:
		var air_vel := Vector2(-sin(wind_from), -cos(wind_from)) * wind_speed
		var fwd := Vector2(sin(heading), cos(heading))
		var stbd := Vector2(cos(heading), -sin(heading))
		var vel_ground := fwd * speed + stbd * sway + current
		flow_dir = (air_vel - vel_ground).normalized()
	else:
		flow_dir = Vector2(sin(heading), cos(heading))

	var lift_dir := Vector2(-flow_dir.y, flow_dir.x)
	# Lift points toward the leeward side of the flow.
	var fwd2 := Vector2(sin(heading), cos(heading))
	var stbd2 := Vector2(cos(heading), -sin(heading))
	if lift_dir.dot(stbd2) * tack_side < 0.0:
		lift_dir = -lift_dir
	# Drive should generally push the boat forward when sails are working.
	var force := lift_dir * lift_n + flow_dir * drag_n
	if force.dot(fwd2) < 0.0 and not luff:
		force = lift_dir * lift_n - flow_dir * drag_n * 0.15
		if force.dot(fwd2) < 0.0:
			force = fwd2 * (lift_n * 0.35 + drag_n * 0.25) + stbd2 * signf(-tack_side) * lift_n * 0.45

	return {
		"force": force,
		"drive": force.dot(fwd2),
		"aoa": aoa,
		"luff": luff,
		"stall": stall,
	}


func _point_name(twa_deg: float) -> String:
	if twa_deg < 32.0:
		return "Prua al vento"
	if twa_deg < 50.0:
		return "Bolina stretta"
	if twa_deg < 72.0:
		return "Bolina larga"
	if twa_deg < 105.0:
		return "Traverso"
	if twa_deg < 145.0:
		return "Lasco"
	if twa_deg < 168.0:
		return "Gran lasco"
	return "Poppa"


func _hint() -> String:
	if engine and throttle < -0.1:
		return "Retromarcia, elica destrorsa: la poppa scarroccia a sinistra. Se lasci la barra, il carico la porta via."
	if not helm_held and absf(helm_load) > 0.08:
		return "Barra libera: segue il carico del timone. Riprendila con le frecce o il mouse."
	if in_irons:
		return "Sei in filo. Poggia con la barra e riprendi abbrivio, poi orza."
	if main_luff and absf(twa) < deg_to_rad(80.0):
		return "Randa che fileggia: cazza la scotta, oppure poggia un poco."
	if jib_luff and absf(twa) < deg_to_rad(80.0):
		return "Fiocco che fileggia: cazza il fiocco, oppure poggia."
	if main_stall and absf(awa) < deg_to_rad(120.0):
		return "Randa stallata: lasca un poco la scotta, o orza se sei troppo poggiato."
	if weather_helm > 0.55:
		return "Barra orziera: porta la barra sopravento per tenere la rotta."
	if weather_helm < -0.12:
		return "Barra poggera: la prua tende a poggiare. Controlla il bilanciamento randa/fiocco."
	if absf(heel) > deg_to_rad(28.0):
		return "Molto sbandamento: lasca un poco, o orza per ridurre la forza laterale."
	return "Barra a sinistra: il timone va a dritta e la prua accosta a dritta."


func knots(ms: float) -> float:
	return ms / KN


func mura_label() -> String:
	if absf(awa) < deg_to_rad(12.0):
		return "in virata"
	return "mure a dritta" if tack_side > 0.0 else "mure a sinistra"


func windward_is_starboard() -> bool:
	return tack_side > 0.0


func sail_side() -> float:
	return _sail_side
