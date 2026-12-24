## godot --headless --path . --script res://tests/regole_nuove_test.gd
extends SceneTree
var errori := 0
func ok(c: bool, m: String) -> void:
	if not c:
		errori += 1
		print("FALLITO: ", m)
func _init() -> void:
	var g := Reame.new()
	g.nuova(5, "mago", ["nano"], 4321)
	var p: Dictionary = g.umano()
	var inc := 0
	for id in Dati.incantesimi:
		if str(Dati.incantesimi[id].get("eff", "")) != "": inc += 1
	print("incantesimi lanciabili: ", inc)
	ok(inc == 83, "tutti gli 83 incantesimi lanciabili")
	# dimensione su un personaggio: vulnerabilità +1
	var v0: int = g.vulnerabilita(p)
	g.s["dadi"] = [1]
	g.arcano.applica_effetto_giorno(p, p, "i_alter_size")
	ok(g.vulnerabilita(p) == mini(4, v0 + 1), "dimensione")
	# il mondo svanisce: sempre nascosto
	g.arcano.applica_effetto_giorno(p, p, "i_world_fades")
	p["nascosto"] = false
	g.fine_fase(p)
	ok(p["nascosto"], "svanito resta nascosto")
	# fischio: i mostri della tessera accorrono
	var t: int = g.tessera(p["dove"])
	var altra := ""
	for k in g.mappa.radure_tessera(t):
		if k != p["dove"]: altra = k
	var mid: String = g.s["mostri"].keys()[0]
	g.s["mostri"][mid]["dove"] = altra
	g.s["mostri"][mid]["morto"] = false
	g.arcano.lancia_istantaneo(p, p, "i_whistle_for_monsters")
	ok(g.s["mostri"][mid]["dove"] == p["dove"], "fischio")
	# meditazione: applica uno degli esiti della tabella
	g.s["dadi"] = [4]
	g.arcano.applica_effetto_giorno(p, p, "i_meditate")
	ok(g.arcano.effetto(p, "fase_*"), "meditazione energia")
	# scatena il potere: i segnalini magia diventano anche di combattimento
	g.arcano.applica_effetto_giorno(p, p, "i_unleash_power")
	g.combat.C = {"uso": {p["pid"]: {"usati": {}, "bersaglio": "", "sforzo": 0}}, "assegnati": {}}
	var om: Dictionary = g.combat._opzioni_mischia(p)
	var g_in_f := false
	for i in om["fight"]:
		if p["chits"][i]["tipo"] == "G": g_in_f = true
	ok(g_in_f, "magia come combattimento")
	# trasformazione di un mostro: diventa una rana senza attacco
	var mm: Dictionary = g.s["mostri"][mid]
	mm["forma"] = Arcano.FORME[5].duplicate()
	ok(str(g.combat._lato(mm)[0]) == "" and int(g.combat._lato(mm)[1]) == 3, "rana")
	# un personaggio trasformato in leone ha vulnerabilità Pesante
	p["effetti"].erase("dimensione")
	p["forma"] = Arcano.FORME[1].duplicate()
	ok(g.vulnerabilita(p) >= 3, "leone")
	p.erase("forma")
	# altera oggetto: il peso dell'arma cambia fino a domani
	var arma: Dictionary = g.arma_attiva(p)
	if not arma.is_empty():
		g.s["dadi"] = [5]
		g.arcano.applica_effetto_giorno(p, p, "i_alter_object")
		ok(g.peso_oggetto(arma) == 4, "arma tremenda")
	# ritiro
	g.ritira()
	ok(g.s["fine"] == "ritiro", "ritiro")
	print("PASS: regole nuove" if errori == 0 else "ERRORI %d" % errori)
	quit()
