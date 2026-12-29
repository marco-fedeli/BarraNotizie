# BarraNotizie

Una piccola barra per macOS che mostra le notizie di Google News nello spazio libero a destra del Dock.

![La barra in funzione](docs/demo.gif)

*Animazione dimostrativa con notizie e testate inventate.*

## Cosa fa

- Un titolo alla volta, dal più recente, con icona dell'argomento, fonte, numero e data
- Frecce `« »` per cambiare argomento e `‹ ›` per cambiare notizia
- Clic sul titolo: apre l'articolo nel browser
- Icona dei due fogli: copia titolo, fonte, data e link
- Pallino rosso sulle notizie arrivate con un aggiornamento
- Si ferma quando ci passi sopra con il mouse
- Clic destro: argomenti (anche personalizzati), numero di notizie (20–100), tempo di scorrimento, avvio al login

## Installazione

Servono gli strumenti da riga di comando di Xcode (`xcode-select --install`). Provata su macOS 27 con Apple Silicon.

```sh
./compila.sh
mkdir -p ~/Applications
cp -R BarraNotizie.app ~/Applications/
open ~/Applications/BarraNotizie.app
```

La voce **Avvia al login** funziona con l'app in `~/Applications`.

## Note

Le notizie arrivano dal feed RSS di Google News in italiano (ultimi 2 giorni). La barra è pensata per il Dock posizionato in basso.

## Licenza

[MIT](LICENSE)
