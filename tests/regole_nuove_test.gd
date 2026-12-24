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
	ok(inc >= 68, "almeno 68 incantesimi lanciabili")
	# dimensione su un personaggio: vulnerabilità +1
	var v0: int = g.vulnerabilita(p)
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
	# ritiro
	g.ritira()
	ok(g.s["fine"] == "ritiro", "ritiro")
	print("PASS: regole nuove" if errori == 0 else "ERRORI %d" % errori)
	quit()
