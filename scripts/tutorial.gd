## Tutorial guidato: una vera partita preparata, lezione dopo lezione, con i dadi decisi in anticipo
## perché ogni situazione vada come spiegato. Il pannello della guida dice cosa fare; le scelte
## sbagliate vengono fermate con un avviso che spiega perché.
class_name Tutorial
extends RefCounted

var g: Reame
var passi: Array = []
var i := 0
var attivo := false
var in_attesa := false
var evid: Array = []
var carta := ""
var dati := {}
signal cambiato

func _init(reame: Reame) -> void:
	g = reame

func u() -> Dictionary:
	return g.umano()

func nome(k: String) -> String:
	return g.nome_r(k) if k != "" else "?"

# ------------------------------------------------------------ preparazione della partita
static func prepara_partita(r: Reame) -> void:
	r.nuova(5, "paladino", [], 20261110)
	r.s["tutorial"] = true
	r.s["scenario"] = 1
	# le regole seguono lo scenario della lezione
	r.s.erase("profilo_regole")
	r.s["missioni_pubbliche"] = []
	var p := r.umano()
	# niente missioni: gli obiettivi li spiega il tutorial
	p["missioni"] = []
	p["incantesimi"] = ["i_make_whole", "i_peace"]
	p["inc_iniziali"] = p["incantesimi"].duplicate()

func avvia() -> void:
	attivo = true
	_costruisci()
	i = 0
	_entra()

func corrente() -> Dictionary:
	return passi[i] if i < passi.size() else {}

func _entra() -> void:
	var st := corrente()
	evid = []
	carta = ""
	if st.is_empty():
		attivo = false
		cambiato.emit()
		return
	var att = st.get("attendi")
	if att != null:
		var lista: Array = att if att is Array else [att]
		if not (g.richiesta.get("tipo", "") in lista):
			in_attesa = true
			cambiato.emit()
			return
	in_attesa = false
	if st.has("prepara"):
		st["prepara"].call()
	if st.has("evid"):
		evid = st["evid"].call()
	carta = st.get("carta", "")
	cambiato.emit()

func avanti() -> void:
	i += 1
	_entra()

func testo() -> String:
	var st := corrente()
	if st.is_empty():
		return ""
	var t: String = st["t"]
	for k in dati:
		t = t.replace("{" + k + "}", str(dati[k]))
	return t

func _lista(att) -> Array:
	if att == null:
		return []
	return att if att is Array else [att]

func on_richiesta(req: Dictionary) -> void:
	if not attivo:
		return
	var tipo: String = req.get("tipo", "")
	var st := corrente()
	if in_attesa and tipo in _lista(st.get("attendi")):
		_entra()
		return
	if tipo in _lista(st.get("attendi")) or tipo == st.get("req", ""):
		return
	# la richiesta appartiene a un passo successivo della stessa lezione (un passo non è
	# servito, per esempio Adescare quando non c'è nulla da adescare): si salta lì
	for j in range(i + 1, mini(i + 5, passi.size())):
		if passi[j]["lez"] != st.get("lez", ""):
			break
		if tipo in _lista(passi[j].get("attendi")):
			i = j
			_entra()
			return

## spiegazioni per le finestre che compaiono mentre il tutorial aspetta (fatica, riposo...)
const SPIEGA := {
	"fatica": "FATICA: in questo round hai usato segnalini con asterischi (lo sforzo). Ogni asterisco si paga: scegli quale segnalino affaticare. Un segnalino affaticato non si usa finché non lo recuperi con il RIPOSO.",
	"ferita": "FERITA: un colpo ti ha raggiunto senza che l'armatura lo fermasse. Scegli il segnalino ferito: resta fuori uso finché non guarisci riposando. Se tutti i segnalini sono feriti, muori.",
	"riposo": "RIPOSO: recuperi un segnalino affaticato o curi una ferita. Scegli quello che ti serve di più, di solito uno da combattimento.",
	"adesca": "ADESCARE: serve a dividere i mostri tra più personaggi nella stessa radura. Da solo non ti serve: premi «Nessuno».",
	"azione": "AZIONE: puoi fuggire, allertare l'arma o lanciare un incantesimo. Se non ti serve nulla premi «Nessuna azione».",
	"bersaglio": "BERSAGLIO: scegli chi attaccare in questo round, oppure «Nessuno».",
	"mischia": "MISCHIA: tocca un attacco in alto e una manovra a destra, poi «Rivela le giocate». I mostri vengono piazzati sulla tavola solo dopo, con i dadi.",
	"incantesimo_sera": "SERA: puoi lanciare un incantesimo su te stesso, oppure premere «Nessuno».",
	"si_no": "Rispondi alla domanda: in questo tutorial va bene qualsiasi risposta.",
}

func spiega(tipo: String) -> String:
	return SPIEGA.get(tipo, "")

## pulsanti da evidenziare nelle finestre (inizio del testo del pulsante o chiave della tavola degli scontri)
func evid_ui() -> Array:
	if not attivo or in_attesa:
		return []
	return corrente().get("bottoni", [])

