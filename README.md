# Tiro Cometa

JRPG di calcio in stile anime, fatto con Godot 4.8 per Android. Personaggi, storia, grafica e musica sono originali.

Leo torna a Porto Sereno con il pallone di cuoio del nonno e guida le Comete nella Coppa dei Due Mari, poi al Torneo delle Stelle e infine al mondiale giovanile con la nazionale: quindici capitoli, quattordici avversari e una mappa da esplorare.

## Come si gioca

Le stesse cose, più in breve, stanno nella Guida del gioco (Opzioni, Diario o Pausa).

- **Mappa:** trascina il dito a sinistra per camminare e tocca a destra per parlare, leggere o prendere. La freccia gialla indica la prossima tappa della storia. Il fumetto «!» segna chi ha un incarico da darti o da far avanzare. Il Diario elenca obiettivo, incarichi e figurine.
- **Scelte:** alcune risposte danno bonus o intesa con un compagno, e qualcuna cambia le scene successive.
- **Corsa in partita:** trascina il dito a sinistra per guidare chi ha il pallone (o il difensore). Senza tocchi si muove da solo.
- **SCATTO:** per un attimo si corre molto più forte, con il pallone o in difesa. Costa energia e ha bisogno di riposo.
- **Passaggio al volo:** un tocco su un compagno, o sul suo volto al bordo dello schermo, gli passa il pallone senza fermare l'azione. Il colore del cerchio dice il rischio, la croce il fuorigioco.
- **CAMBIA:** in difesa si guida un altro giocatore: tocca lui, o il pulsante per il più vicino al pallone.
- **COMANDI:** ferma l'azione per passare o tirare.
- **Duelli:** Contrasto ferma il dribbling, Intercetto ferma i passaggi, Blocco ferma i tiri. L'indizio sull'avversario è quasi sempre vero.
- **Duelli di corsa:** lontano dalle due porte i duelli si risolvono in campo, senza pannello né scena e senza tecniche (`MatchSim.far_duel`). Dalle Opzioni si può tornare a sceglierli tutti.
- **Tocco a tempo:** su tiri e parate un cerchio si stringe; toccare quando combacia dà fino al 12% di forza in più (`scripts/timing_ring.gd`, si spegne dalle Opzioni).
- **Grinta (G):** serve per le tecniche speciali. Anche i portieri si stancano a forza di parare.
- **Gradi delle tecniche:** una tecnica usata spesso sale a V2 e poi a V3, e rende di più. Il progresso si vede in Squadra.
- **Intesa:** dopo ogni vittoria puoi offrire un gelato a un compagno (da Oreste in piazza o al chiosco dell'isola). Ogni cuore migliora le sue statistiche e fa costare meno le tecniche combinate.
- **Slancio:** la barra sotto il tabellone si riempie con duelli vinti, parate, blocchi e gol (subirne uno la riempie di più). Quando è piena tocca SLANCIO!: per un po' tutta la squadra rende di più e le tecniche costano metà grinta. Vale anche per gli avversari.
- **Tecniche combinate:** servono due giocatori vicini, e tutti e due spendono grinta.
- **Nazionale:** dal capitolo 11 i vecchi rivali giocano con te. Altri si uniscono se vinci un'amichevole contro la loro squadra (Menu, Amichevole: i nomi con il +).
- **Coppa della Cometa:** dal capitolo 6, tre partite a eliminazione con squadre a sorpresa (Menu, Amichevole; oppure davanti alla scuola). Dopo ogni vittoria scegli un aiuto; ogni stella vinta ne apre una più difficile.
- **Il pallone caldo:** finito il mondiale, a casa di Leo si può dormire. Chi si incontra in sogno è una sorpresa.
- **Nuova stagione:** finito il mondiale, dal Menu si ricomincia la storia con la squadra già cresciuta e avversari alla sua altezza.
- **Album dei ricordi:** dal Diario si rivedono le scene già vissute (minigiochi compresi, senza premi), con trofei, marcatori e primati.
- **Assist:** l'ultimo passaggio prima di un gol dà esperienza a chi lo ha fatto, e nell'esultanza arriva per primo.
- **Cambi:** correndo ci si stanca e si rende meno. Dal capitolo 2 ci sono quattro riserve e tre cambi a partita (Pausa o intervallo).
- **Due tempi:** il tabellone mostra tempo e minuto. All'intervallo si recupera e si fanno i cambi.
- **Regole:** un contrasto può diventare fallo, più spesso se chi lo fa è stanco: punizione, o rigore in area. Ci sono calci d'angolo e fuorigioco (linea gialla nella mappa dei passaggi).
- **Cartellini:** due gialli fanno un rosso, e chi è espulso non si può sostituire e salta la partita dopo (anche un'amichevole vale). Il segno giallo accanto al volto indica chi è ammonito. Sulle fasce il pallone può uscire: rimessa con le mani.
- **Tattica:** pressing, possesso, contropiede, tutti avanti o barricata, da Squadra o in Pausa. Anche gli avversari la cambiano quando il risultato lo chiede.
- **Traguardi:** nell'album, diciassette serie con tre gradini e un premio in monete da ritirare (`scripts/awards.gd`).
- **Mappa viva:** piccioni che volano via, gabbiani, foglie, lucciole di notte e ombre di nuvole (`scripts/map_life.gd`).
- **Segni sul campo:** scia del pallone, erba o schizzi sotto gli scarpini, impronte sulla neve (`scripts/field_fx.gd`).
- **Carte da collezione:** dopo ogni partita una bustina con i giocatori delle squadre incontrate (`scripts/cards.gd`). Si guardano nell'album; una squadra completa vale 150 monete.
- **Tribune:** i tifosi delle due squadre si agitano con l'azione e saltano ai gol; più l'avversario è forte, più gente c'è (`scripts/stadium.gd`).
- **Musica e pubblico:** quando l'azione arriva vicino alla porta si aggiunge una seconda traccia e i tifosi alzano la voce (`Snd.heat`, `tools/gen_music.py`).
- **Sfida del giorno:** ogni giorno un avversario e una di sette regole speciali, con un premio che cresce vincendo di fila (`scripts/daily.gd`).
- **Battute in campo:** chi segna, chi para e il capitano avversario dicono la loro senza fermare il gioco (`data/banter.json`, `scripts/banter.gd`). Si spengono dalle Opzioni.
- **Radiocronaca:** una riga sotto il tabellone commenta la partita e avvisa di chi è stanco o senza grinta (`data/radio.json`, `scripts/radio.gd`). Si spegne dalle Opzioni.
- **Meteo:** pioggia, vento, neve, nebbia e gran caldo cambiano la partita per tutte e due le squadre. Il simbolo accanto alla pausa dice che tempo fa.
- **Stili avversari:** ogni squadra gioca a modo suo (pressing, contropiede, possesso, fuorigioco...). Falco Nero ed Eclissi imparano le mosse che ripeti.
- **Obiettivi:** ogni partita ne propone tre facoltativi, con premi in monete.
- **Difficoltà:** Facile, Normale o Difficile, modificabile nelle Opzioni.
- **Scene da giocare:** in alcuni momenti della storia si gioca un minigioco, e come va cambia la scena. Si può saltare.
- **Allenamenti:** sei minigiochi diversi (tiri, slalom, passaggi, muro, corsa, parate). Più punti fai, più crescono le statistiche.
- **Negozio di Gino:** le partite danno monete. Scarpini, protezioni e portafortuna migliorano chi li indossa.
- **Tra le partite:** allenamenti, negozio, schede dei giocatori, modulo, amichevoli. Il salvataggio è automatico, con tre partite separate; se l'ultimo file si rovina il gioco riprende da quello prima. Se il telefono chiude il gioco durante una partita, da Continua la si riprende dallo stesso momento (`scripts/held.gd`).

## Aprire il progetto

Apri `project.godot` con Godot 4.8 e premi F5. Sul PC il mouse fa da dito e le frecce muovono il giocatore; sulla mappa Invio vale come il pulsante d'azione.

## Struttura

| Cartella | Contenuto |
|---|---|
| `data/` | squadre, tecniche e storia in JSON, modificabili senza toccare il codice |
| `data/story.json` | capitoli: `steps` (tappe sulla mappa), `pre`, intervallo, `outro`; `joins` = scene di chi entra in nazionale |
| `data/teams.json` | nella panchina delle Comete: `join` = capitolo, `flag` = condizione, `art` = giocatore di cui usa i disegni. Divise della nazionale: `tools/anime/nazionale.py` |
| `data/world.json` | persone, dialoghi, oggetti e incarichi della mappa, con le condizioni di `Game.cond()` |
| `data/styles.json` | come gioca ogni squadra guidata dal computer |
| `data/weather.json` | effetti del meteo; nella storia lo sceglie `weather` nel capitolo |
| `data/items.json` | oggetti del negozio: prezzo, capitolo da cui si vendono, bonus |
| `scripts/drill.gd` | i sei minigiochi dell'allenamento |
| `data/map.json` | geometria delle zone, generata da `tools/gen_map.py`: non modificarla a mano |
| `scripts/map_screen.gd`, `scripts/story_screen.gd` | mappa e dialoghi con scelte ed effetti |
| `scripts/match_sim.gd` | regole della partita, senza grafica |
| `scripts/match_view.gd`, `scripts/cutscene.gd` | schermata della partita e scene d'azione |
| `tools/` | generatori Python di sprite, mappa, sfondi e musica (servono Pillow, NumPy e ffmpeg) |
| `tests/` | test automatici, bilanciamento, cattura delle schermate |

Se cambi l'aspetto di un personaggio in `data/teams.json`, rilancia `tools/gen_portraits.py`, `tools/gen_field.py` e `tools/gen_action.py`.

## Test ed esportazione

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/run_tests.gd -- map reach   # solo alcuni
godot --headless --path . --script res://tests/balance.gd -- falco n=24 caso=0.25
tools/export_apk.sh percorso/della/chiave.keystore
```

Per aggiornare un'app già installata bisogna firmare sempre con la stessa chiave. La chiave non è nella repo.

## Crediti

Carattere Cometa Sans, derivato da Fredoka (condensato, peso 600), licenza SIL Open Font (`assets/fonts/OFL-Fredoka.txt`).
Ritratti, sfondi e illustrazioni generati con Animagine XL 4.0 Opt (licenza CreativeML Open RAIL++-M) dagli script in `tools/anime/`.
