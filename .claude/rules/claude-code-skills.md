---
version: "1.10.1"
has_placeholders: true
description: "Claude Code スキル設定ルール（ディレクトリ構成・フロントマター・登録一覧・プラグイン優先順位）"
---

# Claude Code スキル設定ルール

このプロジェクトで Claude Code のカスタムスキルを追加・変更する際のルール。

## ディレクトリ構成（必須）

```
.claude/skills/<skill-name>/SKILL.md
```

- **ディレクトリ形式のみ有効**。フラット形式（`.claude/skills/<skill-name>.md`）では Claude Code に認識されない。
- `SKILL.md` はファイル名を大文字にすること。
- `SKILL.md` の先頭に YAML フロントマター（`name`, `description`）が必要。

```yaml
---
name: skill-name
description: スキルの説明
model: inherit
shell: powershell
---
```

- `model`, `shell` は必須。`shell` は `powershell` を指定する。
- **`effort` はインライン実行のスキルでは指定しない。** 公式 docs（code.claude.com/docs/en/skills の frontmatter 表）に「Overrides the session effort level」とあるのみで、上書きの持続範囲（ターン単位か否か）や `inherit` 相当の値が明記されていないため、model と同じ原則（セッション設定を上書きしない）を適用する。`effort` を指定してよいのは `context: fork` のスキルとエージェントのみ（`low` / `medium` / `high` から選択）。

### model 指定の原則

- **インライン実行のスキル（`context: fork` なし）は `model: inherit` を必須とする。** スキルの `model:` 上書きは「現在のターンの残り」に適用される（公式 docs の skills frontmatter 表「The override applies for the rest of the current turn」）ため、スキル実行後の同一ターンで行うコーディング等の後続作業が意図しないモデルで実行される。また、Claude が Skill ツールで自発的に呼び出した場合は `model:` / `effort:` が無視される既知バグがあり（anthropics/claude-code#98898）、挙動が不定になる。
- **model を指定してよいのは、`context: fork` のスキルとエージェントのみ。** fork スキルは単体で完結し、`AskUserQuestion` を使わず、会話文脈に依存しないものに限る（fork はサブエージェントとして隔離実行され、会話履歴を引き継がない）。
  - fork スキルの `model:` は fork 先サブエージェントのモデルになる（公式 docs: "With `context: fork`, the value sets the forked subagent's model instead"）。ただし Claude の Skill ツール経由で呼び出した場合にも適用されるかは本プラグインでは未検証（#79664 では有効と報告されている）。fork スキルを追加する際はサブエージェントの transcript の `model` で実測確認すること。
- `model` には `sonnet` / `opus` / `haiku`、または `claude-opus-5-5` のような具体的なモデルID文字列を指定できる。`fable` はユーザーが明示的に指定した場合のみ使用する。
- `haiku` は、fork スキル・エージェントで、コーディング・リポジトリ内ファイル編集・破壊的操作・品質判断を含まない用途に限り許可する。`effort` は `medium` 以上とする。前提: Anthropic API かつ Claude Code v2.1.293 以上（他プロバイダや旧バージョンでは Haiku 4.5（200k）に解決される）。

### モデル選択基準

下表は `context: fork` のスキルとエージェントに適用する（インライン実行のスキルは `model: inherit`）。

| 用途 | model |
|---|---|
| 設計・方針検討、レビュー（コード・設計書・plan）、根本原因の分析、トレードオフを伴う判断 | `opus`（必要に応じて具体 ID を個別指定） |
| 実装・修正・テスト作成、定型・オーケストレーション系、コードの挙動分析・影響範囲の特定 | `sonnet` |
| ドキュメント調査・情報収集・最新情報の確認（評価を伴わない事実の収集と要約。リポジトリ内ファイル編集・破壊的操作・品質判断を含まない。effort は medium 以上） | `haiku` |

- 1つのスキル・エージェントに複数の性質が混在する場合は、最も判断の重い部分に合わせる。
- 仕様の解釈・複数案の比較・広範囲に影響する判断を伴う実装系のスキル・エージェントは `opus` とする。

### スキルの必須セクション

すべてのスキルに以下のセクションを含めること:

- **Purpose** — スコープと使用タイミング
- **Usage** — 呼び出し方法
- **手順**（番号付き） — 段階的な実行手順
- **完了条件** — 何を満たせば完了か
- **MUST** / **MUST NOT** — 制約事項

## .gitignore との衝突に注意

`.gitignore` に登録されているパターンがスキルディレクトリ名にマッチする場合、
Git 管理から除外されてしまう。

**既知の例**: `build/` が `.gitignore` にマッチするため、`build` という名前のスキルは
リポジトリに追加できない。この場合は `maven-build` のように別名にすること。

スキルを追加したら `git status` で意図通り追跡されているか確認すること。

## 共通パーツ（.claude/skills/_shared/）

複数スキルで共通する手順を `_shared/` に切り出し、各スキルから `@_shared/<ファイル名>` で参照する。

<!-- {{SHARED_PARTS_TABLE}} — PJ固有の _shared ファイル一覧をテーブルで記載 -->
（なし — プラグイン移管により全ファイル削除済み）
<!-- END {{SHARED_PARTS_TABLE}} -->

## カスタムエージェント（.claude/agents/）

```
.claude/agents/<agent-name>/AGENT.md
```

