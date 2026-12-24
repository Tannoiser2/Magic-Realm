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
	# capi ingaggiati a guardia: saccheggiano da soli
	var sito_id := ""
	for x in Dati.segnalini:
		if Dati.segnalini[x]["tipo"] == "sito" and g.s["siti_tesori"].has(str(Dati.segnalini[x]["nome_base"]).to_lower()):
			sito_id = x
			break
	var nome_s: String = str(Dati.segnalini[sito_id]["nome_base"]).to_lower()
	var tt := -1
	for t in range(40):
		if sito_id in g.s["tessere"][str(t)]["rossi"]: tt = t
	if tt >= 0:
		var kk: String = Mappa.chiave(tt, int(Dati.segnalini[sito_id]["radura"]))
		g.s["nativi"]["order"]["ingaggio"] = p["pid"]
		g.s["nativi"]["order"]["resta"] = true
		for id in g.s["nativi"]["order"]["membri"]:
			g.s["mostri"][id]["dove"] = kk
			g.s["mostri"][id]["morto"] = false
		p["siti"].append(sito_id)
		g.s["siti_tesori"][nome_s]["aperto"] = true
		g.s["siti_tesori"][nome_s]["carte"] = ["t_lucky_charm", "t_lucky_charm", "t_lucky_charm", "t_lucky_charm", "t_lucky_charm", "t_lucky_charm"]
		var n0: int = p["oggetti"].size()
		g.nativi.lavoro_ingaggiati()
		ok(p["oggetti"].size() == n0 + 1, "i nativi a guardia saccheggiano")
	print("PASS: clan, campagne e incantatori nativi" if errori == 0 else "ERRORI %d" % errori)
	quit()
