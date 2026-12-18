# Neovim su Windows · prima prova

Da PowerShell apri `nvim "$HOME\Documents\Prova-Neovim.txt"`. È un file di esercizio. Git usa VS Code per i messaggi di commit.

1. Premi `i` (inserimento) e scrivi una riga. Puoi spostare il cursore con le frecce o il mouse.
2. Premi `Esc` per tornare alla modalità normale. Se ti perdi, ricomincia da `Esc`.
3. Premi `F2` o `Ctrl+S` per salvare. Su alcuni portatili usa `Fn+F2`.
4. In modalità normale, `yy` copia la riga, `p` la incolla sotto, `u` annulla, `Ctrl+R` ripete.
5. Premi `/`, scrivi una parola e premi Invio. `n` trova il risultato successivo. `:noh` seguito da Invio spegne l'evidenziazione.
6. `F10` chiude la finestra chiedendo cosa fare se ci sono modifiche. In alternativa `Esc` e `:wq` seguito da Invio salva ed esce. `:q!` scarta le modifiche non salvate.

Per il corso interattivo integrato, digita `:Tutor` e premi Invio. Per avviare senza personalizzazioni usa `nvim --clean`.