- スキルと同様にディレクトリ形式で配置する。
- `AGENT.md` の先頭に YAML フロントマター（`name`, `description`, `tools`, `model` 等）が必要。
- エージェントは親セッションとは独立したコンテキストで動作する。

## Plan モードの品質チェック

plan モードで ExitPlanMode を呼ぶ**前に**、plan-reviewer エージェントに plan のレビューを依頼すること。

### 手順

1. plan ファイルへの書き込みが完了したら、Agent ツールで plan-reviewer を起動する

   ```
   Agent ツール起動:
     subagent_type: "bs-cc-plugins:plan-reviewer:plan-reviewer"
     prompt: |
       Plan をレビューしてください。
       プロジェクトルート: <プロジェクトルートの絶対パス>
       Plan ファイル: <plan ファイルの絶対パス>
       イシュー: <対象イシューのタイトルと説明（分かる場合）>
   ```

   `subagent_type` は必ず `"bs-cc-plugins:plan-reviewer:plan-reviewer"` を使用する。無修飾の `"plan-reviewer"` や2セグメントの `"bs-cc-plugins:plan-reviewer"` ではプラグインエージェントが起動されないため使わないこと。

2. plan-reviewer が **REVISE** を返した場合:
   - 「修正必須事項」に基づいて plan ファイルを修正する
   - 修正後、再レビューは行わず ExitPlanMode に進む（デフォルトが Opus 系となり運用コストが下がったため再レビューは省略とする）
   - ユーザーへの plan 提示時に、修正した指摘事項と修正しなかった指摘事項（理由付き）を一覧で示す

3. plan-reviewer が **APPROVED** を返した場合:
   - ExitPlanMode に進む
   - ユーザーへの plan 提示時に「plan-reviewer によるレビュー済み」と一言添える

### 適用外

以下の場合は plan-reviewer を省略してよい:

- 単純なタイプミス修正・1行変更など、レビューのコストに見合わない軽微な変更
- ユーザーが明示的にレビュー省略を指示した場合

## プラグイン（settings.json の enabledPlugins）

プラグインのスキル・エージェントは `/<プラグイン名>:<スキル名>` で呼び出す。

| プラグイン名 | 用途 |
|---|---|
| `bs-cc-plugins` | BrainSellers 共通ワークフロー |
| `claude-md-management` | CLAUDE.md の監査・改善 |
| `skill-creator` | スキルのレビュー・評価 |

### bs-cc-plugins が提供するスキル・エージェント

| 種別 | 名前 | 用途 |
|---|---|---|
| スキル | `start-task` | イシュー・ブランチ作成（開発着手前に必須） |
| スキル | `create-pr` | GitHub PR 作成 |
| スキル | `approve-pr` | PR 承認・マージ・完了確認・ブランチ戻し |
| スキル | `check-review` | PR レビューコメント取得・指摘対応支援 |
| スキル | `investigate-issue` | イシュー調査（不具合・仕様確認・機能改善・新機能の現状調査・対応方針策定・コメント投稿）、方針変更（実装中を含む）、追加レビュアー（QA 等）への回答 |
| スキル | `pr-review` | PR レビュー実行（pr-reviewer エージェント起動） |
| スキル | `design-prep` | 設計前提メモ作成（要件分析） |
| スキル | `design-doc` | 設計書セット生成 |
| スキル | `maven-build` | Maven ビルド実行 |
| スキル | `dependabot-triage` | Dependabot PR トリアージ・統合 PR 作成・元 PR クローズ |
| スキル | `sync-rules` | ルールテンプレート同期 |
| スキル | `init-project` | プロジェクト初期セットアップ |
| スキル | `tf-coverage-check` | Terraform カバレッジ確認 |
| スキル | `gen-infra-docs` | Terraform HCL からインフラドキュメント自動生成（infra/ 変更時はコミット前に必須） |
| スキル | `infra-impl` | Terraform .tf 編集による AWS インフラ変更 |
| スキル | `design-reviewer` | 設計書レビュー起動（design-reviewer エージェント呼び出し） |
| エージェント | `pr-reviewer` | PR コードレビュー（独立コンテキスト） |
| エージェント | `design-reviewer` | 設計書レビュー（独立コンテキスト） |
| エージェント | `code-reviewer` | コードレビュー（汎用） |
| エージェント | `plan-reviewer` | Plan 品質レビュー（独立コンテキスト） |

### プラグインとの同名スキルの優先順位

ローカルスキルとプラグインスキルに同名がある場合、**必ずローカル版を使用する**。ローカル版は PJ 固有の要件（JDK バージョン、出力構成、セルフチェック項目等）を反映しているため、プラグイン版（汎用版）では不足する。

<!-- {{OVERRIDE_SKILLS_TABLE}} — ローカル版でオーバーライドするスキルをテーブルで記載 -->
（なし）
<!-- END {{OVERRIDE_SKILLS_TABLE}} -->

## PJ 固有のスキル・エージェント一覧

<!-- {{PROJECT_SKILLS_INVENTORY}} — PJ固有のスキル・エージェント一覧をテーブル形式で記載 -->
### PJ 固有スキル

| スキル名 | 用途 |
|---|---|
| `create-release` | GitHub リリース作成（タグ push → リリースワークフロー起動） |

### PJ 固有エージェント

（なし）
<!-- END {{PROJECT_SKILLS_INVENTORY}} -->
