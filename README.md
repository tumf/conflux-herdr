# conflux-herder

Herdr内で起動したConflux TUIをAgents一覧へ`cflx`として登録するintegration shimです。

## 必要条件

- Herdr 0.7.0以上
- `cflx`がインストール済み
- macOSまたはLinux
- Perl 5
- `~/.local/bin`が本物の`cflx`より前に`PATH`へ設定済み

## インストール

```sh
./install.sh
herdr plugin link "$PWD"
```

wrapperは`~/.local/libexec/conflux-herder`へコピーされ、`~/.local/bin/cflx`から参照されます。source checkoutを移動・削除しても動作します。

`herdr plugin install`のbuild hookは使用しません。Herdrはbuild後にcheckoutを移動し、plugin uninstall hookも提供しないため、PATH shimの導入には適しません。

## 利用

Herdrのshell paneで通常どおり起動します。

```sh
cflx
# または
cflx tui
```

TUI起動中、そのpaneがAgents一覧へ`cflx`として表示されます。

- `Ready`: `idle`
- `Running` / `Stopping`: `working`
- 確認ダイアログ: `blocked`
- 終了: Agents一覧から解除

`cflx --version`などTUI以外のサブコマンドは登録しません。Herdr外では本物の`cflx`へそのまま委譲します。Confluxが内部起動するOpenCode/Codexには親paneのHerdr環境を継承させません。

確認:

```sh
command -v cflx
herdr agent list
```

`command -v cflx`は通常`~/.local/bin/cflx`を返します。

## アンインストール

```sh
./uninstall.sh
herdr plugin unlink tumf.cflx
```

## テスト

```sh
make lint
make test
```
