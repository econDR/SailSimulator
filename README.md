# Simulatore di barra

Allenamento alla barra su uno sloop di circa 11 m, armato a 7/8, con crocette acquartierate e sartie volanti. Non c'è il patarazzo.

Il bersaglio principale è un'applicazione desktop (Windows, macOS, Linux) fatta con Godot 4.8. L'export Web resta possibile per una demo, anche su Netlify.

## Avvio

Serve Godot 4.8 o successivo, edizione standard.

```bash
godot --path .
```

Oppure apri `project.godot` nell'editor e premi Play.

Su un clone nuovo non serve importare a mano le classi: `main.gd` e i test usano `preload("res://scripts/...")`, così la prima esecuzione funziona anche senza la cache `.godot`.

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
| 1–9 e 0 | Scenari |
| Spazio | Tiene la barra senza muoverla |
| F B N | Motore avanti, retromarcia, folle |
| R | Riparti dallo scenario |
| H | Comandi |
| Mouse | Trascina in orizzontale per muovere la barra |
| Stick sinistro | Barra, se c'è un gamepad |

I comandi muovono l'estremità della barra (le mani) subito. La prua gira solo dopo, per effetto del timone e della fisica. Non c'è uno sterzo diretto sulla prua.

La barra è l'opposto del volante: barra a babordo → prua a dritta. Spingi o tira l'estremità verso di te / via da te (moto trasversale). Il perno (testa del timone / specchio di poppa) resta fuori campo in prima persona; entrambe le mani stanno sull'estremità libera, davanti al perno, e spingono o tirano insieme.

Il timoniere siede sempre sopravento, mai a cavalcioni sulla barra. Quando la prua passa al vento e cambia mura, si sposta tutto sull'altro sopravento.

La barra resta in mano solo mentre la tieni: frecce, A D, mouse premuto, stick, oppure Spazio. Se la lasci, non torna al centro e non resta ferma. Segue il carico idrodinamico del timone.

## Cosa simula il modello

Il modello sta in `scripts/boat_physics.gd`. I coefficienti in cima al file sono pensati per essere ritoccati.

- Vento reale: direzione di provenienza e intensità, impostate dallo scenario.
- Vento apparente: vento reale meno la velocità della barca sul fondo, corrente compresa.
- Andature ricavate dall'angolo del vento reale rispetto alla prua: prua al vento, bolina stretta, bolina larga, traverso, lasco, gran lasco, poppa.
- Randa e fiocco con portanza e resistenza in funzione dell'angolo di incidenza. La scotta cambia l'angolo del boma o del fiocco. Una vela troppo lasca fileggia; una vela troppo cazzata stalla. In poppa prevale la resistenza.
- La spinta avanza la barca. La forza laterale produce sbandamento e un poco di scarroccio.
- Resistenza di carena, con un aumento vicino alla velocità di dislocamento. Non c'è planata.
- Timone: l'efficacia cresce con la velocità sull'acqua. A barca ferma la barra conta poco.
- Carico sulla barra: il momento nasce dal flusso sul timone, dalla velocità, dall'angolo rispetto al flusso e dal verso del flusso. In marcia avanti il timone è stabile e il carico tende ad allinearlo al flusso. In retromarcia il timone è instabile: se la barra è libera, scappa verso il fine corsa.
- Barra orziera: con lo sbandamento, e con più spinta di randa che di fiocco, la barca tende a orzare. Il carico tira la barra verso sottovento. Il contrario, più lieve, è la barra poggera.
- Elica destrorsa: in retromarcia la poppa scarroccia a sinistra e la barra libera segue quel carico. In marcia avanti l'effetto evolutivo è più debole e di verso opposto. Il flusso dell'elica sul timone dà un poco di governo anche a barca lenta.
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
- Geometria reale del timone, compensazione, attrito dei frenelli. Il carico è un modello didattico.
- Motore come propulsione completa: niente marce, coppia, o curva di potenza. Serve a mostrare il carico in retromarcia.

Le andature e i tempi di risposta sono plausibili per l'insegnamento, non una previsione di prestazione di una barca reale.

## Vento predefinito

L'allenamento è ambientato sull'Alto Garda. In stagione, il pomeriggio, l'Ora da sud soffia spesso sui 12–16 nodi. Il valore predefinito è 14 nodi da sud. L'Ora tesa è 16 nodi. Il Pelèr del mattino, da nord, è 12–13 nodi. Sono valori tipici da allenamento, non una previsione.

## Scenari

1. Alto Garda — Ora, bolina, 14 nodi da sud
2. Alto Garda — Ora tesa, traverso, 16 nodi
3. Alto Garda — Pelèr, bolina, 13 nodi da nord
4. Bolina larga, Ora
5. Lasco, Ora
6. Poppa, Pelèr
7. Virata, Ora
8. Corrente al traverso, che poi cambia
9. Corrente contraria, che poi cambia
0. Retromarcia con elica destrorsa

Per sentire il carico: in bolina, tieni la barra un momento e poi lasciala. Il carico orziero la tira verso sottovento. Nello scenario 0, lascia la barra in retromarcia: scappa seguendo il carico del timone, e la prua accosta per l'effetto evolutivo. F, B e N cambiano la marcia anche negli altri scenari.
