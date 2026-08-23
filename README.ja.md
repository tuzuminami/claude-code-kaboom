<div align="center">

# KABOOM 💥

**Claude Codeのセッションがランダムに爆発します。以上です。**

完全に無意味なClaude Code Skill。<br>
**何もしません。派手に。**

<img src="assets/demo.svg" width="720" alt="Claude Codeのセッションが理由なく爆発し、何事もなかったかのように作業が続く様子。実際、何も起きていないので。">

[インストール](#インストール) · [使い方](#使い方) · [兵器庫](#兵器庫) · [安全性](#安全性--やらないことリスト) · [English](README.md)

</div>

---

普通にコーディングしています。Claudeがファイルを読み、バグを直し、生産的に働いています。突然:

```text
                     _.-~~~~~-._
                  .-~           ~-.
                 /    .-~~~-.      \
                |    (  ...  )      |
                 \    '-...-'      /
                  '-._         _.-'
                      )       (
                     (         )
                      |,,,,,,,|
                      |;;;;;;;|
                     /;;;;;;;;;\
                _.-~';;;;;;;;;;;'~-._
              (____;;;;;;;;;;;;;;;____)
                ~~~~~~~~~~~~~~~~~~~~~
              [ tactical mushroom deployed ]

   💥  PRODUCTIVITY INTERRUPTED  💥
```

何も壊れません。ファイルは一切触られていません。Claudeは爆発に気づいてすらいません —
爆発は表示専用のhookで描画され、モデルのコンテキストには一切入らないからです。
作業はそのまま続きます。

これが製品のすべてです。

## インストール

```bash
git clone https://github.com/tuzuminami/claude-code-kaboom ~/.claude/kaboom
~/.claude/kaboom/install.sh
```

Windows (PowerShell):

```powershell
git clone https://github.com/tuzuminami/claude-code-kaboom "$HOME\.claude\kaboom"
& "$HOME\.claude\kaboom\install.ps1"
```

Claude Codeを再起動すれば完了。設定は一切不要です。

インストーラーがやることは、`~/.claude/settings.json` に `PostToolUse` hookを
1つ追加(事前にバックアップ作成)し、`/kaboom` スキルをリンクするだけ。
冪等で、他の設定には触れません。短いので先に読めます: [`install.sh`](install.sh)

<details>
<summary>別の方法: プラグインとしてインストール</summary>

```text
/plugin marketplace add tuzuminami/claude-code-kaboom
/plugin install kaboom@claude-code-kaboom
```

注意: プラグイン経由の場合、手動コマンドは `/kaboom:kaboom` になります
(macOS/Linux。プラグインhookはbashを使用)。上のインストーラー経由なら
短い `/kaboom` が使えます。そのほうが客観的に面白いです。

</details>

## 使い方

使い方はありません。コーディングしてください。たまに爆発します。

### ランダム爆発

作業中、ツール実行が完了するたびにサイコロが振られます:

- 1ツールイベントあたり **約7%** の確率
- **ウォームアップ** — セッション開始直後の5イベントは爆発しない
- **クールダウン** — 8イベント以内に連続爆発しない

「ウザくならない程度にランダム」に調整済み。3つの数値はすべて
[設定可能](#設定)です。

### `/kaboom` — 手動起爆

運命を待てないときのために:

```text
/kaboom
/kaboom huge
/kaboom tiny
/kaboom nuclear
/kaboom cat
/kaboom surprise
```

スタイル: `classic` `mushroom` `anime` `tiny` `huge` `pixel` `typography`
`warning` `countdown` `overkill` `nuclear` `cat` `surprise`

## 兵器庫

ターミナルで崩れにくいオリジナル爆発AAが12種類、ランダムな一言と共に表示されます。
一部を紹介:

**`/kaboom tiny`**

```text
   . * .
  * boop *
   ' * '
(smallest possible kaboom)
```

**`/kaboom typography`**

```text
     ██╗  ██╗ █████╗ ██████╗  ██████╗  ██████╗ ███╗   ███╗
     ██║ ██╔╝██╔══██╗██╔══██╗██╔═══██╗██╔═══██╗████╗ ████║
     █████╔╝ ███████║██████╔╝██║   ██║██║   ██║██╔████╔██║
     ██╔═██╗ ██╔══██║██╔══██╗██║   ██║██║   ██║██║╚██╔╝██║
     ██║  ██╗██║  ██║██████╔╝╚██████╔╝╚██████╔╝██║ ╚═╝ ██║
     ╚═╝  ╚═╝╚═╝  ╚═╝╚═════╝  ╚═════╝  ╚═════╝ ╚═╝     ╚═╝
```

**`/kaboom warning`**

```text
      ┌───────────────────────────────────┐
      │  ⚠  WARNING: EXPLOSION IMMINENT   │
      │     (this warning is decorative)  │
      └───────────────────────────────────┘
                       .
                      . .
                   \  | |  /
                --  \ \|/ /  --
               ---- ( BOOM ) ----
                --  / /|\ \  --
                   /  | |  \
                      ' '
                       '
      ┌───────────────────────────────────┐
      │  ✓  EXPLOSION DELIVERED ON TIME   │
      └───────────────────────────────────┘
```

**`/kaboom cat`**

```text
            \    |    /
          .  \   |   /  .
        --- ( K A B O O M ) ---
          '  /   |   \  '
            /    |    \
             /\_/\
            ( o.o )   <- witnessed everything
             > ^ <       will testify to nothing
```

残り8種類は [`ascii/`](ascii/) にあります。`/kaboom surprise` でどうぞ。

## 設定

不要です。それでもいじりたい人向け:

| 環境変数 | デフォルト | 意味 |
|---|---|---|
| `KABOOM_CHANCE` | `7` | ツールイベントごとの爆発確率(%) |
| `KABOOM_COOLDOWN` | `8` | 爆発間の最低ツールイベント数 |
| `KABOOM_WARMUP` | `5` | セッション開始直後の静穏イベント数 |
| `KABOOM_DISABLED` | `0` | `1` でアンインストールせずミュート |

`~/.claude/settings.json` に設定:

```json
{
  "env": { "KABOOM_CHANCE": "15" }
}
```

または `~/.claude/kaboom.config.json` を作成:

```json
{ "chance": 15, "cooldown": 6, "warmup": 3 }
```

環境変数が設定ファイルより優先されます。`KABOOM_CHANCE=100` も立派な人生の選択です。

## 安全性 / やらないことリスト

ネタですが、実装はネタではありません。hookの契約はこれだけ:
exit `0` で終了し、何も出力しないか、表示専用の `systemMessage` を1つだけ出力する。

### コードを変更する?

しません。

### Claudeに爆発は見える?

見えません。ランダムhookはClaude Codeの `systemMessage` を使います。これは
**あなた**に表示されるもので、公式ドキュメントに明記されている通りモデルの
コンテキストには追加されません。AAがClaudeに届くことはなく、Claudeの推論・
ツール結果・意思決定はkaboomなしのセッションと完全に同一です。

手動 `/kaboom` の唯一の痕跡は、スキル自身の指示文と、Claudeが約80バイトの
ダミーファイル(「起爆装置」)を1つ読むことだけ。AA本体はやはり表示専用
チャンネルを通ります。

### ツール実行をブロック・改変・遅延させる?

しません。ツール完了**後**の `PostToolUse` で動き、常に exit `0`、
`decision` / `continue` / `additionalContext` / `suppressOutput` などの
動作変更フィールドは一切出力しません。[テストで保証しています](tests/test_hook.sh)。

### テレメトリーは?

送りません。

### ネットワークアクセスは?

しません。このリポジトリにネットワーク呼び出しは1つも存在しません。

### ディスクには何を書く?

ウォームアップ/クールダウン用の約10バイトのカウンターファイルを、専用の
一時ディレクトリに書くだけ。コード・プロンプト・トランスクリプトは読みません。

### なぜこれが存在するの?

はい。

## アンインストール

```bash
~/.claude/kaboom/uninstall.sh   # Windowsは uninstall.ps1
```

インストーラーが追加したものだけを削除します。他のhookや設定は無事です。
爆発と同じく、最初から何も壊していないので。

## プライバシー

Kaboomは:

- コードを読みません
- プロンプトを読みません
- トランスクリプトを読みません
- 何もアップロードしません
- APIを呼びません
- アナリティクスを収集しません
- プロジェクトを変更しません

## なぜ?

> コーディングアシスタントが生産的になりすぎたからです。

## ライセンス

[MIT](LICENSE)。用法用量を守って爆発してください。

---

<div align="center">

*スレッドが無事爆発したなら、このソフトウェアは意図通りに動作しています。*

</div>
