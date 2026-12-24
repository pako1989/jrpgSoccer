# Tiro Cometa

JRPG di calcio in stile anime, fatto con Godot 4.8 per Android. Personaggi, storia, grafica e musica sono originali.

Leo torna a Porto Sereno con il pallone di cuoio del nonno e guida le Comete nella Coppa dei Due Mari: cinque capitoli, cinque avversari.

## Come si gioca

- **Corsa:** trascina il dito a sinistra per guidare chi ha il pallone (o il difensore). Senza tocchi si muove da solo.
- **COMANDI:** ferma l'azione per passare o tirare.
- **Duelli:** Contrasto ferma il dribbling, Intercetto ferma i passaggi, Blocco ferma i tiri. L'indizio sull'avversario è quasi sempre vero.
- **Grinta (G):** serve per le tecniche speciali. Anche i portieri si stancano a forza di parare.
- **Tecniche combinate:** servono due giocatori vicini, e tutti e due spendono grinta.
- **Cambi:** correndo ci si stanca e si rende meno. Dal capitolo 2 ci sono quattro riserve e tre cambi a partita (Pausa o intervallo).
- **Difficoltà:** Facile, Normale o Difficile, modificabile nelle Opzioni.
- **Tra le partite:** allenamenti, schede dei giocatori, modulo, amichevoli. Il salvataggio è automatico.

## Aprire il progetto

Apri `project.godot` con Godot 4.8 e premi F5. Sul PC il mouse fa da dito e le frecce muovono il giocatore.

## Struttura

| Cartella | Contenuto |
|---|---|
| `data/` | squadre, tecniche e storia in JSON, modificabili senza toccare il codice |
| `scripts/match_sim.gd` | regole della partita, senza grafica |
| `scripts/match_view.gd`, `scripts/cutscene.gd` | schermata della partita e scene d'azione |
| `tools/` | generatori Python di sprite, sfondi e musica (servono Pillow, NumPy e ffmpeg) |
| `tests/` | test automatici, bilanciamento, cattura delle schermate |

Se cambi l'aspetto di un personaggio in `data/teams.json`, rilancia `tools/gen_portraits.py`, `tools/gen_field.py` e `tools/gen_action.py`.

## Test ed esportazione

```bash
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/balance.gd -- falco n=24 caso=0.25
tools/export_apk.sh percorso/della/chiave.keystore
```

Per aggiornare un'app già installata bisogna firmare sempre con la stessa chiave. La chiave non è nella repo.

## Crediti

Carattere Jersey 10, licenza SIL Open Font (`assets/fonts/OFL.txt`).
