# 製品概要
bizprint は [biz-Stream](https://www.tecnos.co.jp/bs/biz-stream/) 製品のダイレクト印刷・バッチ印刷機能を
オープンソース化したプロジェクトである（Apache License v2.0）。

サーバーサイドで印刷データ（spp ファイル）を生成し、クライアント（Windows サービス）が受信して印刷を実行する。

## biz-Stream との関係

bizprint は biz-Stream の印刷系モジュールを独立させたもの。

- **印刷系機能を改修する際は biz-Stream プロジェクトの対応モジュールも同時に改修すること。**

## モジュール構成
| モジュール | 言語 | 責務 |
|---|---|---|
| `bizprint-server-java` | Java | spp ファイル生成ライブラリ（サーバー側） |
| `bizprint-server-csharp` | C# | spp ファイル生成ライブラリ（サーバー側） |
| `bizprint-client` | C# | ダイレクト印刷・バッチ印刷 Windows クライアント |
| `pom.xml`（ルート） | Maven | 一括ビルド用親プロジェクト |
| `sample/` | — | サンプルコード・動作確認用資材 |

## ビルド

### 必要環境
- Windows 10 / Windows Server 2019 以上（.NET Framework 3.5 有効化）
- JDK 8 以上
- Maven 3.0.3 以上
- Visual Studio 2019 以上
- Inno Setup 6 以上
- Adobe Acrobat Reader（クライアント実行時に必要。ActiveX コントロールを利用）

### Claude Code 利用時の追加要件
- PowerShell 7+（pwsh）
- GitHub CLI (`gh`)

### 注意
- 暗号化キーはビルドのたびにランダム生成される。サーバー側とクライアント側で同じキーが必要なため、**一部モジュールのみのビルドは不可。必ず一括ビルドすること。**
- `mvn test -pl <module> -am` 等のモジュール指定実行でもキーが再生成され、既存の成果物とキーが一致しなくなる。手動で動作確認する前には一括ビルドすること。

### よく使うコマンド

```powershell
# 一括ビルド（JAVA_HOME に JDK 8 以上を設定済みであること。CI は JDK 21）
mvn clean install

# テスト実行
mvn test -pl bizprint-server-java -am

# CheckStyle チェック
mvn checkstyle:check -pl bizprint-server-java "-Dcheckstyle.consoleOutput=true"

# EditorConfig チェック
mvn editorconfig:check -pl bizprint-server-java
```

# 基本方針
- 既存の慣習（ライブラリ、フレームワーク、コーディングスタイル、命名規則）を尊重する。
- 機能追加やバグ修正の際はユニットテストを作成・更新する。省略する場合はユーザーに確認する。

# コーディング規約

- **Java**: JDK 8 互換。CheckStyle（`.claude/rules/java-checkstyle.md`）と EditorConfig（`.editorconfig`）に準拠。
- **C#**: .NET Framework 2.0 以上互換（動作確認は 4.6）。既存コードのスタイルに従う。

# ワークフロー（必須）

- コミット・プッシュ前に必ず `/bs-cc-plugins:maven-build` でローカルビルドを確認する（ドキュメントのみの変更を除く）。
- すべての変更は PR 経由で行う。
- PR 本文の「関連イシュー」に `#<イシュー番号>` を記述してイシューと連携する。closing keyword（`Closes` / `Fixes` / `Resolves`）は使わない（マージ時の自動クローズを防ぎ、CI 成功確認後に `/bs-cc-plugins:approve-pr` でクローズ判断するため）。
- CI が通っていない PR はマージしない。

## イシューラベル付与ルール

詳細は `.claude/rules/issue-labels.md` を参照。

### 新規イシュー作成時

| ブランチプレフィックス | type ラベル |
|---|---|
| `feature/` | `type: feature`（新規）または `type: enhancement`（既存改善） |
| `bugfix/` `hotfix/` | `type: bug` |
| `chore/` `docs/` `refactor/` `test/` | `type: task` |

`comp: *` はイシュー内容から判定する。横断タスクは `comp: general`。

## コミットメッセージ規約
- フォーマット: `<プレフィックス> <変更内容の要約（日本語）> (#<イシュー番号>)`
- プレフィックス: `feat:` / `fix:` / `chore:` / `docs:` / `refactor:` / `test:`
- 例: `fix: PDF出力時のフォント埋め込みエラーを修正する (#45)`
- Claude Code がコミットする場合は末尾に `Co-Authored-By: <モデル名> <noreply@anthropic.com>` を付与する。

## CI
- GitHub Actions（self-hosted Windows ランナー）で `config/ci-build.ps1`（`mvn clean install`）を実行。`build.yml` は、その前に固定の暗号化キーでのテスト用ビルド（`mvn clean verify`）も実行する。
- PR 作成時と main への push 時に自動実行。手動実行（`workflow_dispatch`）も可能。
- `release.yml`: タグ push 時にリリースワークフローを実行。