func _togli_mostri() -> void:
	for id in dati.get("da_togliere", []):
		if g.s["mostri"].has(id):
			g.s["mostri"][id]["dove"] = ""
	dati["da_togliere"] = []
	g.cambiato.emit()

func _metti_mostro(tipi: Array) -> String:
	var id := ""
	for t in tipi:
		id = _primo_mostro(t)
		if id != "":
			break
	if id == "":
		return ""
	var m: Dictionary = g.s["mostri"][id]
	m["dove"] = u()["dove"]
	m["lato"] = 0
	if not dati.has("da_togliere"):
		dati["da_togliere"] = []
	dati["da_togliere"].append(id)
	g.cambiato.emit()
	return id

func _chit(tipo: String, magia := "", vel := -1) -> int:
	var cs: Array = u()["chits"]
	for k in range(cs.size()):
		var c: Dictionary = cs[k]
		if c["tipo"] == tipo and (magia == "" or str(c.get("magia", "")) == magia) and (vel < 0 or int(c["vel"]) == vel):
			return k
	return -1

func _nessuna_fuga(x) -> String:
	if x is Dictionary and str(x.get("tipo", "")).begins_with("fuga"):
		return "Questa volta non fuggire: premi «Nessuna azione»."
	return ""

func on_messaggio(t: String) -> void:
	if not attivo or in_attesa:
		return
	var st := corrente()
	if st.get("tipo", "") == "evento" and t.find(st["evento"]) >= 0:
		avanti()

func valida(req: Dictionary, x) -> String:
	## "" se la risposta va bene; altrimenti il motivo per cui il tutorial la ferma
	if not attivo:
		return ""
	var st := corrente()
	var tipo: String = st.get("tipo", "")
	if in_attesa:
		return ""
	if tipo == "ok" and req.get("tipo", "") == "piano":
		return "Prima leggi il riquadro della guida e premi «Avanti»."
	if tipo in ["piano", "risposta"] and req.get("tipo", "") == st.get("req", "piano"):
		var err: String = st["valida"].call(x)
		if err != "":
			return err
		if st.has("dopo"):
			st["dopo"].call()
		avanti()
	return ""

# ------------------------------------------------------------ le lezioni
func _vicino(k: String, evita: Array) -> String:
	var best := ""
	for x in g.vicini_di(u(), k):
		if x in evita:
			continue
		if g.tipo_radura(x) == "M":
			continue
		best = x
		break
	if best == "":
		for x in g.vicini_di(u(), k):
			if not (x in evita):
				return x
	return best

func _percorso() -> Array:
	## due passi di movimento senza montagne e senza tornare indietro
	var k0: String = u()["dove"]
	for a in g.vicini_di(u(), k0):
		if g.tipo_radura(a) == "M":
			continue
		for b in g.vicini_di(u(), a):
			if b != k0 and g.tipo_radura(b) != "M":
				return [a, b]
	var vs: Array = g.vicini_di(u(), k0)
	return [vs[0], g.vicini_di(u(), vs[0])[0]]

func _primo_mostro(tipo: String) -> String:
	for id in g.s["mostri"]:
		var m: Dictionary = g.s["mostri"][id]
		if m["tipo"] == tipo and not m["morto"]:
			return id
	return ""

func _scegli_sito() -> void:
	## il sito con tesori più vicino, a non più di due passi; altrimenti ci si avvicina
	var k0: String = u()["dove"]
	var migliore := []
	var meglio_sito := ""
	var meglio_k := ""
	var tessere := [g.tessera(k0)]
	for kk in g.vicini_di(u(), k0):
		if not (g.tessera(kk) in tessere):
			tessere.append(g.tessera(kk))
	for t in tessere:
		g._completa_rossi(t, false)
		for x in g.s["tessere"][str(t)]["rossi"]:
			var c: Dictionary = Dati.segnalini[x]
			if c["tipo"] != "sito" or x in u()["siti"]:
				continue
			var nome: String = str(c["nome_base"]).to_lower()
			if g.s["siti_tesori"].get(nome, {}).get("carte", []).is_empty():
				continue
			for kk in g.mappa.radure_tessera(t):
				if Mappa.numero_di(kk) == int(c["radura"]):
					var via: Array = g.ia.percorso_verso(u(), k0, kk).map(func(z): return z[0]) if kk != k0 else []
					if via.size() > 0 and via[0] == k0:
						via.remove_at(0)
					if meglio_k == "" or via.size() < migliore.size():
						migliore = via
						meglio_sito = nome
						meglio_k = kk
	if meglio_k == "":
		return
	if migliore.size() > 2 or migliore.any(func(z): return g.tipo_radura(z) == "M"):
		# troppo lontano: il Paladino viene portato a un passo dal sito
		var vic: Array = g.vicini_di(u(), meglio_k).filter(func(z): return g.tipo_radura(z) != "M")
		if not vic.is_empty():
			u()["dove"] = vic[0]
			migliore = [meglio_k]
	dati["via"] = migliore
	dati["S"] = g.nome_r(meglio_k)
	dati["sito"] = g.arcano.nome_sito(meglio_sito).to_upper()
	dati["sito_id"] = meglio_sito
	dati["passi"] = ", ".join(migliore.map(func(z): return g.nome_r(z))) if not migliore.is_empty() else "nessuna: sei già nella radura del sito"
	g.cambiato.emit()

