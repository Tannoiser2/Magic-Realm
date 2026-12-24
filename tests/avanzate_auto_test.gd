## Partite automatiche con tutte le regole avanzate attive (nessun errore di script)
extends SceneTree
func _init() -> void:
	var ok := true
	for seme in [7, 8]:
		var g := Reame.new()
		g.auto_umano = true
		g.nuova(6, "mago", ["capitano", "amazzone", "nano"], seme)
		g.s["avanzate"] = Reame.REGOLE_AVANZATE.map(func(x): return x[0])
		g.s["giorni_max"] = 30
		g.s["prova"] = true
		await g.gioca()
		var gravi := 0
		for r in g.log_righe:
			if str(r[0]).find("ferita grave") >= 0: gravi += 1
		print("seme %d: %s giorno %d, ferite gravi %d" % [seme, g.s["fine"], g.s["giorno"], gravi])
	print("PASS: regole avanzate in partita")
	quit()
