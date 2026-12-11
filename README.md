# Simulatore di barra

Allenamento alla barra su uno sloop di circa 11 m, armato a 7/8, con crocette acquartierate e sartie volanti. Non c'è il patarazzo.

Il bersaglio principale è un'applicazione desktop (Windows, macOS, Linux) fatta con Godot 4.8. L'export Web resta possibile per una demo, anche su Netlify.

## Avvio

Serve Godot 4.8 o successivo, edizione standard.

```bash
godot --path .
```

Oppure apri `project.godot` nell'editor e premi Play.

Test della fisica, senza finestra:

```bash
godot --headless --path . --script res://tests/physics_test.gd
```

## Export desktop

Installa i template di export della stessa versione di Godot, poi:

```bash
mkdir -p export
godot --headless --path . --export-release "Linux" export/sailsimulator-linux.x86_64
godot --headless --path . --export-release "Windows" export/sailsimulator-windows.exe
godot --headless --path . --export-release "macOS" export/sailsimulator-macos.zip
```

L'export macOS da Linux produce il pacchetto, senza firma Apple.

Demo web opzionale:

```bash
godot --headless --path . --export-release "Web" export/web/index.html
```

Su Netlify pubblica la cartella `export/web`.

## Comandi

| Tasto | Azione |
| --- | --- |
| ← → oppure A D | Sposta la barra |
| Q E | Lasca / cazza la randa |
| Z C | Lasca / cazza il fiocco |
| 1–8 | Scenari |
| R | Riparti dallo scenario |
| H | Comandi |
| Mouse | Trascina in orizzontale per muovere la barra |
| Stick sinistro | Barra, se c'è un gamepad |

Barra a sinistra: il timone va a dritta e la prua accosta a dritta.

Il timoniere siede sopravento. Quando la prua passa al vento e cambia mura, si sposta sull'altro lato.

## Cosa simula il modello

Il modello sta in `scripts/boat_physics.gd`. I coefficienti in cima al file sono pensati per essere ritoccati.

- Vento reale: direzione di provenienza e intensità, impostate dallo scenario.
- Vento apparente: vento reale meno la velocità della barca sul fondo, corrente compresa.
- Andature ricavate dall'angolo del vento reale rispetto alla prua: prua al vento, bolina stretta, bolina larga, traverso, lasco, gran lasco, poppa.
- Randa e fiocco con portanza e resistenza in funzione dell'angolo di incidenza. La scotta cambia l'angolo del boma o del fiocco. Una vela troppo lasca fileggia; una vela troppo cazzata stalla. In poppa prevale la resistenza.
- La spinta avanza la barca. La forza laterale produce sbandamento e un poco di scarroccio.
- Resistenza di carena, con un aumento vicino alla velocità di dislocamento. Non c'è planata.
- Timone: l'efficacia cresce con la velocità sull'acqua. A barca ferma la barra conta poco.
- Barra orziera: con lo sbandamento, e con più spinta di randa che di fiocco, la barca tende a orzare. Il contrario, più lieve, è la barra poggera.
- Corrente: sposta la rotta sul fondo. In due scenari la corrente cambia dopo qualche decina di secondi.
- Mure: il lato del vento apparente decide sopravento e la posizione del timoniere.

## Cosa non simula

- Onde che muovono la carena, beccheggio e rollio dinamico oltre lo sbandamento quasi statico.
- Forma reale del piano velico, twist, carrello, vang, tesabase, albero flessibile.
- Scia, interferenza tra randa e fiocco, raffiche spaziali. Il vento è uniforme.
- Virata e strambata come manovre con inerzia delle vele: le vele passano sottovento da sole quando cambia il lato del vento.
- Equipaggio, peso mobile, terzaroli.
- Collisione con costa, rocce o fondale.
- Strumenti da regata, polari misurate, idrodinamica CFD.

Le andature e i tempi di risposta sono plausibili per l'insegnamento, non una previsione di prestazione di una barca reale.

## Scenari

1. Bolina stretta
2. Bolina larga
3. Traverso
4. Lasco
5. Poppa
6. Virata
7. Corrente al traverso, che poi cambia
8. Corrente contraria, che poi cambia
