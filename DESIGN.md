# CRINIERA — documento di progetto (il "contratto" del team)

Gioco per iPhone per chi ama i cavalli: **giocatore adulto**, tono elegante e competente (termini equestri veri,
genetica vera del mantello), niente infantilismi. Godot 4.7.2, 2D, **schermo verticale 390×844**, giocabile **con un
pollice**, tutto **offline**, testi **in italiano**. Grafica originale disegnata nel codice (niente asset copiati da altri
giochi; eventuali asset esterni solo CC0/OFL, citati in `godot/CREDITI.md`).

## Il ciclo di gioco
Ogni **giornata**: curi i cavalli (bisogni e legame), li porti in **gara di salto** o in **passeggiata**, compri e vendi al
**mercato**, fai **coprire** le fattrici. "Fine giornata" (hub) fa passare il tempo: i bisogni calano, le gravidanze
avanzano, i puledri crescono (un anno ogni `Cavallo.GIORNI_PER_ANNO` = 8 giornate). La **collezione** di mantelli,
motivi e razze è l'obiettivo a lungo termine; i **premi** delle gare reggono l'economia.

## Architettura (ossatura già pronta — NON modificare i file del nucleo)
```
godot/
  project.godot, export_presets.cfg      (nucleo)
  scenes/app.tscn  scripts/app.gd         (nucleo) una schermata alla volta, Gioco.apri(nome, arg)
  scripts/core/gioco.gd                   (nucleo) autoload Gioco: stato, salvataggio, soldi, scorte, giornate, rng
  scripts/core/cavallo.gd                 (nucleo) class Cavallo: crea, mantello, forma, cura, allena, passa_giorno, valore, RAZZE
  scripts/core/genetica.gd                (nucleo) class Genetica: loci, figlio (Mendel), mantello(geni, eta)
  scripts/ui/stile.gd                     (Art) palette e costruttori di controlli: tutte le schermate li usano
  scripts/ui/hub.gd                       (Art) schermata principale
  scripts/vista/cavallo_vista.gd          (Art) class CavalloVista: il cavallo disegnato e animato
  scripts/scuderia/*                      (Scuderia)
  scripts/salto/*                         (Salto)
  scripts/allevamento/*                   (Allevamento)  — compreso allevamento.gd (Allevamento.passa_giorno)
  scripts/passeggiate/*                   (Passeggiate)
  tests/caso.gd, tests/run_tests.gd       (nucleo) test: tests/test_<modulo>*.gd
```
**Nucleo**: `gioco.gd`, `cavallo.gd`, `genetica.gd`, `app.gd`, `project.godot`, `tests/caso.gd`, `tests/run_tests.gd`.
Nessun modulo li modifica: se serve una modifica, scrivila nel messaggio finale (la fa il capoprogetto). Funzioni d'aiuto
che servono solo a te vanno nella tua cartella.

