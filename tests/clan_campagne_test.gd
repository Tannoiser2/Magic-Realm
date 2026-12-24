## godot --headless --path . --script res://tests/clan_campagne_test.gd
extends SceneTree
var errori := 0
func ok(c: bool, m: String) -> void:
	if not c:
		errori += 1
		print("FALLITO: ", m)
func _init() -> void:
	var g := Reame.new()
	g.nuova(6, "amazzone", ["nano"], 2468)
	var p: Dictionary = g.umano()
	# clan: uccidere un soldato peggiora i rapporti con tutto il clan 1
	var prima: int = g.nativi.rapporto(p, "guard")
	var sold: String = g.s["nativi"]["soldiers"]["membri"][0]
	g.nativi.uccisione(p, g.s["mostri"][sold])
	ok(g.nativi.rapporto(p, "soldiers") == -2, "gruppo ucciso nemico")
	ok(g.nativi.rapporto(p, "guard") == clampi(prima - 1, -2, 2), "clan peggiora")
	ok(Nativi.clan_di("mages").has("conjurors"), "clan 4")
	# campagna Pillage: Bashkar alleati, Pattuglia e Soldati nemici
	p["noto"] = 30
	for id in g.s["nativi"]["patrol"]["membri"] + g.s["nativi"]["soldiers"]["membri"]:
		g.s["mostri"][id]["dove"] = p["dove"]
		g.s["mostri"][id]["morto"] = false
	ok(g.viaggi.puo_campagna(p, "pillage"), "si può prendere")
	g.viaggi._prendi_campagna(p, "pillage")
	ok(int(p["noto"]) == 20, "costo pagato")
	ok(g.nativi.rapporto(p, "bashkars") == 2 and g.nativi.rapporto(p, "patrol") == -2, "soci e nemici")
	for id in g.s["nativi"]["patrol"]["membri"] + g.s["nativi"]["soldiers"]["membri"]:
		g.s["mostri"][id]["morto"] = true
		g.s["mostri"][id]["dove"] = ""
	g.viaggi.controlla_campagna(p)
	ok(p.get("campagna", {}).is_empty() and int(p["noto"]) == 30, "campagna completata e costo restituito")
	# incantatori nativi: i Maghi attaccano con un proiettile, ingaggiati danno il viola
	var mago: String = g.s["nativi"]["mages"]["membri"][0]
	ok(str(Dati.tipo_mostro(g.s["mostri"][mago]["tipo"])["chiaro"][0]) == "L3***", "attacco dei maghi")
	g.s["nativi"]["mages"]["ingaggio"] = p["pid"]
	g.s["mostri"][mago]["dove"] = p["dove"]
	g.s["mostri"][mago]["morto"] = false
	ok("purple" in g.arcano.colori_ingaggiati(p), "colore dei maghi ingaggiati")
	print("PASS: clan, campagne e incantatori nativi" if errori == 0 else "ERRORI %d" % errori)
	quit()
