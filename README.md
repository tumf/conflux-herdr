# conflux-herdr

An integration shim that registers the Conflux TUI running inside Herdr as `cflx` in the Agents list.

## Requirements

- Herdr 0.7.0 or later
- `cflx` installed
- macOS or Linux
- Perl 5
- `~/.local/bin` configured in `PATH` before the real `cflx`

## Installation

```sh
./install.sh
herdr plugin link "$PWD"
```

The wrapper is copied to `~/.local/libexec/conflux-herdr` and referenced by `~/.local/bin/cflx`. It continues to work if the source checkout is moved or deleted.

This project does not use the `herdr plugin install` build hook. Herdr moves the checkout after the build and provides no plugin uninstall hook, making it unsuitable for installing a PATH shim.

## Usage

Start Conflux normally in a Herdr shell pane.

```sh
cflx
# or
cflx tui
```

While the TUI is running, its pane appears as `cflx` in the Agents list.

- `Ready`: `idle`
- `Running` / `Stopping`: `working`
- Confirmation dialog: `blocked`
- Exit: removed from the Agents list

Non-TUI subcommands such as `cflx --version` are not registered. Outside Herdr, the shim delegates directly to the real `cflx`. OpenCode and Codex processes launched internally by Conflux do not inherit the parent pane's Herdr environment.

Verify the installation:

```sh
command -v cflx
herdr agent list
```

`command -v cflx` normally returns `~/.local/bin/cflx`.

## Uninstallation

```sh
./uninstall.sh
herdr plugin unlink tumf.cflx
```

## Testing

```sh
make lint
make test
```
