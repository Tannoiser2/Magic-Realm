## Percorre tutto il tutorial guidato rispondendo come un giocatore diligente.
## Le risposte passano da main._rispondi (come i pulsanti), quindi un errore di validazione
## fermerebbe il tutorial: il test lo segnala con "FERMATO".
## xvfb-run godot --path . --resolution 1180x820 --script res://tests/tutorial_auto.gd
extends SceneTree
var main

func _initialize() -> void:
	if OS.get_environment("DIM") != "": root.size = Vector2i(int(OS.get_environment("DIM").split("x")[0]), int(OS.get_environment("DIM").split("x")[1]))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	_giro()

func _cerca_bottone(n: Node, testo: String) -> Button:
	for c in n.get_children():
		if c is Button and (c as Button).text == testo and (c as Button).is_visible_in_tree():
			return c
		var b := _cerca_bottone(c, testo)
		if b != null:
			return b
	return null

func _foto(nome: String) -> void:
	for k in 8: await process_frame
	root.get_viewport().get_texture().get_image().save_png("/tmp/tut_%s.png" % nome)

func _giro() -> void:
	for i in 10: await process_frame
	main._avvia_tutorial()
	var g = main.g
	var ultimo := -1
	var fermo := 0
	for giro in range(900):
		await process_frame
		var tut = main.tut
		if tut == null:
			print("TUTORIAL FINITO al giro ", giro)
			break
		var st: Dictionary = tut.corrente()
		var req: Dictionary = g.richiesta
		if tut.i == ultimo:
			fermo += 1
			if fermo > 300:
				print("FERMATO al passo ", tut.i, " richiesta ", req.get("tipo", ""), " attesa ", tut.in_attesa)
				await _foto("fermo")
				break
		else:
			fermo = 0
			ultimo = tut.i
		if st.get("tipo", "") == "ok" and not tut.in_attesa:
			print("OK  ", tut.i, " ", str(st["lez"]))
			for k in 3: await process_frame
			if main.modale.visible:
				var b := _cerca_bottone(main.box_modale, "Avanti")
				if b == null:
					print("FERMATO: nessun Avanti nella finestra al passo ", tut.i)
					await _foto("senza_avanti")
					break
				b.pressed.emit()
			else:
				tut.avanti()
			continue
		if req.is_empty():
			continue
		var u = g.umano()
		var x = null
		var t: String = req["tipo"]
		var testo: String = tut.testo()
		var mio: bool = not tut.in_attesa and (st.get("tipo") == "piano" and t == "piano" or st.get("tipo") == "risposta" and st.get("req") == t)
		if mio and t == "piano":
			if testo.find("Tocca sulla mappa la radura") >= 0:
				x = [{"a": "M", "dest": tut.dati["kA"]}, {"a": "M", "dest": tut.dati["kB"]}, {"a": "S"}]
			elif testo.find("NASCONDERSI come PRIMA") >= 0:
				x = [{"a": "H"}, {"a": "R"}]
			elif testo.find("Tocca ALLERTA") >= 0:
				x = [{"a": "A"}, {"a": "R"}]
			elif testo.find("due volte INCANTO") >= 0:
				x = [{"a": "E"}, {"a": "E"}]
			elif testo.find("radure evidenziate") >= 0:
				x = []
				for k in tut.dati["via"]:
					x.append({"a": "M", "dest": k})
				x.append({"a": "S"})
			elif testo.find("due volte COMMERCIO") >= 0:
				x = [{"a": "T"}, {"a": "T"}]
			elif testo.find("INGAGGIO") >= 0:
				x = [{"a": "HR"}]
			elif testo.find("RIPOSO") >= 0:
				x = [{"a": "R"}]
			else:
				x = [{"a": "S"}]
		elif mio:
			match t:
				"tabella": x = {"tabella": "saccheggia", "fonte": "s:" + tut.dati["sito_id"]} if testo.find("Saccheggia") >= 0 else {"tabella": "scruta", "radura": u["dove"]}
				"conferma": x = req["dati"].get("puo", true)
				"ingaggio": x = {"gruppo": "order"}
				"adesca": x = []
				"azione":
					if testo.find("Fuggi") >= 0:
						x = {"tipo": "fuga", "chit": req["dati"]["fuga"][0]}
					elif testo.find("Pace") >= 0:
						x = {}
						for z in req["dati"]["incantesimi"]:
							if z["inc"] == "i_peace":
								x = {"tipo": "incantesimo", "inc": "i_peace", "mezzo": 0, "bersaglio": tut.dati["lupo_id"]}
						if x.is_empty():
							print("FERMATO: Pace non lanciabile; incantesimi offerti: ", req["dati"]["incantesimi"])
							await _foto("pace")
							break
					else:
						x = {}
				"bersaglio": x = tut.dati["gob"] if testo.find("GOBLIN") >= 0 else ""
				"mischia":
					var f := -1
					var mv := -1
					for ci in req["dati"]["fight"]:
						if f < 0: f = ci
					for ci in req["dati"]["move"]:
						if mv < 0: mv = ci
					x = {"attacco": {"cerchio": "thrust", "chit": f}, "manovra": {"casella": "dodge", "chit": mv}, "scudo": "swing"}
					await _foto("mischia_%d" % tut.i)
				"incanto":
					var opz: Array = req["dati"]["opzioni"]
					for k in range(opz.size()):
						if opz[k]["tipo"] == "chit" and opz[k]["i"] == tut.dati["i4"]:
							x = k
				"incantesimo_sera": x = {}
				"commercio":
					if testo.find("VENDERE") >= 0:
						x = {"gruppo": "order", "tipo": "vendi", "oggetti": [tut.dati.get("tesoro_id", u["oggetti"][0]["id"])]}
					else:
						x = {"gruppo": "order", "tipo": "compra", "merce": 0}
			if t in ["azione", "adesca", "bersaglio", "incantesimo_sera", "commercio", "ingaggio", "conferma", "tabella"]:
				await _foto("%s_%d" % [t, tut.i])
		else:
			x = g.ia.decidi(u, t, req["dati"])
		print("RISP ", tut.i, " ", t, " -> ", str(x).substr(0, 90))
		var prima: int = tut.i
		main._rispondi(x)
		if mio and tut.i == prima and main.tut != null:
			print("FERMATO: la guida ha rifiutato la risposta al passo ", prima)
			break
	for r in g.log_righe.slice(max(0, g.log_righe.size() - 90)):
		print("   ", r[0])
	quit()
