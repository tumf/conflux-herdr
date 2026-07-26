# conflux-herdr

A [Herdr](https://herdr.dev/) plugin pane that runs the [Conflux](https://cflx.dev/) TUI and reports its lifecycle state to the Agents list.

## Requirements

- Herdr 0.7.0 or later
- `cflx` on `PATH`
- macOS or Linux
- Perl 5

## Installation

```sh
./install.sh
```

The plugin uses Herdr's official plugin pane and agent-state CLI APIs. It does not replace or wrap the `cflx` command on `PATH`.

For normal `cflx` and `cflx tui` invocations, configure Conflux's external lifecycle integration with this plugin's adapter:

```jsonc
{
  "lifecycle_integration": {
    "command": ["/path/to/conflux-herdr/herdr-lifecycle-adapter"]
  }
}
```

The adapter reads Conflux lifecycle JSONL on stdin and reports `idle`, `working`, and `blocked` through the Herdr pane API. Outside a Herdr pane it exits without side effects. Herdr must recognize `cflx` as a foreground agent process to create and remove the Agents entry; the adapter supplies lifecycle state only.

If an older version installed `~/.local/bin/cflx`, remove that legacy shim before installing:

```sh
rm ~/.local/bin/cflx
rm -rf ~/.local/libexec/conflux-herdr
hash -r
```

Only remove these paths when `readlink ~/.local/bin/cflx` points to `~/.local/libexec/conflux-herdr/cflx`.

## Usage

Open the Conflux TUI in a new Herdr tab:

```sh
herdr plugin pane open --plugin tumf.cflx --entrypoint tui --placement tab
```

While the TUI is running, its pane appears as `cflx` in the Agents list.

- `Ready`: `idle`
- `Running` / `Stopping`: `working`
- Confirmation dialog: `blocked`
- Exit: removed from the Agents list

The regular `cflx` command and all subcommands continue to resolve directly to the installed Conflux binary.

## Uninstallation

```sh
./uninstall.sh
```

## Testing

```sh
make lint
make test
```
