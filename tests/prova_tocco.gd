extends Node
## Prova dei gesti con le dita sulla mappa:
## la rotazione segue le dita, due dita inclinano la vista 3D, la mappa non salta quando si staccano le dita.

var errori := 0
var invia: Callable

func controlla(ok: bool, cosa: String) -> void:
	print(("OK    " if ok else "ERRORE ") + cosa)
	if not ok:
		errori += 1

func tocca(i: int, p: Vector2, giu: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	invia.call(e)

func trascina(i: int, da: Vector2, a: Vector2) -> void:
	# a piccoli passi, come le dita vere
	var passi := 10
	for k in passi:
		var e := InputEventScreenDrag.new()
		e.index = i
		var p0 := da.lerp(a, float(k) / passi)
		var p1 := da.lerp(a, float(k + 1) / passi)
		e.position = p1
		e.relative = p1 - p0
		invia.call(e)

## due dita che girano insieme attorno al loro centro (il punto medio resta fermo: niente spostamento)
func gira_due(c: Vector2, a: Vector2, b: Vector2, gradi: float) -> void:
	var passi := 10
	for k in passi:
		for coppia in [[0, a], [1, b]]:
			var e := InputEventScreenDrag.new()
			e.index = coppia[0]
			var p0 := ruota_intorno(c, coppia[1], gradi * k / passi)
			var p1 := ruota_intorno(c, coppia[1], gradi * (k + 1) / passi)
			e.position = p1
			e.relative = p1 - p0
			invia.call(e)

## due dita che salgono insieme di 100 px
func sali_due(c: Vector2) -> void:
	tocca(0, c + Vector2(-120, 100), true)
	tocca(1, c + Vector2(120, 100), true)
	trascina(0, c + Vector2(-120, 100), c + Vector2(-120, 0))
	trascina(1, c + Vector2(120, 100), c + Vector2(120, 0))
	tocca(0, c + Vector2(-120, 0), false)
	tocca(1, c + Vector2(120, 0), false)

## pizzico: le dita si allontanano
func pizzico(c: Vector2) -> void:
	tocca(0, c + Vector2(-100, 0), true)
	tocca(1, c + Vector2(100, 0), true)
	trascina(0, c + Vector2(-100, 0), c + Vector2(-160, 0))
	tocca(0, c + Vector2(-160, 0), false)
	tocca(1, c + Vector2(100, 0), false)

func ruota_intorno(c: Vector2, p: Vector2, gradi: float) -> Vector2:
	return c + (p - c).rotated(deg_to_rad(gradi))

func fine() -> void:
	print("PROVA TOCCO: ", "tutto a posto" if errori == 0 else "%d errori" % errori)
	get_tree().quit(1 if errori > 0 else 0)

## godot --headless --path . tests/prova_tocco.tscn
func _ready() -> void:
	var m: Node = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(m)
	await get_tree().process_frame
	await get_tree().process_frame
	m.menu.visible = false
	m._aggiorna_camera()
	invia = func(e): m._unhandled_input(e)
	var c := Vector2(get_viewport().get_visible_rect().size) / 2.0
	var terra: Vector3 = m.bersaglio_cam + Vector3(1.5, 0, 0.7)
	var s0: Vector2 = m.cam.unproject_position(terra)
	var a := c + Vector2(-150, 0)
	var b := c + Vector2(150, 0)
	tocca(0, a, true)
	tocca(1, b, true)
	gira_due(c, a, b, 20)
	var s1: Vector2 = m.cam.unproject_position(terra)
	var giro := (s0 - c).angle_to(s1 - c)
	controlla(giro > 0.05, "la mappa gira nello stesso verso delle dita (%.1f gradi)" % rad_to_deg(giro))
	tocca(0, ruota_intorno(c, a, 20), false)
	var cam_prima: Vector3 = m.cam.global_transform.origin
	b = ruota_intorno(c, b, 20)
	trascina(1, b, b + Vector2(-90, 120))
	controlla(m.cam.global_transform.origin.distance_to(cam_prima) < 0.0001, "staccando un dito la mappa non salta")
	tocca(1, b + Vector2(-90, 120), false)
	var t0: Vector3 = m.bersaglio_cam
	tocca(0, c, true)
	trascina(0, c, c + Vector2(120, -80))
	tocca(0, c + Vector2(120, -80), false)
	controlla(m.bersaglio_cam.distance_to(t0) > 0.5, "un dito sposta la mappa")
	var d0: float = m.distanza
	pizzico(c)
	controlla(m.distanza < d0 * 0.85, "il pizzico ingrandisce (distanza %.1f -> %.1f)" % [d0, m.distanza])
	var pi0: float = m.pitch
	sali_due(c)
	# pitch negativo: piu' vicino a zero = camera piu' bassa e radente
	controlla(absf(m.pitch - pi0) > 0.1 and absf(m.pitch) < absf(pi0), "due dita che salgono insieme inclinano la vista (pitch %.2f -> %.2f)" % [pi0, m.pitch])
	fine()
