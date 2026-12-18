# Studio UI · Catppuccin Mocha su Windows, KDE Plasma e macOS

Proposta del 18 dicembre 2026. **Sempre scuro:** Mocha fisso nelle app compatibili, modalità scura nativa altrove, nessun cambio automatico giorno/notte. Ghostty è configurato nel repository; nessun tema è stato applicato ai sistemi. Obiettivo: trovare data, finestre, applicazioni e comandi negli stessi posti, conservando le abitudini da tastiera. Il riferimento è una postazione con due OLED QHD affiancati; prevedere anche un portatile da lavoro.

## 1. Prima prova: quanto vetro serve?

Confrontare lo stesso contenuto, allo stesso ingrandimento, con due varianti. **A, consigliata:** barra e dock traslucide, pannelli quasi opachi, terminale opaco. **B:** mantenere barra e dock identiche e abbassare dal 92% al 78% l'opacità dei widget. Se una data o una cifra si perde sullo sfondo più chiaro, tornare ad A. Con riduzione della trasparenza attiva, usare superfici solide. Il blur dipende dal compositore; su Rainmeter basta un fondo uniforme.

Riferimenti visivi originali, non rendering del risultato combinato:

| [KDE Mocha](https://github.com/catppuccin/kde) · gerarchia | [Ghostty Mocha](https://github.com/catppuccin/ghostty) · leggibilità |
|---|---|
| ![Anteprima KDE](https://raw.githubusercontent.com/catppuccin/kde/main/Resources/LookAndFeel/Catppuccin-Mocha-Global/contents/previews/fullscreenpreview.jpg) | ![Anteprima Ghostty](https://raw.githubusercontent.com/catppuccin/ghostty/main/assets/mocha.webp) |

[DockLike: anteprima](https://github.com/ramensoftware/windows-11-taskbar-styling-guide/tree/main/Themes/DockLike) · [YASB: esempi](https://github.com/amnweb/yasb) · [Gadgets: moduli](https://github.com/SilverAzide/Gadgets) · [Palette](https://catppuccin.com/palette/)

## 2. Composizione e comportamento

```text
 PRINCIPALE · 2560 × 1440                 SECONDARIO · 2560 × 1440
 ┌────────────────────────────────────┐   ┌─────────────────────────┬───────────┐
 │ Launcher  1 2 3   Ora   Mic  Audio │   │                         │ Calendario│
 ├────────────────────────────────────┤   │                         │ 7 × 6     │
 │                                    │   │ Documentazione / chat  ├───────────┤
 │ Browser, editor o terminale         │   │                         │ CPU / GPU │
 │                                    │   ├─────────────────────────┤ Sensori   │
 │                                    │   │                         ├───────────┤
 │                                    │   │ Mail o terminale       │ Rete      │
 │        [ dock a scomparsa ]        │   │                         │ Meteo     │
 └────────────────────────────────────┘   └─────────────────────────┴───────────┘
```

- Una sola barra di stato principale dove consentito. In alto: launcher e spazi a sinistra, ora al centro se possibile, audio, microfono, connettività e notifiche a destra. Tenere la tray originale finché dialoghi, overflow e indicatori di registrazione sono accessibili. La barra Windows non include il menu globale di macOS.
- Dock: app frequenti nello stesso ordine relativo (browser, file, terminale, editor, comunicazione), indicatore distinto per finestra attiva e app aperta. Conservare i pin originali fino alla conferma. Su Windows il tema della barra può propagarsi a tutti i monitor.
- Secondario al 100%: margine 16, area app 2192, intervallo 16, colonna 320, margine 16 = 2560 px. Provare 34 px per la barra, 56 per la dock, 12 fra schede, 16 interni, raggio 14. Ricalcolare in unità logiche a DPI diversi. Sotto 1280 px di larghezza utile o con un solo monitor, mostrare il calendario su richiesta e nascondere le statistiche.
- Calendario mensile italiano, lunedì iniziale, sei righe riservate anche nei mesi brevi. Oggi: riempimento Mauve e cifra Crust; selezione: contorno e focus distinto. Frecce, ritorno a oggi e verifica cambio anno. Nessun account richiesto. La colonna resta libera con finestre affiancate; massimizzazione e schermo intero possono coprirla. Se deve resistere alla massimizzazione serve una prova separata di area riservata.
- Due viste con la stessa grafica: quotidiana (mese, CPU, GPU, sensori, rete, meteo) e diagnostica (anche dischi e processi). Conservare il layout originale completo. Se manca un sensore mostrare “—”, mai uno zero inventato. Evitare un secondo orologio o un visualizzatore audio fisso.

## 3. Regole condivise

| Ruolo | Valore iniziale | Uso |
|---|---|---|
| Crust / Mantle | `#11111B` / `#181825` | Fondo e vetro fumé |
| Base / Surface 0 | `#1E1E2E` / `#313244` | App e schede |
| Text / Subtext 0 | `#CDD6F4` / `#A6ADC8` | Valori e descrizioni |
| Mauve | `#CBA6F7` | Oggi, finestra attiva, focus |
| Blue / Teal | `#89B4FA` / `#94E2D5` | Serie dati con nome e unità |
| Peach / Red | `#FAB387` / `#F38BA8` | Avviso ed errore con icona e testo |

Font di sistema per i controlli nativi. Nei pannelli provare 14 px per testo, 16 per titoli, cifre tabulari per stabilizzare i valori. Conservare MesloLGS NF nei terminali dove disponibile e verificare i glifi Powerlevel10k. Confrontare contrasto sul colore **composito**, obiettivi 4,5:1 testo normale e 3:1 indicatori essenziali. Verificare anche in scala di grigi e da tastiera.

## 4. Quali componenti riusare

| Funzione | Windows 11 | CachyOS · KDE Plasma | macOS di lavoro |
|---|---|---|---|
| Barra | [YASB](https://github.com/amnweb/yasb/releases) in prova; se interferisce con la shell, barra nativa | Pannello Plasma con orologio e tray | Menu bar nativa |
| Dock | [Taskbar Styler](https://windhawk.net/mods/windows-11-taskbar-styler) + DockLike con auto-hide Windows | Secondo pannello flottante con gestore solo icone | Dock nativo a scomparsa |
| Colonna | Rainmeter [Gadgets](https://github.com/SilverAzide/Gadgets/releases) e [FancyZones](https://learn.microsoft.com/windows/powertoys/fancyzones) | Calendario e monitor di sistema Plasma, zone KWin | Widget Calendario se disponibile, affiancamento nativo; nessuna estensione obbligatoria |
| Ricerca | PowerToys Command Palette | KRunner | Spotlight |
| Tema | Dark nativo, preservare Nilesoft e Winhance | [Catppuccin KDE](https://github.com/catppuccin/kde/releases), prima solo colori per evitare reset del layout | Dark e accento viola se permessi; rispettare gestione aziendale |
| Terminale | Profilo aggiuntivo Windows Terminal con colori Mocha | Ghostty + tmux | Ghostty + tmux se consentito |
| Sfondo | [SandBlack](https://steamcommunity.com/sharedfiles/filedetails/?id=3047405322) locale facoltativo | Tinta Crust o sfondo locale scuro | Tinta Crust o sfondo consentito |

**Attività verificata al 18/12/2026:** YASB 2.0.9 (novembre), KDE 0.4.0 (agosto), Gadgets 7.10.0 presente anche nel README upstream (attività repository aprile). [Windhawk Mods](https://github.com/ramensoftware/windhawk-mods) ha attività a dicembre; questo non certifica DockLike sulla singola build. Prima di adottare una dipendenza verificare versione, licenza, issue aperte per la build e procedura di rimozione. Escludere il vecchio pacchetto Rainmeter Catppuccin dalla base. SandBlack resta un contenuto locale con manutenzione non accertata; usare Crust come alternativa senza dipendenze.

## 5. Continuità nelle app e nei dotfiles

- [Ghostty](../../private_dot_config/ghostty/config.tmpl): tema integrato `Catppuccin Mocha` ([istruzioni](https://github.com/catppuccin/ghostty)), MesloLGS NF 11, padding 10, sessione tmux automatica. Verificare il tema con `ghostty +list-themes` e la disponibilità del font su ciascun host. Per tornare al tema precedente ripristinare `theme = TokyoNight`.
- [Vim](../../dot_vimrc.tmpl) richiede già [Mocha](https://github.com/catppuccin/vim) con fallback silenzioso: verificare `:colorscheme`. Per [tmux](../../dot_tmux.conf.tmpl) provare prima i colori della status line esistente; [tema upstream](https://github.com/catppuccin/tmux) solo se serve. Conservare scorciatoie, true color, prompt e avvio automatico.
- [VS Code](https://github.com/catppuccin/vscode): tema ufficiale se consentito. Firefox, Teams, Outlook e Discord: tema scuro integrato come base. Editor, slicer e video restano opachi. Nessuna modifica globale ai processi delle app.
- Piano chezmoi: preferenza esplicita per host, disattivata di default, dati condivisi in `.chezmoidata/` e modelli in `.chezmoitemplates/`. Separare colori, ruolo dei monitor e opzioni di piattaforma. Verificare `.chezmoiignore`, percorsi Windows reindirizzati e host senza GUI. Non inserire percorsi utente, backup, eventi, ID hardware o pacchetti Steam nel repository. Mantenere separati i manifest: modificare `Winfile` può attivare uno script d'installazione.

## 6. Sequenza di studio e criteri di uscita

| Fase | Prova | Risultato necessario |
|---|---|---|
| 1 · Inventario | Confrontare dotfiles e stato reale su ciascun host. Annotare versioni, scaling, HDR, permessi e scorciatoie. Salvare profili locali e screenshot privati con dati fittizi. | Ripristino individuato per ogni componente; nessuna supposizione sulle macchine remote. |
| 2 · Confronto visivo | Preparare in HTML/CSS o Penpot due tavole QHD A/B con calendario di sei settimane, finestra chiara, terminale e stato di avviso. Ripetere su portatile. | Scegliere per leggibilità, spazio e accesso ai comandi. A parità preferire A. |
| 3 · Prova Windows | Layout Rainmeter separato con mese e un sensore; test FancyZones. Poi YASB, poi DockLike, uno alla volta. | Nessuna sovrapposizione, menu contestuale e tray utilizzabili, ripristino del layout iniziale. Solo dopo estendere agli otto moduli. |
| 4 · Prova applicazioni | Confrontare la stessa sessione Ghostty/tmux/Vim, una pagina web e una chat su tutte le piattaforme disponibili. | Colori semantici riconoscibili, glifi completi, nessuna regressione delle scorciatoie. |
| 5 · Plasma e macOS | Replicare con pannelli nativi, provare aggancio/sgancio schermo e spazi virtuali. | Documentare le differenze accettate. Su Mac gestito fermarsi alle opzioni autorizzate. |
| 6 · Riproducibilità | Renderizzare i template con `chezmoi execute-template`, quindi `chezmoi diff` e `chezmoi apply --dry-run` in ambiente isolato, profilo acceso e spento. | Nessuna installazione implicita, nessuna modifica estranea, secondo passaggio senza differenze. |

### Prove finali e ritorno allo stato precedente

1. Misurare per cinque minuti a condizioni uguali CPU/GPU e memoria: stato iniziale, pannelli soli, sfondo attivo, gioco fullscreen. Registrare differenze e scatti. Provare 30 fps, pausa con finestre massimizzate, arresto fullscreen e ripresa con Alt+Tab. Verificare entrambi i monitor. Nessuna promessa di consumo zero.
2. Provare chat + browser affiancati, condivisione schermo, cambio desktop, sospensione, riavvio e disconnessione del secondo monitor. Controllare che il calendario resti raggiungibile e che finestre e menu non finiscano fuori schermo.
3. OLED: conservare spegnimento automatico, verificare eventuale override di Awake. Ridurre elementi fissi luminosi, offrire una vista senza widget. Lo sfondo animato non protegge le aree coperte dai pannelli.
4. Se una prova fallisce, fermarsi all'ultimo componente: disabilitare la mod, chiudere YASB, ricaricare il layout Rainmeter originale o ripristinare il pannello nativo salvato. Verificare accesso a Start, tray, menu contestuale e terminale prima di proseguire. Evitare importazioni globali del registro.

### Scheda di valutazione da compilare in locale

| Host / build / scala | Variante | Mese leggibile e libero | Launcher, tray e focus | CPU/GPU prima → dopo | Ripristino provato | Esito |
|---|---|---|---|---|---|---|
| Windows | A / B | da provare | da provare | da misurare | da provare | aperto |
| Plasma | A / B | da provare | da provare | da misurare | da provare | aperto |
| macOS | nativa | da provare | da provare | da misurare | da provare | aperto |
