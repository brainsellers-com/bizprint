---
version: "1.1.1"
has_placeholders: false
description: "全 PJ 共通の規範（PR レビューのルーティング、基本方針、AWS 環境・運用、安全・制約、出力規約、シェル・gh、ワークフロー、コミットメッセージ規約）"
---

# 全 PJ 共通の規範

全 PJ 共通の規範。sync-rules で配布するため、PJ で直接編集しない。
**PJ の CLAUDE.md に異なる定めがある場合は CLAUDE.md を優先する**（PJ 固有の例外は CLAUDE.md に書く）。
なお、優先の向きは `maven-commands.md`（ルール優先）と逆である。本ルールは PJ ごとに運用が異なりうる既定の規範であり、`maven-commands.md` は誤りを正す技術的な注意点であるため。

## PR レビューのルーティング（必須）

PR レビュー指示は、**必ず `/bs-cc-plugins:pr-review` スキルを使用する。** ビルトインの `/review` スキルや、自分で `gh pr diff` を取得して直接レビューすることは禁止。変更の大小・種類に関わらず例外なし。

## 基本方針

- 指示が曖昧な場合は必ず質問して確認する。
- 機能追加やバグ修正の際はユニットテストを作成・更新する（基準は `.claude/rules/test-requirements.md`。存在する場合）。
- **ビルド・テスト・実行はコマンド一発で完結させる**（例: `mvn`）。手動セットアップ前提の設計は避ける。
- **コンテキスト管理**: 大規模作業はフェーズ分けし、各フェーズ完了時に auto memory へ保存してセッション分割を提案する。
- **エラーの学習**: エラー解決直後に `feedback_command_pitfalls.md` へ記録。カテゴリ別に集約し重複は統合する。

## AWS 環境・運用

- **AWS CLI は必ずプロファイルを指定する。** デフォルトプロファイルでの操作は禁止（詳細: `.claude/rules/aws-environment.md`。存在する場合）
- **環境の起動停止・アクセス手順**: `.claude/rules/environment-operations.md`（存在する場合）
- **既知の落とし穴**: `.claude/rules/known-pitfalls.md`

## 安全・制約

- 破壊的コマンド（例: `rm`）はユーザー許可なく実行しない。
- 指示された範囲を超える無関係な変更はしない。
- 既定ブランチ・保護ブランチ（`main` / `develop` 等）への直接コミット・force push は禁止。
- 機密情報（APIキー、パスワード、トークン等）をソースコード・ログに含めない。
- **Agent ツールのサブエージェントはバックグラウンドで動作してよい。** 対話セッションでは fork mode が既定で有効なためサブエージェントは原則バックグラウンドで起動され、フォアグラウンドは指定できない。権限を要するツールの承認プロンプトはメインセッションに表示される（公式: https://code.claude.com/docs/en/sub-agents#run-subagents-in-foreground-or-background）。ただし `AskUserQuestion` はフォアグラウンド・バックグラウンドを問わずサブエージェント（fork を除く）では使えないため、ユーザー確認を含むスキル（`/start-task` 等）はサブエージェントに委任せずメインセッションで実行する。

## Claude Code の出力規約

- コード提示時は言語指定付きのMarkdownコードブロックを使う。
- コミュニケーションは簡潔かつ明確に行う。
- 丸数字（①②③等）は一切使用禁止。番号付きリスト（1. 2. 3.）を使うこと。これはソースコード、ドキュメント、Claude Code の回答すべてに適用する。

## シェル・gh

- **シェルは PowerShell を使用する。Bash ツールは使用しない。**（詳細: `.claude/rules/powershell-environment.md`）
- **`gh` コマンドの運用ルール**: 実行前に `.claude/rules/gh-commands.md` を参照すること。

## ワークフロー（必須）

- **リポジトリへのあらゆる変更は、必ず `/start-task`（`bs-cc-plugins` プラグイン）でイシュー作成・ブランチ作成してから行う。**
- ユーザーが「着手して」「やって」等と指示した場合でも、イシューとブランチが未作成なら先に作成する。
- ブランチ命名規則: `<種別>/<issue番号>`（例: `feature/123`, `bugfix/456`, `chore/789`）
- コミット・プッシュ前に必ずローカルビルドを確認する（ドキュメントのみの変更を除く）。
- **`infra/` 配下を変更した場合は、コミット前に `/gen-infra-docs` を実行してドキュメントを同期する。**
- PR 作成は `/create-pr`（`bs-cc-plugins` プラグイン）スキルに従う。
- **PR の承認・マージは方針承認型**（方針承認コメントがない PR はマージ不可。例外: Dependabot 統合 PR・sync-rules 同期 PR・逆マージ PR・リリース PR）。マージできる人・条件は `.claude/rules/pr-approval.md` を正とする

## コミットメッセージ規約

`<prefix> <要約> (#<イシュー番号>)` — prefix: `feat:`/`fix:`/`chore:`/`docs:`/`refactor:`/`test:`

Claude Code がコミットする場合は末尾に `Co-Authored-By: <モデル名> <noreply@anthropic.com>` を付与する（モデル名はシステムプロンプトから取得）。