### Schermate
Una schermata è uno script `extends Control` con `var arg: Dictionary = {}` (lo imposta l'app prima di `_ready`), che si
costruisce **da codice** in `_ready()` (niente .tscn: meno conflitti). Nomi e percorsi registrati in `app.gd SCHERMATE`:
`hub, scuderia, cura{id}, mercato, salto, salto_gara{id, gara}, allevamento, collezione, passeggiate, passeggiata{id, sentiero}`.
**Ogni schermata deve funzionare anche con `arg` vuoto** (le prove automatiche la aprono così: scegli il primo cavallo
adatto e i valori predefiniti). Ogni schermata ha in alto a sinistra un tasto "‹" che torna indietro
(`Gioco.apri("hub")` o la schermata madre). Usa `Stile` per sfondo, colonna con margini sicuri, titoli, tasti (alti
almeno 52), barre. Aree tattili almeno 44×44.

### Stato e salvataggio (`Gioco.s`, JSON in `user://criniera_save.json`)
`{v, giorno, soldi, prossimo_id, seme, cavalli:[...], scorte:{fieno, avena, carote, mele, zollette}, scoperte:{mantelli,
motivi, razze} (id → giorno), record:{}, noleggio_stalloni:[]}`. Dopo il JSON **i numeri sono float**: leggili con
`int()`/`float()`. Un modulo che vuole salvare dati suoi usa una sua chiave: `var st: Dictionary = Gioco.s.get_or_add("salto", {...})`
e mai rinomina chiavi esistenti. Dopo una modifica allo stato: `Gioco.salva()` (e `Gioco.cambiato.emit()` se cambia ciò che
mostra l'hub; `spendi/guadagna/aggiungi_cavallo/...` lo fanno da sole).
**Casualità**: solo `Gioco.rng("tag")` (seme di partita + giorno + tag) o un `RandomNumberGenerator` passato; mai
`randf()` globale nella logica (le prove devono essere ripetibili). L'animazione grafica può usare ciò che vuole.

### Il cavallo (Dictionary, vedi `cavallo.gd`)
`id, nome, razza, sesso (F/S/C), nascita (giorno), geni, segni{testa, calze[4]}, stats{velocita, resistenza, salto,
agilita, carattere} 0..100, potenziale, bisogni{fame, sete, pulizia, energia, umore} 0..100 (100 = bene), legame 0..100,
xp{salto, passeggiate}, vittorie, gare, genitori[], gravida (null o dati)`. Campi in più di un modulo: aggiungili con
valore predefinito letto con `.get(campo, predefinito)` (i cavalli vecchi non li hanno).
- `Cavallo.forma(c)` 0.6..1.1 = quanto rende oggi (bisogni + legame): **gare e passeggiate lo usano**.
- `Cavallo.montabile(c, oggi)` = almeno 3 anni. Energia: gara −30, allenamento −20, passeggiata −25; sotto 20 non si esce.
- Statistiche che salgono: solo con `Cavallo.allena(c, stat, punti)` (rispetta il potenziale).

### CavalloVista (API fissa, il modulo Art cambia solo l'interno)
`imposta(cavallo, oggi)`, `imposta_andatura("fermo"|"passo"|"trotto"|"galoppo")`, `salta(durata)` + segnale `salto_finito`,
`in_salto()`, `rettangolo()` (ingombro locale ~Rect2(-130,-230,260,230) a scala 1), `contiene(punto_locale)`,
`guarda_sinistra`. Origine a terra tra gli zoccoli; guarda a destra. **Chi la usa muove il nodo** (posizione, salto in
aria): la vista anima solo il corpo. Aggiunte permesse (non rompere quelle sopra): es. `sporco`, `sella`, `testa_bassa`.

## Moduli

### Scuderia (cura + mercato) — `scripts/scuderia/`
- **scuderia**: elenco dei cavalli (carta con ritratto `CavalloVista` piccolo, nome, razza, età, mantello, barre dei
  bisogni, legame); tocco → **cura**. Mostra anche le scorte.
- **cura{id}**: il cavallo grande al centro; azioni: **Spazzola** (il dito strofina sul cavallo, `contiene()`: lo sporco
  disegnato sopra sparisce dove passi, pulizia sale), **Fieno / Avena / Carote / Mele / Zollette** (consumano scorte),
  **Acqua** (gratis), **Zoccoli** (pulizia piedi: una volta al giorno), **Coccole** (tocco sul muso: una volta al giorno).
  Effetti: fieno fame+40; avena fame+25 energia+15; carote fame+5 umore+15 legame+3; mele umore+20 legame+3; zollette
  umore+25 legame+5 (massimo 2 al giorno, poi l'umore cala: "troppo zucchero"); acqua sete=100; spazzola pulizia fino a
  100, umore+5, legame+2; zoccoli umore+5 legame+1. Limiti giornalieri per cavallo in `c.cure_oggi = {giorno, fatte:[]}`.
  Risposte del cavallo (testa, orecchie, nitrito scritto) e scritte fluttuanti "+15 umore".
  Anche **Allenamento in piano** (una volta al giorno, energia −20): scelta tra Velocità, Agilità, Resistenza →
  `Cavallo.allena` di 1-3 punti secondo `forma`.
- **mercato**: offerte del giorno (4 cavalli da `Gioco.rng("mercato")`, razze e livelli vari, prezzo = valore ×1,2),
  vendita dei propri (al `Cavallo.valore`, conferma a due tocchi; mai l'ultimo cavallo), scorte: fieno 5, avena 12,
  carote 8, mele 10, zollette 15 monete. Un'offerta comprata sparisce per quel giorno (`Gioco.s.mercato`).

### Salto ostacoli — `scripts/salto/`
- **salto** (menu): categorie con altezza, quota d'iscrizione e premi: Ludica 60 cm (quota 20, premi 120/70/40),
  B 100 (40; 300/180/100), C 120 (90; 700/400/220), C 135 (180; 1500/850/450), Gran Premio 150 (350; 3200/1800/900).
  Si sblocca la categoria dopo un piazzamento (1°-3°) in quella prima. Scelta del cavallo montabile con energia ≥ 20.
  Anche **Allenamento** (gratis, niente premi, `allena(salto, 1-2)`, energia −20).
- **salto_gara{id, gara}**: vista di lato, il campo scorre, il cavallo galoppa da solo; percorso di 8-12 ostacoli
  (verticale, oxer, triplice, combinazione doppia/tripla, riviera) generato col seme della giornata. Il giocatore
  **tocca per staccare**: zona di battuta ideale davanti a ogni ostacolo; stacco perfetto = salto pulito, presto/tardi =
  rischio di abbattere (barriera che cade, **4 penalità**), molto presto/nessun tocco = **rifiuto** (4 penalità; al
  secondo rifiuto eliminato). Riviera: piede in acqua = 4. **Tempo massimo** (1 penalità ogni 4 s iniziati oltre).
  Velocità e ampiezza dipendono da stats (`velocita`, `salto`, `agilita`) × `forma`; carattere basso = zona di battuta
  più stretta. Durante: indicatori minimi (penalità, tempo). Fine: classifica con 7-11 rivali simulati (nomi inventati,
  penalità e tempi col seme e la categoria), **barrage** se più binomi a zero (secondo giro più corto, conta il tempo).
  Premio, `xp.salto`, `allena(salto)`, `vittorie`/`gare`, energia −30. Record personali per categoria in `Gioco.s.salto`.

### Allevamento e collezione — `scripts/allevamento/`
- **allevamento** (menu): fattrici (F, ≥3 anni, non gravide, energia ≥ 20) + stallone: uno dei tuoi (S) o a noleggio
  dal **catalogo** del giorno (3 stalloni da `Gioco.rng("stalloni")`, razze diverse, prezzo di monta 300-1500). Ogni
  stallone mostra mantello e **test genetico** (genotipo noto per i tuoi; per quelli a noleggio si paga 80 per vederlo).
  **Probabilità dei mantelli del puledro** calcolate esattamente dai genotipi noti (combinazioni dei loci) — mostrale in %
  prima di confermare: è il cuore per un appassionato. Monta →
  `c.gravida = {padre_geni, padre_nome, padre_razza, padre_stats, termine: oggi + 4}`.
- `Allevamento.passa_giorno(gioco)`: le gravidanze a termine partoriscono (`Genetica.figlio`, razza della madre se
  uguali, altrimenti "Meticcio" (gestiscilo nella tua logica: `Cavallo.RAZZE` non lo ha), stats = media dei genitori ±
  rumore, potenziale = media + rumore, `nascita = oggi`, segni ereditati in parte), messaggio "È nato un puledro baio!",
  nuove scoperte in collezione (`Gioco.scopri`), premio di 100 per ogni voce nuova. Nome casuale, rinominabile.
- **collezione**: tre sezioni (Mantelli `Genetica.COLORI`, Motivi `Genetica.MOTIVI`, Razze `Cavallo.RAZZE`); voci
  scoperte con disegno (CavalloVista d'esempio con quel mantello) e giorno della scoperta; non scoperte = sagoma e
  **indizio genetico** (es. "Sauro con due copie di crema"). Percentuale di completamento.

### Passeggiate — `scripts/passeggiate/`
- **passeggiate** (menu): sentieri **Bosco** (sempre), **Lago** (resistenza ≥ 55), **Spiaggia** (giorno ≥ 3),
  **Montagna** (resistenza ≥ 70) con durata e ricompense diverse. Scelta del cavallo (montabile, energia ≥ 20).
- **passeggiata{id, sentiero}**: vista di lato con paesaggio a più piani che scorre (parallasse), 60-90 s. Tasti
  **Passo / Trotto / Galoppo** (più veloce = più energia spesa e meno tempo per reagire). Lungo il sentiero: oggetti da
  toccare (mele, carote, ferri di cavallo = monete, fiori), tronchi da saltare (tocco), rami bassi (rallenta al passo),
  **bivi** (sinistra/destra: ricompense diverse). Eventi rari col seme: **cavallo selvatico** (mantello raro: grullo,
  leopardato, fewspot, silver...) che si può **avvicinare** con calma (restare al passo vicino) e portare a casa;
  panorami da "fotografare" (album in `Gioco.s.passeggiate`). Fine: riepilogo (oggetti, monete, `allena(resistenza)`,
  legame +, `xp.passeggiate`, energia −25).

### Art e UI — `scripts/vista/`, `scripts/ui/`
- **CavalloVista** vera: profilo elegante e anatomicamente credibile (testa, collo arcuato, garrese, groppa, gambe con
  ginocchia/garretti, zoccoli, criniera e coda che si muovono), disegnata con poligoni/curve in `_draw` (o Polygon2D).
  Colori da `Cavallo.mantello`: corpo, crini, **punti neri** (gambe basse, orecchie, crini), **riga mulina** e
  zebrature se dun, **macchie tobiano**, **leopard** (leopardato fitto / coperta sulla groppa / fewspot quasi bianco),
  **grigio** (pomellature a metà strada), segni bianchi (stella, lista, fiore, muso; balzane basse/alte), sesso (stallone
  più massiccio), età (puledro sotto 1-2 anni: gambe lunghe, corpo piccolo). Andature: passo, trotto (diagonali),
  galoppo (3 tempi + sospensione), salto (raccolta e bascule).
- **Stile**: rifinire palette, tasti, pannelli, eventuale font incluso (solo licenza OFL, citato). **Hub** bello.
  **Icona** dell'app (`godot/icon.svg` 1024×1024; `config/icon` lo collega il capoprogetto).

## Regole per tutti
- GDScript 4 tipizzato dove serve, funzioni corte, costanti con nome in cima per i numeri di gioco.
- **Test**: logica pura (calcoli, regole, punteggi, probabilità) in funzioni statiche testabili senza schermo, con
  test in `tests/test_<modulo>*.gd` (estendono `Caso`). Niente test che dipendono dal tempo reale.
- **Verifica prima di dire "fatto"** (G = `C:\Users\forma\Documents\godot-tools\Godot_v4.7.2-stable_win64_console.exe`):
  1. `$G --headless --path godot --import` (dopo aver aggiunto class_name)
  2. `$G --headless --path godot -s res://tests/run_tests.gd` → 0 falliti
  3. `$G --headless --path godot -- --seme=1 --apri=<schermata> --esci-dopo=3` → "PROVA OK", nessun "SCRIPT ERROR"
  4. foto vera: `$G --path godot --resolution 390x844 -- --seme=1 --apri=<schermata> --foto=<percorso assoluto>.png --dopo=2`
     e **guardala** (Read dell'immagine): niente testo tagliato, niente fuori schermo, leggibile.
- Non dire mai "provato su iPhone": si prova su PC a 390×844; l'iPhone lo prova l'utente con l'IPA.
