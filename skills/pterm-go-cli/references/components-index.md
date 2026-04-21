# Components Index

Use this index to map user intent to the right PTerm component quickly.

## Status and Structure

- `Info`, `Success`, `Warning`, `Error`
  - Best for prefixed status messages.
  - Typical API: `pterm.Info.Println("...")`
- `DefaultSection`
  - Best for lightweight section separators.
  - Typical API: `pterm.DefaultSection.Println("Title")`
- `DefaultHeader`
  - Best for high-visibility headers.
  - Common options: `WithFullWidth`, `WithMargin`, `WithBackgroundStyle`, `WithTextStyle`

## Layout and Composition

- `DefaultBox`
  - Best for framing content.
  - Common options: title placement and paddings.
- `DefaultPanel`
  - Best for multi-column or matrix layouts.
  - Typical API: `WithPanels(...).Render()` or `Srender()`.
- `DefaultCenter`
  - Best for centered blocks.
  - Option: `WithCenterEachLineSeparately`.

## Lists, Tables, and Trees

- `DefaultBulletList`
  - Best for hierarchical bullet items.
  - Common option: `WithItems`.
- `DefaultTable`
  - Best for tabular data.
  - Common options: `WithData`, `WithHasHeader`, `WithBoxed`, alignment options.
- `DefaultTree`
  - Best for hierarchy and path-like structures.

## Charts and Metrics

- `DefaultBarChart`
  - Best for quick comparisons.
  - Common options: `WithBars`, `WithHorizontal`, `WithShowValue`, `WithHeight`, `WithWidth`.
- `DefaultHeatmap`
  - Best for matrix-like intensity data.
  - Common options: `WithData`, `WithAxisData`, `WithEnableRGB`, `WithLegend`, `WithGrid`.

## Live and Progress Components

- `DefaultSpinner`
  - Unknown duration tasks.
  - Lifecycle: `Start` -> `UpdateText` -> `Success`/`Fail`/`Stop`.
- `DefaultProgressbar`
  - Known total tasks.
  - Lifecycle: `WithTotal(...).Start` -> `Increment`/`Add` -> `Stop`.
- `DefaultArea`
  - Re-render changing content in place.
  - Lifecycle: `Start` -> `Update` -> `Stop`.
- `DefaultMultiPrinter`
  - Concurrent live outputs with separate writers.

## Interactive Input

- `DefaultInteractiveConfirm`
  - Binary confirmation (`yes/no`).
- `DefaultInteractiveContinue`
  - Pause/wait for user continuation.
- `DefaultInteractiveSelect`
  - Single selection from options.
- `DefaultInteractiveMultiselect`
  - Multiple selections from options.
- `DefaultInteractiveTextInput`
  - Free-form text input.
  - Common options: `WithDefaultValue`, `WithMultiLine`, `WithMask`.

## Color and Styling

- Color helpers: `pterm.Red(...)`, `pterm.Green(...)`, etc.
- Style builder: `pterm.NewStyle(...)`
- RGB helpers: `pterm.NewRGB(...)`, `pterm.NewRGBStyle(...)`

Use RGB only when terminal support is acceptable for the target environment.

## Logger and slog

- `DefaultLogger`
  - Structured terminal logging with levels and args.
  - Common APIs: `WithLevel`, `Trace`, `Debug`, `Info`, `Warn`, `Error`, `Args`, `ArgsFromMap`.
- `NewSlogHandler`
  - Adapter to use Go `log/slog` with PTerm output.

## Canonical Method Pattern Summary

Most components follow one or more of these patterns:

- Configure: `pterm.DefaultX.With...`
- Print directly: `.Render()` / `.Println()`
- Render to string: `.Srender()` / `.Sprint()`
- Lifecycle: `.Start()` -> updates -> `.Stop()`
- Interactive: `.Show()`
