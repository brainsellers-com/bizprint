---
version: "1.3.2"
has_placeholders: true
description: "PowerShell 実行環境ルール（UTF-8、AWS CLI 文字コード、エイリアス禁止、パイプ注意、Python UTF-8、ドットを含む -D 引数の引用符）"
---

# PowerShell 実行環境ルール

本プロジェクトの開発・運用は Windows + PowerShell (pwsh) を前提とする。
チーム共通で利用可能なツールは PowerShell と Python 3。`jq` は未導入。

## API レスポンスの文字化けを見たら表示側を疑う

バックエンド/フロントエンドの API レスポンス（`curl.exe` で取得したもの）は **すべて UTF-8 で返却される** 前提が成立している場合、
コンソール上で日本語が化けて見えたら **サーバー側のバグではなく PowerShell コンソールの表示レイヤー（cp932）による化け** である可能性が高い。
まず次のいずれかの方法で UTF-8 表示にしてから再確認すること:

```powershell
# セッションのコンソール出力を UTF-8 に切替
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

# または、レスポンスをファイル保存して UTF-8 対応エディタ / Read ツールで読む
curl.exe -sS -H "X-API-Key: $apikey" "https://..." -o $env:TEMP\resp.json

# または、Python3 の json.tool で整形（--no-ensure-ascii で日本語をそのまま出力）
curl.exe -sS -H "X-API-Key: $apikey" "https://..." -o $env:TEMP\resp.json
python3 -m json.tool --no-ensure-ascii $env:TEMP\resp.json
```

生バイト列を検証したい場合は `od -c` や Python3 の `.encode('utf-8').hex()` を使う。

**AWS CLI（`aws`）の出力にはこの対処は当てはまらない。** Windows の AWS CLI v2 は既定で cp932 を出力するため、`[Console]::OutputEncoding` を UTF-8 にするだけでは、受け取った時点で日本語が U+FFFD に置き換わる（不可逆）。次節に従うこと。

## AWS CLI の出力・入力の文字コード

Windows の AWS CLI v2 は、既定で stdout / stderr に cp932 を使う。PowerShell 7 は native コマンドの出力を `[Console]::OutputEncoding` で解釈するため、Console が UTF-8（Claude Code の既定）だと cp932 のバイト列が UTF-8 として読まれ、日本語が U+FFFD に化ける。一度化けた値は元に戻せない。サーバー側（CloudWatch Logs・Aurora 等）のデータは正常で、取得の過程で化けている。

### 出力を受け取る手順（必須）

`PYTHONUTF8=1` と Console の UTF-8 を**両方**設定する。どちらか一方だけでは直らない（Console だけ UTF-8 にすると化ける。`PYTHONUTF8=1` だけで Console が cp932 だと逆に化ける）。

```powershell
$env:PYTHONUTF8 = '1'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# 変数に受ける
$r = aws logs filter-log-events ... --output json | ConvertFrom-Json

# ファイルに書く（pwsh 7.4 以降の > は native コマンドのバイト列をそのまま書くため UTF-8 になる）
aws logs filter-log-events ... --output json > $path

# 日本語を含む file:// 入力（--cli-input-json file:// / --sql file:// 等）を使う場合のみ
$env:AWS_CLI_FILE_ENCODING = 'UTF-8'
```

- `init-project` が `.claude/settings.json` の `env` に `PYTHONUTF8=1` を設定する。未設定の PJ や、Console の設定（ツール呼び出しごとに保持される保証がない）は、呼び出しの先頭で上記のとおり明示する
- 注意: `env` の `PYTHONUTF8=1` は AWS CLI だけでなく、Claude Code から起動するすべての Python プロセスで UTF-8 モードを有効にする（`open()` の既定エンコーディング等が cp932 から UTF-8 に変わる）。エンコーディング未指定で cp932 / Shift_JIS のファイルを読む既存 Python スクリプトがある PJ では挙動が変わる
- `PYTHONIOENCODING` は AWS CLI には効かない（Claude Code 環境に元々設定されていても化ける）
- `--output json` でも `text` でも同じ。json でも非 ASCII は `\uXXXX` にエスケープされず、生の文字で出力される
- 日本語を含む引数を直接渡すのは問題ない。`file://` で渡す UTF-8 のファイルだけ、既定では `text contents could not be decoded` で失敗するため `AWS_CLI_FILE_ENCODING=UTF-8` が必要（`PYTHONUTF8=1` では直らない）
- `PYTHONUTF8=1` がない既定の状態で、cp932 にない文字（絵文字等）を含む出力を得ようとすると、aws が `'cp932' codec can't encode character ...` で exit 255 になり、出力が途中で切れる。exit 255 と文字コードのエラーを見たら、このケースを疑う
- `aws logs` と `aws rds-data` のどちらでも同じ挙動を確認済み（`aws rds-data execute-statement` で取得した日本語の列値も、既定では U+FFFD に化け、上記の手順で正しく読める）
- 人が使う通常のターミナル（Console が cp932 の既定）では、環境変数を設定せずに使えば、cp932 で表せる文字に限り表示も変数受けも正しい（絵文字は上記のとおり exit 255、波ダッシュ U+301C は cp932 を経由して全角チルダ U+FF5E に変わる）。この手順は Console を UTF-8 にしている環境（Claude Code 等）向け。Console が cp932 のまま `PYTHONUTF8=1` だけを設定してはいけない
- `gh`（Go 製）はこの問題の影響を受けない

<!-- {{AWS_CLI_PJ_NOTES}} — AWS CLI の文字コードについて PJ 固有の補足があれば以下に追記 -->
⚠️ sync-rules placeholder — AWS CLI の文字コードについて PJ 固有の補足があれば追記すること。マーカー行は削除禁止（sync-rules 更新保護に必要）。
<!-- END {{AWS_CLI_PJ_NOTES}} -->