func _costruisci() -> void:
	var L1 := "Lezione 1 di 11 · Il tuo eroe"
	var L2 := "Lezione 2 di 11 · Pianificare e muoversi"
	var L3 := "Lezione 3 di 11 · Mostri e nascondersi"
	var L4 := "Lezione 4 di 11 · Il combattimento"
	var L5 := "Lezione 5 di 11 · Fuggire"
	var L6 := "Lezione 6 di 11 · La magia"
	var L7 := "Lezione 7 di 11 · Magia in combattimento"
	var L8 := "Lezione 8 di 11 · I tesori"
	var L9 := "Lezione 9 di 11 · I nativi: commercio"
	var L10 := "Lezione 10 di 11 · I nativi: ingaggio"
	var L11 := "Lezione 11 di 11 · Come si vince"
	passi = [
		# ---------------------------------------------------------------- 1
		{"lez": L1, "tipo": "ok", "t": "Benvenuto nel Reame! Questo tutorial è una vera partita di tredici giorni, preparata perché tu veda tutto il gioco: movimento, ricerca, mostri, combattimento, fuga, magia, siti e tesori, commercio e ingaggio dei nativi. Il riquadro viola della guida dice ogni volta cosa fare e i pulsanti da toccare sono bordati di viola; se sbagli, il gioco ti ferma e spiega perché. Sei il PALADINO, un cavaliere sacro: buon combattente, con armatura e un po' di magia bianca."},
		{"lez": L1, "tipo": "ok", "t": "La TUA pedina è quella grande con il bordo rosso, sotto il segnalino rosso che fluttua al centro della mappa. La mappa è fatta di tessere esagonali; su ogni tessera ci sono RADURE numerate (i cerchi chiari) unite da sentieri. Ti muovi sempre da una radura all'altra lungo i sentieri. Trascina per spostare la vista, rotellina o due dita per lo zoom e la rotazione; «Centra» torna sulla tua pedina."},
		{"lez": L1, "tipo": "ok", "t": "A sinistra c'è la tua scheda. I SEGNALINI D'AZIONE sono la tua energia: azzurri per muoverti e schivare, arancioni per combattere, viola per la magia. La lettera è la forza (L leggera, M media, H pesante, T tremenda), il numero la velocità (più basso = più veloce), gli asterischi lo sforzo: ogni asterisco usato si paga con la fatica. A destra la CRONACA racconta ogni tiro di dado: leggila spesso."},
		# ---------------------------------------------------------------- 2
		{"lez": L2, "tipo": "ok", "t": "Ogni giorno ha quattro momenti. ALBA: decidi in anticipo tutte le attività della giornata. GIORNO: le esegui nell'ordine scritto, una per FASE. SERA: chi si trova con un mostro o un nemico combatte. MEZZANOTTE: si passa al giorno dopo. Le attività si scrivono nel pannello in basso, nelle caselle numerate: ogni casella è una fase."},
		{"lez": L2, "tipo": "piano", "t": "Pianifica il primo giorno. 1) Tocca sulla mappa la radura {A}, evidenziata dall'anello viola: è un passo di MOVIMENTO. 2) Poi tocca {B}, il passo successivo. 3) Infine tocca la scheda RICERCA nel pannello. 4) Premi «Conferma». Le altre fasi possono restare vuote.",
			"prepara": func():
				var via := _percorso()
				dati["kA"] = via[0]
				dati["kB"] = via[1]
				dati["A"] = nome(via[0])
				dati["B"] = nome(via[1]),
			"evid": func(): return [dati["kA"], dati["kB"]], "carta": "S",
			"valida": func(x):
				if x.size() < 3 or x[0].get("a") != "M" or x[0].get("dest") != dati["kA"] or x[1].get("a") != "M" or x[1].get("dest") != dati["kB"] or x[2].get("a") != "S":
					return "Il piano deve essere: Movimento a %s, Movimento a %s, Ricerca. Usa «Svuota» e riprova." % [dati["A"], dati["B"]]
				return "",
			"dopo": func(): g.s["dadi"] = [1, 1]},
		{"lez": L2, "tipo": "risposta", "req": "tabella", "attendi": "tabella", "bottoni": ["Scruta"], "t": "Il Paladino ha fatto i due passi ed è arrivato alla fase di RICERCA: scegli una tabella. CERCA trova soprattutto passaggi segreti e sentieri nascosti; SCRUTA indizi e segnalini; LOCALIZZA serve dopo aver trovato indizi. Si tirano due dadi e conta il più alto: 1 è il risultato migliore. Scegli SCRUTA.",
			"valida": func(x): return "" if x is Dictionary and x.get("tabella", "") == "scruta" else "Per questa lezione scegli la tabella SCRUTA."},
		{"lez": L2, "tipo": "ok", "t": "Hai ottenuto 1: «Scopri segnalini». Così si rivelano i segnalini della radura: siti con tesori, suoni dei mostri, avvisi. Inoltre, ogni volta che finisci il turno in una tessera, i suoi segnalini si scoprono: è così che si ESPLORA il Reame. Nello scenario 1 si vince proprio così: trovando con la ricerca i segnalini indicati dalle spedizioni."},
		# ---------------------------------------------------------------- 3
		{"lez": L3, "tipo": "ok", "attendi": "piano", "t": "È l'alba del secondo giorno, e nella tua radura è comparso un GOBLIN CON ASCIA! Dallo scenario 3 i mostri si risvegliano: quando finisci il turno in una tessera, i suoi segnalini possono evocarli. Un mostro BLOCCA chi è allo scoperto nella sua radura: il turno di quel personaggio finisce subito e la sera si combatte.",
			"prepara": func():
				g.s["scenario"] = 3
				dati["gob"] = _metti_mostro(["goblin_ascia"])},
		{"lez": L3, "tipo": "piano", "t": "Per evitarlo puoi NASCONDERTI: tiri un dado e con 1-5 diventi invisibile. Chi è nascosto non viene bloccato né attaccato. Attenzione: all'inizio del turno ti riveli, e il goblin ti bloccherebbe già alla fine della prima fase. Quindi oggi tocca NASCONDERSI come PRIMA attività, poi RIPOSO, e premi «Conferma».",
			"carta": "H",
			"valida": func(x):
				if x.is_empty() or x[0].get("a") != "H":
					return "La prima attività deve essere NASCONDERSI: con il mostro già nella radura, devi sparire subito."
				for a in x:
					if a.get("a") == "M":
						return "Oggi non muoverti: resta nella radura con il goblin."
				return "",
			"dopo": func(): g.s["dadi"] = [2, 3]},
		{"lez": L3, "tipo": "ok", "attendi": "piano", "t": "Sei rimasto nascosto (il dado ha dato 3): il goblin non ti ha visto e non c'è stato combattimento. La regola d'oro: se un mostro è già vicino nasconditi PER PRIMO; altrimenti nasconditi PER ULTIMO, così la sera nessuno ti trova. Ora proviamo l'altra strada: affrontare il goblin."},
		# ---------------------------------------------------------------- 4
		{"lez": L4, "tipo": "piano", "t": "Oggi COMBATTI. Tocca ALLERTA (prepari l'arma: un'arma in allerta colpisce più forte) e poi RIPOSO, senza nasconderti, e premi «Conferma». Il goblin ti bloccherà alla fine della prima fase e stasera vi scontrerete. Il goblin è di peso Medio: per ucciderlo serve un colpo almeno Medio, come quello della tua mazza.",
			"carta": "A",
			"valida": func(x):
				for a in x:
					if a.get("a") in ["H", "M"]:
						return "Oggi non nasconderti e non muoverti: vogliamo affrontare il goblin."
				if x.is_empty() or x[0].get("a") != "A":
					return "Comincia con ALLERTA."
				return "",
			"dopo": func(): g.s["dadi"] = []},
		{"lez": L4, "tipo": "risposta", "req": "adesca", "attendi": "adesca", "bottoni": ["Nessuno"], "t": "È sera: inizia il COMBATTIMENTO. Si gioca a ROUND e ogni round segue i passi scritti in cima a questa finestra (quello attivo è rosso). Passo 1, ADESCARE: quando nella radura ci sono più personaggi, chi adesca attira i mostri su di sé. Sei solo e il goblin ha già scelto te: premi «Nessuno».",
			"valida": func(x): return ""},
		{"lez": L4, "tipo": "risposta", "req": "azione", "attendi": "azione", "bottoni": ["Nessuna azione"], "t": "Il passo 2, CARICA, riguarda solo i duelli tra personaggi e viene saltato. Passo 3, AZIONE: qui puoi FUGGIRE (con un segnalino Movimento più veloce del mostro), ALLERTARE l'arma o lanciare un INCANTESIMO. La tua mazza è già in allerta da stamattina e il goblin si può battere: premi «Nessuna azione».",
			"valida": func(x): return _nessuna_fuga(x)},
		{"lez": L4, "tipo": "risposta", "req": "bersaglio", "attendi": "bersaglio", "bottoni": ["Goblin"], "t": "Passo 4, BERSAGLIO: scegli chi colpire in questo round. Tocca il GOBLIN CON ASCIA (la scritta «ti attacca» dice che lui ha già scelto te).",
			"valida": func(x):
				var b = x.get("bersaglio", "") if x is Dictionary else x
				return "" if str(b) == dati["gob"] else "Scegli il goblin come bersaglio.",
			"dopo": func(): g.s["dadi"] = [3, 1]},
		{"lez": L4, "tipo": "risposta", "req": "mischia", "attendi": "mischia", "bottoni": ["att:thrust", "man:dodge", "Rivela le giocate"],
			"t": "Passo 5, MISCHIA, sulla TAVOLA DEGLI SCONTRI. Tu scegli in segreto un ATTACCO (ottagoni in alto) e una MANOVRA per schivare (riquadri azzurri a destra). Solo DOPO che hai rivelato, il goblin viene piazzato con due dadi: il ROSSO sceglie la riga (da dove arriva il suo colpo), il BIANCO la colonna (la sua manovra). Nella partita vera è una scommessa; qui i dadi sono preparati: uscirà 3 e 1, cioè riga FENDENTE e colonna CARICA. Quindi tocca AFFONDO (colpisce chi carica) e la manovra SCHIVATA (sulla riga del fendente), poi «Rivela le giocate».",
			"valida": func(x):
				if not (x is Dictionary) or not x.has("attacco") or x["attacco"].get("cerchio", "") != "thrust":
					return "Attacca con AFFONDO: è l'attacco che colpisce la Carica del goblin. Se manca, scegli in fondo alla finestra un segnalino COMBATTIMENTO."
				if not x.has("manovra") or x["manovra"].get("casella", "") != "dodge":
					return "Come manovra scegli SCHIVATA, sulla riga del fendente del goblin. Se manca, scegli in fondo alla finestra un segnalino MOVIMENTO."
				return ""},
		{"lez": L4, "tipo": "ok", "attendi": "piano", "t": "Vittoria! Il dado rosso (3) ha messo il goblin sulla riga FENDENTE e il bianco (1) nella colonna CARICA: il tuo AFFONDO lo ha colpito e la mazza, forte quanto il suo peso Medio, lo ha ucciso. Il suo fendente ti colpisce solo se è più veloce della tua manovra (numero più basso): in quel caso lo scudo o l'armatura lo fermano, altrimenti subisci una FERITA. Gli asterischi usati si pagano con la FATICA. Uccidere i mostri dà FAMA e NOTORIETÀ, che contano per vincere."},
		# ---------------------------------------------------------------- 5
		{"lez": L5, "tipo": "ok", "attendi": "piano", "t": "Brutta sorpresa: nella tua radura è atterrato un {mostro}! È un mostro TREMENDO: per ucciderlo serve un colpo di forza Tremenda e il suo morso supera la tua armatura. Non tutti i mostri vanno combattuti: quando uno è troppo forte, si FUGGE. In combattimento, al passo AZIONE, giochi un segnalino MOVIMENTO più veloce del mostro (il drago si muove a velocità {vel}) e scappi in una radura vicina.",
			"prepara": func():
				dati["drago"] = _metti_mostro(["drago_t", "drago", "troll"])
				var m: Dictionary = g.M(dati["drago"])
				dati["mostro"] = g.nome_mostro(m).to_upper()
				dati["vel"] = int(Dati.tipo_mostro(m["tipo"])["chiaro"][1])},
		{"lez": L5, "tipo": "piano", "t": "Oggi pianifica RIPOSO (serve a recuperare i segnalini stanchi o feriti; se non ne hai, non succede nulla) e premi «Conferma». Non nasconderti: vogliamo provare la fuga. Il drago ti bloccherà alla fine della prima fase e stasera si combatte.",
			"carta": "R",
			"valida": func(x):
				if x.is_empty() or x[0].get("a") != "R":
					return "La prima attività deve essere RIPOSO."
				for a in x:
					if a.get("a") in ["H", "M"]:
						return "Oggi non nasconderti e non muoverti: proviamo a fuggire durante il combattimento."
				return ""},
		{"lez": L5, "tipo": "risposta", "req": "adesca", "attendi": "adesca", "bottoni": ["Nessuno"], "t": "Combattimento con il drago. Passo ADESCARE: sei solo, premi «Nessuno».",
			"valida": func(x): return ""},
		{"lez": L5, "tipo": "risposta", "req": "azione", "attendi": "azione", "bottoni": ["Fuggi"], "t": "Passo AZIONE: è il momento di scappare. Tocca uno dei segnalini MOVIMENTO elencati (tutti sono più veloci del drago), poi premi «Fuggi». Fuggendo esci dal combattimento: il drago non ti attaccherà.",
			"valida": func(x): return "" if x is Dictionary and str(x.get("tipo", "")) == "fuga" else "Scegli un segnalino MOVIMENTO e premi «Fuggi»."},
		{"lez": L5, "tipo": "ok", "attendi": "piano", "t": "Salvo! Sei corso in una radura vicina (guarda la Cronaca). Il drago resta dov'era: non tornarci finché non sei più forte. Ricorda: per fuggire serve un segnalino Movimento PIÙ VELOCE del mostro, e un segnalino con asterischi costa fatica. In questo tutorial il drago ora se ne va, così puoi continuare con calma."},
		# ---------------------------------------------------------------- 6
		{"lez": L6, "tipo": "ok", "t": "Ora la MAGIA (scenario 4). Un incantesimo richiede due cose: un segnalino MAGIA del tipo giusto (il Paladino ha segnalini di tipo I, la magia bianca) e il COLORE della magia. Il colore si ottiene trasformando un segnalino magico in un SEGNALINO DI COLORE con l'attività INCANTO, oppure trovandosi in un luogo che emana magia, come la Cappella (bianca).",
			"prepara": func():
				_togli_mostri()
				g.s["scenario"] = 4
				g.s["dadi"] = []
				dati["i4"] = _chit("G", "I", 4)
				g.cambiato.emit()},
		{"lez": L6, "tipo": "piano", "t": "Pianifica due volte INCANTO e premi «Conferma». La prima volta il Paladino medita, la seconda trasforma un segnalino magico in un segnalino di colore.",
			"carta": "E",
			"valida": func(x):
				var n := 0
				for a in x:
					if a.get("a") == "E": n += 1
				return "" if n >= 2 else "Servono due attività INCANTO."},
		{"lez": L6, "tipo": "risposta", "req": "incanto", "attendi": "incanto", "bottoni": ["Magia I4"], "t": "Scegli il segnalino MAGIA I4 (tipo I, velocità 4): diventerà un segnalino di colore BIANCO. Tieni l'altro, l'I2: è più veloce e domani ti servirà per lanciare un incantesimo in combattimento, dove conta la velocità.",
			"valida": func(x):
				var opz: Array = g.richiesta.get("dati", {}).get("opzioni", [])
				var k := int(x) if (x is int or x is float) else -1
				if k < 0 or k >= opz.size() or opz[k]["tipo"] != "chit" or u()["chits"][opz[k]["i"]]["magia"] != "I":
					return "Scegli un segnalino magico di tipo I (la magia bianca)."
				if dati["i4"] >= 0 and opz[k]["i"] != dati["i4"]:
					return "Scegli l'I4: l'I2, più veloce, ti serve domani per lanciare."
				return ""},
		{"lez": L6, "tipo": "risposta", "req": "incantesimo_sera", "attendi": "incantesimo_sera", "bottoni": ["Nessuno"], "t": "È sera: con il colore bianco e il segnalino I2 potresti lanciare GUARIGIONE COMPLETA, che rimette in forze tutti i segnalini affaticati o feriti. È utile dopo una battaglia dura. Ma un segnalino di colore si consuma quando lo usi: stasera premi «Nessuno» e conservalo per domani.",
			"valida": func(x): return "Stasera non lanciare nulla: premi «Nessuno» e tieni il colore per domani." if x is Dictionary and x.has("inc") else ""},
		# ---------------------------------------------------------------- 7
		{"lez": L7, "tipo": "ok", "attendi": "piano", "t": "All'alba un {lupo} è entrato nella tua radura. Lo calmerai con la magia: il Paladino conosce PACE, che fa smettere di attaccare un mostro per tutto il combattimento. Gli incantesimi da combattimento si lanciano al passo AZIONE e servono: il colore (ce l'hai) e un segnalino Magia più veloce del mostro (il tuo I2 ha velocità 2, il lupo 3).",
			"prepara": func():
				dati["lupo_id"] = _metti_mostro(["lupo_a", "lupo_b"])
				dati["lupo"] = g.nome_mostro(g.M(dati["lupo_id"])).to_upper()},
		{"lez": L7, "tipo": "piano", "t": "Pianifica RIPOSO e premi «Conferma». Il lupo ti bloccherà e stasera si combatte.",
			"carta": "R",
			"valida": func(x):
				if x.is_empty() or x[0].get("a") != "R":
					return "La prima attività deve essere RIPOSO."
				for a in x:
					if a.get("a") in ["H", "M"]:
						return "Oggi non nasconderti e non muoverti."
				return ""},
		{"lez": L7, "tipo": "risposta", "req": "adesca", "attendi": "adesca", "bottoni": ["Nessuno"], "t": "Passo ADESCARE: premi «Nessuno».",
			"valida": func(x): return ""},
		{"lez": L7, "tipo": "risposta", "req": "azione", "attendi": "azione", "bottoni": ["Pace"], "t": "Passo AZIONE. Nella parte INCANTESIMI di questa finestra apri il menu «Bersaglio» e scegli il LUPO; poi premi il pulsante «Pace». L'incantesimo agirà all'inizio della mischia.",
			"valida": func(x):
				if not (x is Dictionary) or str(x.get("tipo", "")) != "incantesimo" or str(x.get("inc", "")) != "i_peace":
					return "Premi il pulsante «Pace» nella parte Incantesimi."
				if str(x.get("bersaglio", "")) != dati["lupo_id"]:
					return "Prima scegli il LUPO nel menu «Bersaglio», poi premi «Pace»."
				return ""},
		{"lez": L7, "tipo": "risposta", "req": "bersaglio", "attendi": "bersaglio", "bottoni": ["Nessuno"], "t": "Passo BERSAGLIO: il lupo sarà calmato, non serve attaccarlo. Premi «Nessuno».",
			"valida": func(x):
				var b = x.get("bersaglio", "") if x is Dictionary else x
				return "" if str(b) == "" else "Premi «Nessuno»: il lupo verrà calmato dalla magia."},
		{"lez": L7, "tipo": "risposta", "req": "mischia", "attendi": "mischia", "bottoni": ["Rivela le giocate"], "t": "La PACE ha già agito (guarda la Cronaca): il lupo non attacca più. Senza bersaglio puoi soltanto manovrare: lascia la manovra proposta e premi «Rivela le giocate».",
			"valida": func(x): return ""},
		{"lez": L7, "tipo": "ok", "attendi": "piano", "t": "Combattimento finito senza un graffio. Gli incantesimi d'attacco (come il Fulmine o la Vampata) si lanciano allo stesso modo, scegliendo come bersaglio un mostro; quelli che durano un giorno, come Guarigione, si lanciano anche la sera su te stesso. Ogni incantesimo lega il suo segnalino Magia finché dura. In questo tutorial il lupo ora se ne torna nel bosco."},
		# ---------------------------------------------------------------- 8
		{"lez": L8, "tipo": "ok", "attendi": "piano", "t": "I TESORI si trovano nei SITI: tane, altari, rovine, segnati sulla mappa da segnalini rossi. Saperlo non basta: devi andare nella radura del sito e trovarlo con la RICERCA (risultato «Scopri segnalini»). Solo dopo puoi saccheggiarlo. Il sito più vicino a te è {sito}, nella radura {S}.",
			"prepara": func():
				_togli_mostri()
				_scegli_sito()},
		{"lez": L8, "tipo": "piano", "t": "Pianifica il viaggio: tocca sulla mappa, in ordine, le radure evidenziate dall'anello viola (radure da toccare: {passi}), poi tocca RICERCA e premi «Conferma».",
			"evid": func(): return dati["via"], "carta": "S",
			"valida": func(x):
				var via: Array = dati["via"]
				if x.size() < via.size() + 1:
					return "Servono %d movimenti (%s) e poi una RICERCA." % [via.size(), dati["passi"]]
				for j in range(via.size()):
					if x[j].get("a") != "M" or x[j].get("dest") != via[j]:
						return "Il passo %d deve essere un Movimento a %s. Usa «Svuota» e riprova." % [j + 1, g.nome_r(via[j])]
				if x[via.size()].get("a") != "S":
					return "Dopo i movimenti tocca RICERCA."
				return "",
			"dopo": func(): g.s["dadi"] = [1, 1]},
		{"lez": L8, "tipo": "risposta", "req": "tabella", "attendi": "tabella", "bottoni": ["Scruta"], "t": "Sei arrivato a {S}. Scegli SCRUTA: con il risultato 1, «Scopri segnalini», trovi i siti di questa radura.",
			"valida": func(x): return "" if x is Dictionary and x.get("tabella", "") == "scruta" else "Scegli la tabella SCRUTA."},
		{"lez": L8, "tipo": "ok", "attendi": "piano", "t": "Hai trovato {sito}! Ora il sito è tuo: nessun altro sa dov'è finché non lo cerca a sua volta. Domani lo saccheggi."},
		{"lez": L8, "tipo": "piano", "t": "Pianifica una RICERCA e premi «Conferma».", "carta": "S",
			"valida": func(x): return "" if not x.is_empty() and x[0].get("a") == "S" else "La prima attività deve essere RICERCA.",
			"dopo": func(): g.s["dadi"] = [1, 1]},
		{"lez": L8, "tipo": "risposta", "req": "tabella", "attendi": "tabella", "bottoni": ["Saccheggia"], "t": "Ora nella Ricerca compare il pulsante «Saccheggia: {sito}». Saccheggiare è un tiro di dado: prendi la carta con quel numero dalla cima della pila del sito (con 1 la prima). Toccalo.",
			"valida": func(x): return "" if x is Dictionary and x.get("tabella", "") == "saccheggia" and str(x.get("fonte", "")).begins_with("s:") else "Scegli il pulsante SACCHEGGIA del sito."},
		{"lez": L8, "tipo": "ok", "attendi": "piano", "t": "Bottino: {tesoro}! Lo trovi nella scheda, sotto Equipaggiamento: toccalo per leggere cosa fa. Ogni tesoro vale ORO, i GRANDI TESORI (bordo rosso) danno anche Punti Vittoria, e alcuni siti nascondono RUNE da cui imparare incantesimi (nella Ricerca, «Leggi le rune»). Un sito si può saccheggiare più volte, finché ha carte.",
			"prepara": func():
				var ogg: Array = u()["oggetti"]
				dati["tesoro"] = Dati.nome_arma(ogg[ogg.size() - 1]["id"]) if not ogg.is_empty() else "un oggetto"
				dati["tesoro_id"] = ogg[ogg.size() - 1]["id"] if not ogg.is_empty() else ""},
		# ---------------------------------------------------------------- 9
		{"lez": L9, "tipo": "ok", "t": "I NATIVI (scenario 5): gruppi di soldati, contadini, guardie e predoni che vivono nelle abitazioni. Nella tua radura è arrivato l'ORDINE, i cavalieri sacri: per il Paladino sono AMICHEVOLI. Nella scheda trovi i tuoi rapporti con ogni gruppo: alleato, amichevole, neutrale, ostile, nemico. Ostili e nemici possono bloccarti e attaccarti come i mostri. Per le spese il tuo signore ti ha mandato 40 monete d'oro.",
			"prepara": func():
				g.s["scenario"] = 5
				u()["oro"] = int(u()["oro"]) + 40
				g.nativi.compari("order", u()["dove"])
				g.cambiato.emit()},
		{"lez": L9, "tipo": "piano", "t": "Oggi fai affari: pianifica due volte COMMERCIO e premi «Conferma». La prima volta venderai, la seconda comprerai.", "carta": "T",
			"valida": func(x):
				var n := 0
				for a in x:
					if a.get("a") == "T": n += 1
				return "" if n >= 2 else "Servono due attività COMMERCIO."},
		{"lez": L9, "tipo": "risposta", "req": "commercio", "attendi": "commercio", "bottoni": ["Vendi"], "t": "VENDERE non richiede tiri: incassi il valore dell'oggetto. Spunta il tesoro che hai appena trovato e premi «Vendi all'Ordine gli oggetti scelti».",
			"valida": func(x): return "" if x is Dictionary and x.get("tipo", "") == "vendi" else "Prima VENDI un oggetto all'Ordine."},
		{"lez": L9, "tipo": "risposta", "req": "commercio", "attendi": "commercio", "bottoni": ["Compra"], "t": "COMPRARE invece è una trattativa: tocca «Compra» su un oggetto. Tirerai sulla Tabella degli incontri nella colonna del tuo rapporto (amichevole): il risultato moltiplica il prezzo (x1, x2...), oppure il gruppo rifiuta o si offende. Più il rapporto è buono, migliori sono i prezzi.",
			"valida": func(x): return "" if x is Dictionary and x.get("tipo", "") == "compra" else "Ora tocca «Compra» su un oggetto dell'Ordine.",
			"dopo": func(): g.s["dadi"] = [2, 2]},
		{"lez": L9, "tipo": "risposta", "req": "conferma", "attendi": "conferma", "bottoni": ["Sì", "Va bene"], "t": "Il dado ha dato 2: per un gruppo amichevole significa PREZZO x2. Leggi il prezzo e premi «Sì» per comprare (se l'oro non basta, premi «Va bene»: l'affare salta).",
			"valida": func(x): return ""},
		{"lez": L9, "tipo": "ok", "attendi": "piano", "t": "Affare fatto (guarda la Cronaca). Ricorda: si commercia con il CAPO del gruppo, nella sua radura, e i VISITATORI (lo Sciamano, il Mago, il Fabbro...) vendono anche incantesimi e servizi."},
		# ---------------------------------------------------------------- 10
		{"lez": L10, "tipo": "ok", "t": "INGAGGIARE: puoi pagare un gruppo di nativi perché ti segua e combatta al tuo fianco per due settimane. Il prezzo base è la somma della paga dei membri ({costo} monete per l'Ordine), moltiplicata dal tiro sulla Tabella degli incontri. Ti diamo l'oro che serve.",
			"prepara": func():
				dati["costo"] = g.nativi.costo_ingaggio("order")
				u()["oro"] = max(int(u()["oro"]), int(dati["costo"]) + 5)
				g.cambiato.emit()},
		{"lez": L10, "tipo": "piano", "t": "Pianifica INGAGGIO e premi «Conferma».", "carta": "HR",
			"valida": func(x): return "" if not x.is_empty() and x[0].get("a") == "HR" else "La prima attività deve essere INGAGGIO.",
			"dopo": func(): g.s["dadi"] = [1, 1, 2, 2]},
		{"lez": L10, "tipo": "risposta", "req": "ingaggio", "attendi": "ingaggio", "bottoni": ["Ordine"], "t": "Tocca l'ORDINE. Il primo dado darà 1, «Occasione»: la trattativa si sposta nella colonna migliore (alleato) e si tira di nuovo; con 2 il prezzo è x1.",
			"valida": func(x): return "" if x is Dictionary and str(x.get("gruppo", "")) == "order" else "Scegli l'ORDINE."},
		{"lez": L10, "tipo": "risposta", "req": "conferma", "attendi": "conferma", "bottoni": ["Sì"], "t": "Premi «Sì» per pagare e ingaggiare l'Ordine.",
			"valida": func(x): return "" if x == true else "Premi «Sì» per ingaggiarli."},
		{"lez": L10, "tipo": "ok", "attendi": "piano", "t": "L'Ordine è al tuo servizio: i cavalieri ti seguono di radura in radura e, se combatti, si schierano con te e attaccano i tuoi nemici. Dopo 14 giorni tornano liberi. I mostri uccisi dai tuoi ingaggiati non ti danno fama né notorietà, ma ti tengono in vita."},
		# ---------------------------------------------------------------- 11
		{"lez": L11, "tipo": "ok", "t": "Hai visto tutto il gioco! COME SI VINCE: nello scenario 1 completando per primo le quattro spedizioni; nello scenario 2 restando l'ultimo vivo; negli scenari 3 e 4 arrivando a 10 PUNTI VITTORIA (missioni, siti scoperti, 1 punto ogni 10 Fama e 20 Notorietà, grandi tesori, incantesimi imparati); nello scenario 5 a 12 punti, contando anche 1 punto ogni 30 monete d'oro. Nello scenario 6 scegli tu all'inizio i tuoi traguardi."},
		{"lez": L11, "tipo": "ok", "t": "Ultimi consigli: inizia dallo scenario 1 e passa al successivo solo quando ti senti sicuro; nasconditi sempre per ultimo; fuggi dai mostri Tremendi finché non hai armi e armature adatte; riposa quando sei stanco o ferito; se non sai cosa fare, il pulsante «Piano consigliato» riempie la giornata per te. Premi «Avanti» per tornare al menu e iniziare la tua prima partita. Buon viaggio nel Reame!"},
	]
