class_name HelmHud
extends CanvasLayer

const BoatPhysicsScript := preload("res://scripts/boat_physics.gd")

var title: Label
var body: Label
var hint: Label
var help: Label
var menu: Label
var scenario_name := ""


func build() -> void:
	var panel := ColorRect.new()
	panel.color = Color(0.04, 0.08, 0.12, 0.62)
	panel.position = Vector2(16, 16)
	panel.size = Vector2(400, 500)
	add_child(panel)

	title = _label(Vector2(28, 22), 20, Color(0.95, 0.93, 0.86))
	title.text = "Simulatore di barra"
	body = _label(Vector2(28, 52), 15, Color(0.9, 0.93, 0.95))
	body.size = Vector2(340, 240)

	hint = _label(Vector2(28, 820), 16, Color(0.98, 0.94, 0.78))
	hint.size = Vector2(1100, 48)

	help = _label(Vector2(980, 20), 14, Color(0.92, 0.94, 0.96))
	help.size = Vector2(430, 260)
	help.text = """Comandi
← →  oppure  A D    barra
Q E    scotta randa (lasca / cazza)
Z C    scotta fiocco
1–9 e 0  scenari
R      riparti dallo scenario
H      mostra o nascondi i comandi
Spazio tiene la barra senza muoverla
Mouse: trascina per tenere e muovere la barra
F avanti, B retromarcia, N folle
Gamepad: stick sinistro

I tasti muovono l'estremità della barra (mani), non la prua.
Spingi / tira la barra verso di te o via da te (moto trasversale).
La barra è l'opposto del volante: barra a sinistra (babordo) → prua a dritta.
Il perno (testa del timone) è a poppa, fuori campo; entrambe le mani sull'estremità libera.
Siedi sempre sopravento, mai a cavalcioni sulla barra.
In virata passi sull'altro sopravento.
Se lasci la barra, segue il carico del timone."""

	menu = _label(Vector2(28, 540), 14, Color(0.85, 0.9, 0.94))
	menu.size = Vector2(460, 250)


func _label(pos: Vector2, size: int, color: Color) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("outline_size", 4)
	add_child(l)
	return l


func refresh(phys: BoatPhysicsScript, scenario: String, scenarios: Array[Dictionary], index: int) -> void:
	scenario_name = scenario
	var wind_from := fposmod(rad_to_deg(phys.wind_from), 360.0)
	var hdg := fposmod(rad_to_deg(phys.heading), 360.0)
	var cog := fposmod(rad_to_deg(phys.cog), 360.0)
	var side := "sopravento a dritta" if phys.windward_is_starboard() else "sopravento a sinistra"
	var helm := "orziera" if phys.weather_helm > 0.2 else ("poggera" if phys.weather_helm < -0.1 else "neutra")
	var hold := "tenuta" if phys.helm_held else "libera"
	var trim_m := "fileggia" if phys.main_luff else ("stallata" if phys.main_stall else "portante")
	var trim_j := "fileggia" if phys.jib_luff else ("stallata" if phys.jib_stall else "portante")
	body.text = """%s
Andatura: %s
%s · %s

Velocità sull'acqua  %.1f kn
Velocità sul fondo   %.1f kn
Prua  %03.0f°    Rotta  %03.0f°

Vento reale     da %03.0f°   %.1f kn
Vento apparente %.0f°   %.1f kn
Corrente        %.1f kn

Barra  %+.0f°     Timone  %+.0f°   %s
Carico  %s
Sbandamento  %.0f°     Scarroccio  %.1f°
Barra %s
%s

Randa  %s   scotta %.0f%%
Fiocco %s   scotta %.0f%%""" % [
		scenario,
		phys.point_of_sail,
		phys.mura_label(),
		side,
		phys.knots(phys.speed),
		phys.knots(phys.sog),
		hdg,
		cog,
		wind_from,
		phys.knots(phys.tws),
		rad_to_deg(phys.awa),
		phys.knots(phys.aws),
		phys.knots(phys.current.length()),
		rad_to_deg(phys.tiller),
		rad_to_deg(phys.rudder),
		hold,
		phys.helm_load_label(),
		rad_to_deg(phys.heel),
		rad_to_deg(phys.leeway),
		helm,
		phys.gear_label(),
		trim_m,
		phys.main_sheet * 100.0,
		trim_j,
		phys.jib_sheet * 100.0,
	]
	hint.text = phys.hint
	var lines := "Scenari\n"
	for i in scenarios.size():
		var mark := "▸ " if i == index else "   "
		var key := str(i + 1) if i < 9 else "0"
		lines += "%s%s  %s\n" % [mark, key, scenarios[i].name]
	menu.text = lines


func set_help_visible(v: bool) -> void:
	help.visible = v
