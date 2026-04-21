# Quick Recipes

Practical, copy-ready patterns using official PTerm APIs.

## 1) Status Messages and Sections

Use for straightforward command progress and outcomes.

```go
package main

import "github.com/pterm/pterm"

func main() {
    pterm.DefaultSection.Println("Build")
    pterm.Info.Println("Compiling package...")
    pterm.Success.Println("Build complete")
}
```

## 2) Spinner for Unknown Duration

Use when total work is unknown.

```go
package main

import (
    "time"

    "github.com/pterm/pterm"
)

func main() {
    spinner, err := pterm.DefaultSpinner.Start("Installing dependencies")
    if err != nil {
        pterm.Error.Printfln("failed to start spinner: %v", err)
        return
    }

    time.Sleep(2 * time.Second)
    spinner.UpdateText("Finalizing")
    time.Sleep(1 * time.Second)

    spinner.Success("Dependencies installed")
}
```

## 3) Progress Bar for Known Total

Use when total steps are known.

```go
package main

import (
    "time"

    "github.com/pterm/pterm"
)

func main() {
    items := []string{"lint", "test", "build"}

    pb, err := pterm.DefaultProgressbar.WithTotal(len(items)).WithTitle("Running pipeline").Start()
    if err != nil {
        pterm.Error.Printfln("failed to start progress bar: %v", err)
        return
    }

    for _, step := range items {
        pb.UpdateTitle("Running " + step)
        time.Sleep(700 * time.Millisecond)
        pb.Increment()
    }

    pb.Stop()
    pterm.Success.Println("Pipeline done")
}
```

## 4) Table Output

Use for structured summaries.

```go
package main

import "github.com/pterm/pterm"

func main() {
    data := [][]string{
        {"Service", "Latency"},
        {"auth", "31ms"},
        {"billing", "58ms"},
    }

    if err := pterm.DefaultTable.WithHasHeader().WithData(data).WithBoxed().Render(); err != nil {
        pterm.Error.Printfln("failed to render table: %v", err)
    }
}
```

## 5) Select Menu Input

Use for controlled single-choice input.

```go
package main

import "github.com/pterm/pterm"

func main() {
    choice, err := pterm.DefaultInteractiveSelect.
        WithOptions([]string{"dev", "staging", "prod"}).
        Show()
    if err != nil {
        pterm.Error.Printfln("failed to show select input: %v", err)
        return
    }

    pterm.Info.Printfln("Selected: %s", pterm.Cyan(choice))
}
```

## 6) Confirm Prompt for Risky Actions

Use before destructive operations.

```go
package main

import "github.com/pterm/pterm"

func main() {
    ok, err := pterm.DefaultInteractiveConfirm.Show("Delete all generated files?")
    if err != nil {
        pterm.Error.Printfln("failed to show confirm input: %v", err)
        return
    }
    if !ok {
        pterm.Warning.Println("Cancelled")
        return
    }

    pterm.Success.Println("Proceeding with cleanup")
}
```

## 7) Text Input with Masking

Use for secrets or sensitive values.

```go
package main

import "github.com/pterm/pterm"

func main() {
    token, err := pterm.DefaultInteractiveTextInput.
        WithMultiLine(false).
        WithMask("*").
        Show("API token")
    if err != nil {
        pterm.Error.Printfln("failed to read token input: %v", err)
        return
    }

    if token == "" {
        pterm.Error.Println("Token is required")
        return
    }

    pterm.Success.Println("Token captured")
}
```

## 8) Compose Output with `Srender` and `Area.Update`

Use when live output must display complex renderables.

```go
package main

import (
    "time"

    "github.com/pterm/pterm"
)

func main() {
    area, err := pterm.DefaultArea.Start()
    if err != nil {
        pterm.Error.Printfln("failed to start area: %v", err)
        return
    }
    defer area.Stop()

    for i := 0; i < 3; i++ {
        rendered, _ := pterm.DefaultTable.WithHasHeader().WithData([][]string{
            {"Tick", "Value"},
            {"count", pterm.Sprintf("%d", i)},
        }).Srender()

        area.Update(rendered)
        time.Sleep(time.Second)
    }
}
```

## 9) Runtime Mode Switch (Rich vs Plain)

Use plain output in CI/non-interactive mode.

```go
package main

import (
    "os"

    "github.com/pterm/pterm"
)

func main() {
    isCI := os.Getenv("CI") != ""

    if isCI {
        pterm.Info.Println("plain mode: running in CI")
        return
    }

    spinner, err := pterm.DefaultSpinner.Start("rich mode: preparing")
    if err != nil {
        pterm.Error.Printfln("failed to start spinner: %v", err)
        return
    }
    spinner.Success("ready")
}
```
