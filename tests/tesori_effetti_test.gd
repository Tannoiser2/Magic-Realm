## godot --headless --path . --script res://tests/tesori_effetti_test.gd
extends SceneTree
var errori := 0

func ok(c: bool, m: String) -> void:
	if not c:
		errori += 1
		print("FALLITO: ", m)

func _dai(g, p: Dictionary, id: String) -> Dictionary:
	var o := {"id": id, "attivo": false, "allerta": false, "danno": 0}
	p["oggetti"].append(o)
	g.arcano._attiva_nuovo(p, o)
	return o

func _init() -> void:
	var g := Reame.new()
	g.nuova(5, "amazzone", ["nano"], 999)
	var p: Dictionary = g.umano()
	for id in Dati.tesori:
		ok(Arcano.descrivi_tesoro(id).find("Nessun effetto speciale") < 0, "senza effetto " + id)
	var o := _dai(g, p, "t_draught_of_speed")
	ok(not o["attivo"], "pozione inattiva all'inizio")
	g.combat._attiva(p, "t_draught_of_speed")
	ok(o["attivo"] and o.get("usata", false), "pozione usata")
	for c in p["chits"]:
		if c["tipo"] in ["M", "F"]:
			ok(g.vel_chit(p, c) == [4, 3, 2][int(c["sforzi"])], "velocità " + str(c))
	print("prima di mezzanotte")
	await g.mezzanotte()
	ok(not (o in p["oggetti"]), "pozione svanita")
	var u := _dai(g, p, "t_ointment_of_steel")
	g.combat._attiva(p, "t_ointment_of_steel")
	g.combat.C = {"magia": {}}
	ok(g.combat._armatura_colpita(p, "smash") == u, "unguento ferma il colpo")
	ok(g.peso_oggetto(u) == 4, "unguento tremendo")
	var gid: String = g.s["nativi"].keys()[0]
	var prima: int = g.nativi.rapporto(p, gid)
	_dai(g, p, "t_bard_s_lute")
	ok(g.nativi.rapporto(p, gid) == clampi(prima + 1, -2, 2), "liuto")
	p["chits"][0]["stato"] = "f"
	_dai(g, p, "t_withered_claw")
	ok(g.arcano.usa(p, "t_withered_claw"), "artiglio usato")
	ok(p["chits"][0]["stato"] == "a", "artiglio riposa")
	print("PASS: effetti dei tesori" if errori == 0 else "ERRORI: %d" % errori)
	quit()