## `/dev/null` は使えない

Bash の `cmd > /dev/null` 相当は PowerShell では `| Out-Null` または `$null` への代入:

```powershell
# 出力を捨てる
cmd | Out-Null
$null = cmd

# AWS CLI など「出力ファイルパス」を要求するコマンドは $env:TEMP 配下を使う
aws lambda invoke --function-name xxx $env:TEMP\lambda_out.json
```

## `gh`/`aws` の出力を `python3 -c` 等にパイプしない

PowerShell のパイプは文字列処理が独自で、Python の f-string 内の `[`・`\"`・`#` などが途中で壊れることがある。また `.exe` 系コマンドの出力完了前にパイプが閉じられ「パイプを閉じています」エラーになる場合がある。

```powershell
# NG（壊れる可能性）
gh api "repos/{owner}/{repo}/issues" | python3 -c "import sys,json; ..."

# OK: --jq を使う（gh 組み込み）
gh api "repos/{owner}/{repo}/issues" --jq ".[].title"

# OK: 一旦変数に受けて ConvertFrom-Json で処理する
$json = gh api "repos/{owner}/{repo}/issues"
$json | ConvertFrom-Json | ForEach-Object { ... }

# OK: 一旦ファイルに保存してから python3 で読み込む
gh api "repos/{owner}/{repo}/issues" | Out-File $env:TEMP\issues.json -Encoding utf8
python3 -c "import json; d=json.load(open(r'$env:TEMP\issues.json', encoding='utf-8')); ..."
```

## Git Bash での MSYS パス変換

Git Bash 経由でコマンドを実行すると、`/aws/...`・`/v1/...` のような先頭スラッシュ引数が自動的に Windows パス（`C:/Program Files/Git/aws/...`）に変換されてしまう:

```bash
MSYS_NO_PATHCONV=1 aws ssm send-command --document-name "AWS-RunShellScript" ...
```

PowerShell から直接 `aws`/`gh` を呼ぶ場合は該当しない。

## Unix 互換エイリアスは使用禁止・PowerShell ネイティブコマンドレットを使う

PowerShell には `ls`・`cat`・`cp`・`mv`・`rm`・`mkdir`・`echo` 等の Unix 互換エイリアスが存在するが、**これらを使用してはいけない**。
PowerShell ネイティブのコマンドレットを使うこと。

| Unix 互換エイリアス | 使用禁止 | PowerShell ネイティブ（使用必須） |
|---|---|---|
| `ls` | 禁止 | `Get-ChildItem` |
| `cat` | 禁止 | `Get-Content` |
| `cp` | 禁止 | `Copy-Item` |
| `mv` | 禁止 | `Move-Item` |
| `rm` | 禁止 | `Remove-Item` |
| `mkdir` | 禁止 | `New-Item -ItemType Directory` |
| `echo` | 禁止 | `Write-Output`（または文字列を直接出力） |
| `pwd` | 禁止 | `Get-Location` |

**例外**: SSM Run Command の `--parameters 'commands=[...]'` のように Linux EC2 上で実行するコマンド文字列の中では Bash コマンドを使う（サーバー側は Linux）。

## `curl` は `.exe` を明示

PowerShell の `curl` は `Invoke-WebRequest` のエイリアスで挙動が異なる。HTTP クライアントとして `curl` を使うなら `curl.exe` と明示する:

```powershell
# NG: Invoke-WebRequest が呼ばれる
curl https://example.com/api

# OK: ネイティブの curl を使用
curl.exe -sS https://example.com/api
```

## Python スクリプトの UTF-8 出力

Windows の Python はデフォルトでシステムコードページ（cp932 / Shift_JIS）を stdout / stderr に使う。`Start-Process -RedirectStandardOutput` や `| Out-File` でログをファイルに書く場合、日本語が文字化けする。

### スクリプト側の対処（必須）

全 Python スクリプトの冒頭（import 直後）に以下を入れる:

```python
import sys
sys.stdout.reconfigure(encoding="utf-8")
sys.stderr.reconfigure(encoding="utf-8")
```

### 呼び出し側の対処（補助）

スクリプト側を修正できない場合は、環境変数で強制する:

```powershell
$env:PYTHONIOENCODING = "utf-8"
python3 script.py
```

`PYTHONIOENCODING` は Python スクリプト向け。AWS CLI（Python 製だが）の出力には効かないため、`PYTHONUTF8=1` を使う（「AWS CLI の出力・入力の文字コード」節）。

## ドットを含む `-D` 引数は引用符で囲む

PowerShell は、ネイティブコマンドに渡す `-Dfoo.bar=baz` を `-Dfoo` と `.bar=baz` の 2 つの引数に分割する。Maven では `Unknown lifecycle phase ".bar=baz"` になる。`"-Dfoo.bar=baz"` のように全体を引用符で囲めば分割されない。ドットを含まない `-Dtest=FooTest` は分割されない。

```powershell
# NG: -Dcheckstyle と .consoleOutput=true に分割される
mvn checkstyle:check -pl <module> -Dcheckstyle.consoleOutput=true

# OK: 引用符で囲む
mvn checkstyle:check -pl <module> "-Dcheckstyle.consoleOutput=true"

# -Dtest=FooTest はドットを含まないため分割されない（引用符は任意）。-pl には -am を付ける（maven-commands.md）
mvn test -pl <module> -am -Dtest=FooTest "-Dsurefire.failIfNoSpecifiedTests=false"
```

## 関連

- `gh-commands.md`: gh コマンド運用ルール
- `aws-environment.md`: AWS プロファイル運用（存在する PJ のみ）
- `known-pitfalls.md`: その他の既知の落とし穴
