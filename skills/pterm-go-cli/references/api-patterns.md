# API Patterns

This file explains the recurring PTerm API patterns used across official examples.

## 1) Fluent Builder Pattern (`With...`)

Most printers are configured by chaining `With...` methods from a default printer.

Pattern:

```go
pterm.DefaultTable.WithHasHeader().WithData(data).WithBoxed().Render()
```

Use this pattern for quick customization without manually constructing printer structs.

## 2) Direct Render vs String Render

PTerm provides two output modes.

- Direct terminal output:
  - `Render()`
  - `Println()` / `Print()`
- Render to string for composition:
  - `Srender()`
  - `Sprint()` / `Sprintln()`

Use `Srender`/`Sprint` when output must be embedded into another printer, updated live, or post-processed before printing.

## 3) Live Lifecycle Pattern

Live printers follow start-update-stop lifecycle:

- Start: `Start(...)`
- Update in loop: `Update`, `UpdateText`, `UpdateTitle`, `Increment`, `Add`
- Stop/finalize: `Stop()`, or status ending methods for spinner (`Success`, `Fail`, `Warning`, `Info`)

Typical forms:

```go
area, _ := pterm.DefaultArea.Start()
area.Update("...")
area.Stop()
```

```go
spinner, _ := pterm.DefaultSpinner.Start("Working")
spinner.UpdateText("Still working")
spinner.Success("Done")
```

## 4) Interactive Prompt Pattern

Interactive printers are configured, then executed with `Show()`.

Examples:

- `DefaultInteractiveConfirm.Show("...")` returns `bool`
- `DefaultInteractiveSelect.WithOptions(...).Show()` returns selected option
- `DefaultInteractiveMultiselect.WithOptions(...).Show()` returns selected options
- `DefaultInteractiveTextInput.WithDefaultValue(...).Show("...")` returns string

Always handle errors and branch on user decision.

## 5) Common Option Families

These option names appear repeatedly across official examples.

- Layout and spacing:
  - `WithCenter`, `WithCenterEachLineSeparately`, `WithFullscreen`
  - `WithTopPadding`, `WithBottomPadding`, `WithLeftPadding`, `WithRightPadding`
- Data and structure:
  - `WithData`, `WithHasHeader`, `WithBoxed`
  - `WithBars`, `WithAxisData`, `WithPanels`
- Visualization behavior:
  - `WithHorizontal`, `WithShowValue`, `WithHeight`, `WithWidth`
  - `WithEnableRGB`, `WithLegend`, `WithGrid`
- Interactive controls:
  - `WithOptions`, `WithFilter`, `WithMask`, `WithDefaultValue`, `WithMultiLine`

## 6) Styling and Color APIs

PTerm supports ANSI styles and RGB styles.

- ANSI style creation:

```go
style := pterm.NewStyle(pterm.BgRed, pterm.FgLightGreen, pterm.Bold)
style.Println("styled")
```

- RGB usage:

```go
pterm.NewRGB(178, 44, 199).Println("custom RGB")
```

For gradients and fades, official examples use `RGB.Fade(...)` and `NewRGBStyle(...)`.

## 7) Logger and slog Integration

PTerm logger pattern:

```go
logger := pterm.DefaultLogger.WithLevel(pterm.LogLevelTrace)
logger.Info("hello", logger.Args("key", "value"))
```

`slog` bridge pattern:

```go
handler := pterm.NewSlogHandler(&pterm.DefaultLogger)
slogger := slog.New(handler)
slogger.Warn("warning")
```

## 8) Practical Decision Rules

- Use `Spinner` when total steps are unknown.
- Use `Progressbar` when total steps are known.
- Use `Table` for dense structured data.
- Use `Section`/`Header` for coarse visual grouping.
- Use `Area` for live replacement of existing terminal region.
- Use interactive printers only when stdin is interactive.

## 8.1) Runtime Mode and Fallback Strategy

Use this policy before selecting output style:

- Rich mode (TTY + human reader)
  - Allow colors, box layouts, live-updating printers, interactive prompts.
- Plain mode (CI or non-TTY)
  - Prefer one-line status output and deterministic tables.
  - Avoid blocking prompts and avoid repaint-heavy components.
- Machine mode (logs parsed by other tools)
  - Avoid ANSI styling, RGB gradients, spinner redraw sequences, and decorative wrappers.
  - Prefer stable, parse-friendly text lines.

If mode is unknown, default to plain mode behavior.

## 9) Error Handling Guidance

In production code, avoid discarding errors from:

- `Start`
- `Render` / `Srender`
- `Show`

Preferred pattern:

```go
spinner, err := pterm.DefaultSpinner.Start("Working")
if err != nil {
    return err
}
defer spinner.Stop()
```

## 10) Terminal Capability Caveats

- RGB/TrueColor output depends on terminal support.
- Behavior can differ across terminal emulators and CI environments.
- If output looks wrong in screenshots/markdown renderers, verify in a real terminal.
