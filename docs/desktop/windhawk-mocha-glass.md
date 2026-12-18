# Windhawk — Catppuccin Mocha Dark Glass

Configurazione coordinata per i mod Windhawk su Windows 11.

## 1. `Windows 11 Taskbar Styler` (già applicato)

Tema base: **`DockLike`**, `clickThroughTaskbar: 1`.

```yaml
styleConstants:
  - DockBackground=<WindhawkBlur BlurAmount="18" TintColor="#C7181825"/>
  - DockTopGap=3
  - DockBottomGap=1
controlStyles:
  - target: Taskbar.TaskbarFrame > Grid#RootGrid > Taskbar.TaskbarBackground > Grid
    styles:
      - CornerRadius=12
      - BorderThickness=1
      - BorderBrush=#2ECBA6F7
  - target: Grid#IconPanel@RunningIndicatorStates > Rectangle#RunningIndicator, Taskbar.TaskListLabeledButtonPanel@RunningIndicatorStates > Rectangle#RunningIndicator
    styles:
      - Fill=#CBA6F7
      - Fill@ActiveRunningIndicator=#CBA6F7
  - target: Taskbar.TaskbarBackground#HoverFlyoutBackgroundControl > Grid > Rectangle#BackgroundFill
    styles:
      - Fill:=<WindhawkBlur BlurAmount="18" TintColor="#D9181825"/>
  - target: MenuFlyoutPresenter > Border
    styles:
      - Background:=<WindhawkBlur BlurAmount="18" TintColor="#E6181825"/>
      - BorderBrush=#2ECBA6F7
      - BorderThickness=1
      - CornerRadius=12
  - target: TextBlock#TimeInnerTextBlock, TextBlock#DateInnerTextBlock, TextBlock#LabelControl
    styles:
      - Foreground=#CDD6F4
```

## 2. Altri mod Windhawk consigliati (da installare in Windhawk → Explore)

- **`Windows 11 Start Menu Styler`** → Tema **`TintedGlass`** (o `WindowGlass`).
- **`Windows 11 Notification Center Styler`** → Tema **`TintedGlass`**.
- **`Translucent Windows`** + **`Windows 11 File Explorer Styler`** → Tema **`Translucent Explorer11`** per Esplora File traslucido.
  - Limitare `Include` di `Translucent Windows` ai soli processi di sistema (`explorer.exe|ApplicationFrameHost.exe|SystemSettings.exe|Taskmgr.exe|control.exe|regedit.exe|mmc.exe`) e `BackgroundEffects.AccentBlurBehind` = `A6181825` per non rendere illeggibili app come Elegoo Slicer, browser o editor.
