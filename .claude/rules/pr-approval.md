---
version: "1.6.0"
has_placeholders: true
description: "PR 承認・マージ運用ルール（方針承認型）"
---

# PR 承認・マージ運用ルール

## 承認モデル

PR は「イシューの対応方針を責任者が承認し、方針どおりの実装なら担当者がマージする」方針承認型で運用する。**責任者を含め、方針承認のコメントがない PR はマージできない**（例外は「マージできる人」の表を参照。1 人 PJ は責任者が自己承認コメントを付ける）。方針の承認は、着手時（`/start-task`）に確認・依頼する。承認の有無の判定手順は `bs-cc-plugins` プラグインの `skills/_shared/policy-approval-check.md` を正とする。

### 方針承認者・追加レビュアー

<!-- {{POLICY_APPROVERS}} — 方針承認者（責任者）の GitHub ログインを記載 -->
`KazuyukiMurakami-brainsellers`
<!-- END {{POLICY_APPROVERS}} -->

<!-- {{POLICY_REVIEWERS}} — 追加の方針レビュアー（チームと要否基準）を記載 -->
<!-- 例: QA チーム（`<org>/<team>`）。要: 外部仕様・挙動が変わるもの / 不要: 開発内部で完結するもの -->
なし（追加レビューは常に不要）
<!-- END {{POLICY_REVIEWERS}} -->

### 方針承認

- **方針**: 承認の対象となるイシューの対応方針。次のいずれか
  - 承認用文面（後述）が付いた方針コメント（`investigate-issue`・`start-task` が投稿する）
  - 方針承認者の承認コメントが参照しているイシューコメント（手書きの方針）またはイシュー本文（本文に方針がある既存イシュー。`investigate-issue` の `## 調査結果` に限らない）
- **最新の方針**: 方針のうち作成日時が最新のもの（イシュー本文はイシューの作成日時）。承認は最新の方針の URL に対して行う
- **方針の変更（MUST）**: 途中で方針が変わる場合は、既存コメントを編集せず、新しい方針コメントを投稿する（`/investigate-issue <番号>` の方針変更モード。本文冒頭に変更前の方針 URL と変更点が入る）。変更後のコメントにも承認用文面が付くため、承認者はそれに承認する（旧方針への承認は無効になる）
  - 実装中・レビュー対応中（`/check-review` 等）に方針が変わった場合も、自由記述でイシューにコメントしない。必ず `/investigate-issue <番号>` の方針変更モード（追加レビュアー回答モードで方針変更ありの場合を含む）で投稿する（置き換え冒頭・変更点・承認用文面）
  - 再承認を得るまで、変更後の方針で PR をマージしない
- **承認用文面**: `investigate-issue` および `start-task` が方針コメントを投稿した後、コメント末尾に承認用文面のコードブロックを追記する（イシュー本文には付けない）。承認者はこれをコピーしてイシューにコメントするだけでよい

  ```
  方針承認 <方針コメントのURL> 追加レビュー: 要
  ```

  - `要` / `不要` は Claude の案。承認者が判断を変える場合はその部分だけ書き換える
  - 前後に自由文があってもよい。`方針承認` の文言と URL の完全一致（URL の直後が空白または行末であること。イシュー本文の URL はコメント URL の前方一致になるため、部分一致で判定しない）を条件とする
- **承認コメントの条件**: 承認対象（方針コメント・イシュー本文）とは別のコメントで、承認対象の最終編集（承認用文面の追記を含む）より後に作成されたものに限る。1 人 PJ の自己承認も別コメントとして付ける
- **承認者の照合**: 承認コメントの投稿者を「方針承認者」（上記）と照合する。追加レビューの要否は承認コメントの `追加レビュー: 要|不要` の値を正とする。省略されている場合は最新の方針コメントの承認用文面に書かれた案を採用し、案がない（手書きの方針・イシュー本文）場合は `不要` とする
- **追加レビュアーの承認**: 追加レビュー `要` の場合、方針承認より後に、「追加の方針レビュアー」（上記）のチームメンバーが付けたコメントの結論（「問題ありません」「賛成します」等。定型文は強制しない）で判断する。メンバーは `gh api --paginate orgs/<org>/teams/<team>/members --jq ".[].login"` で照合する。結論が判断できない場合はユーザーに確認する
- **承認の無効化**: 承認文の URL が最新の方針を指していない、または方針コメント（本文）の `lastEditedAt` が承認より後の場合は、方針変更とみなし責任者の再承認を要する
- **1 人 PJ**: 責任者が自分の方針に自己承認コメントを付けることで成立する
- **移行**: 口頭等で承認済みの既存 OPEN イシューは、責任者が後から承認文を付ける。方針がイシュー本文にある既存イシューは、本文の URL に対する承認文で承認できる（新規の方針にはイシュー本文ではなく別コメントを使う）

### マージできる人

| 対象 | マージできる人・条件 |
|---|---|
| 通常の PR（責任者） | 責任者は、方針承認あり（追加レビュー `要` の場合は追加レビュアーの承認も。1 人 PJ は自己承認）、最新の pr-reviewer の Code Review が LGTM、CI pass の場合に可。責任者であっても、方針承認のコメントがない PR はマージできない |
| 通常の PR（担当者） | 次の 4 点をすべて満たす場合に可。(1) 方針承認あり（追加レビュー `要` の場合は追加レビュアーの承認も）、(2) 実装が承認済み方針どおり（担当者本人が確認）、(3) 作成者側（`author`）のレビューフロー（`/create-pr` のダブルフレッシュ、指摘対応後は `/check-review` の収束）で、最新の pr-reviewer の Code Review が LGTM、(4) CI pass。作成者本人のマージは `--admin` |
| 方針承認のない PR | 誰もマージできない（責任者も含む）。方針コメントがない場合は `/start-task`（既存イシューへの着手時）または `/investigate-issue` で方針を投稿し、承認を得る。例外は下記の 4 種のみ |
| Dependabot 統合 PR（例外） | 責任者。方針承認の対象外（PR 本文に `## 統合元 Dependabot PR` セクションがあり、紐づくイシューのタイトルが `chore(deps): Dependabot PR 統合` で始まるもの） |
| sync-rules 同期 PR（例外） | 責任者。方針承認の対象外（紐づくイシューのタイトルが `chore: sync-rules v` で始まり、PR 本文に `## sync-rules 同期対象` セクションがあり、かつ変更ファイルが 1 件以上ですべて `.claude/rules/` 配下のもの）。同期内容はプラグイン側 PR で方針承認・レビュー済みのため二重承認を省く。ただし判定条件が通すのは `.claude/rules/` 配下の任意の変更であり、マーカー内の記入値に限らず、マーカー外の本文・`# LOCAL OVERRIDE` のファイル・テンプレートにない PJ 固有のルールファイルの追加・編集も含まれる。このリスクは、マージが方針承認者でもある責任者に限られ、LGTM を必須とするため受容する |
| 逆マージ PR（例外） | 元 PR をマージした人が続けてマージ可（LGTM 不要・CI pass 必須） |
| リリース PR（例外） | 本ルールの対象外（head `release/<YYYYMMDD>`。test/prod デプロイ・リリース PR の承認は別系統） |
| main 向け hotfix PR | 担当者マージ条件を満たせば担当者も可 |

いずれの行も、「承認・マージ手順」の「共通の前提条件」のうち LGTM・CI pass を満たすこと（逆マージ PR は LGTM 不要。リリース PR は本ルールの対象外）。

## Claude Code の振る舞い

### 判定

- 方針承認の判定は `policy-approval-check.md` の手順で行う（適用ガード・例外判定・方針の抽出・承認照合）。結果は `APPROVED` / `EXEMPT` / `LEGACY` / `NO_ISSUE` / `NO_POLICY` / `NOT_APPROVED` / `STALE` / `ERROR`（判定不能）
- PR に対応するイシューは、ブランチ名 `<種別>/<イシュー番号>` から取る。取れず、かつ例外（Dependabot 統合・sync-rules 同期・逆マージ・リリース）でもない場合は、マージ不可として、イシューに紐づくブランチで PR を作り直すよう案内する
- リリース PR（head `release/<YYYYMMDD>`）は本ルールの対象外（ブランチ名の日付をイシュー番号として扱わない）
- 責任者の判定は「方針承認者」（上記）に従う。現在のユーザーのログインは `gh api user --jq .login` で取得する
- 判定材料: `gh issue view <番号> --json body,comments,createdAt,author`（方針コメント・承認文・追加レビュアーのコメント。コメントの `url`・`createdAt`・`author.login`・`id` で照合する。`--comments` の出力には URL・作成日時がないため使わない）。`lastEditedAt` は、コメントは `id`（node ID）を使う `gh api graphql -f query='query($id:ID!){ node(id:$id){ ... on IssueComment { lastEditedAt } } }' -f id=<IC_...>`、イシュー本文は `gh api graphql -f query='query($o:String!,$r:String!,$n:Int!){ repository(owner:$o,name:$r){ issue(number:$n){ lastEditedAt } } }' -f o=<owner> -f r=<repo> -F n=<番号>` で取得する。未編集（`lastEditedAt` が `null`）の場合は `createdAt` とみなす。追加レビュアーの照合は `gh api --paginate orgs/<org>/teams/<team>/members`

### 振る舞い

- 方針の承認は、**着手時（`/start-task`）に確認・依頼する**。方針がない・未承認の場合は、`/start-task` が方針コメントの投稿または承認待ちの案内を行う。`/approve-pr` は最終確認であり、承認がなければマージせず中断する
- pr-reviewer の LGTM 後（`/create-pr`・`/pr-review`・`/check-review`・`/dependabot-triage`、および `/approve-pr` の直接実行のいずれも同じ判定）、方針承認の判定が `APPROVED` / `EXEMPT` / `LEGACY` のいずれかで、かつ**責任者である、または担当者マージ条件（上記の表）を満たす**場合に「承認＆マージしますか？」と AskUserQuestion で確認する
- 担当者への質問には「実装は承認済み方針どおりですか？」の確認を含める
- 方針承認の判定が `NO_POLICY` / `NOT_APPROVED` / `STALE` / `NO_ISSUE` の場合は、責任者にも聞かず、不足している承認（承認すべき方針の URL・承認用文面）を示して案内する。その他の条件（追加レビュアーの承認・LGTM・CI）を満たさない場合も同様に、聞かずに不足を案内する。`ERROR` の場合は判定不能のため中断し、原因を報告する
- 責任者から明示的に承認・マージの指示があった場合でも、方針承認の判定を満たさなければ実行しない。判定と「共通の前提条件」を満たしたうえで、責任者から明示的な指示があった場合、または担当者マージ条件を満たす場合のみ実行する
- 本ルールがない PJ のスキルは従来どおり動作する

## 承認・マージ手順（`/approve-pr` スキル）

マージできる人（上記の表）が実行する手順。実行者が PR 作成者本人かどうかで分岐する。

> **実行上の注意**: 以下の手順は PowerShell を前提とする。`$prSource` 等の PowerShell 変数はコマンドブロック（ツール呼び出し）をまたいで保持されないため、`$prSource` を取得する手順から `git push origin --delete $prSource` までは**同一の PowerShell コマンドブロック内**で実行すること。

### 共通の前提条件

1. 方針承認の判定結果が `APPROVED` / `EXEMPT` / `LEGACY` であることを確認（`policy-approval-check.md`。`NO_POLICY` / `NOT_APPROVED` / `STALE` / `NO_ISSUE` / `ERROR` は中断。逆マージ PR・Dependabot 統合 PR・sync-rules 同期 PR・リリース PR は `EXEMPT` になる）
2. pr-reviewer のレビュー結果が LGTM であることを確認（逆マージ PR は下記の例外により不要）
3. CI が pass であることを確認

### 実行者 ≠ PR 作成者の場合（通常フロー）

1. `gh pr review <PR番号> --approve` で承認
2. ソースブランチ名を**マージ前に**取得しておく（`$prSource = gh pr view <PR番号> --json headRefName --jq ".headRefName"`。マージ後にブランチ削除済みだと取得できなくなるリスクを回避）
3. `gh pr merge <PR番号> --merge` でマージ
4. `gh pr view <PR番号> --json state --jq ".state"` で `MERGED` を確認する。**`MERGED` を確認できた場合のみ**手順5に進む。確認できなければ中止してユーザーに報告する（ブランチ削除はしない）
5. `$prSource` が保護ブランチまたは既定ブランチでない場合のみリモートブランチを削除する（詳細は下記「保護ブランチ・既定ブランチの削除防止」参照）
6. ローカルのメインブランチに戻って最新を取り込む（`git switch <メインブランチ>` → `git pull`。`<メインブランチ>` は `main` / `develop` / `v5.2_BS` 等、PJ のメインブランチに読み替える）

### 実行者 ＝ PR 作成者の場合（バイパスマージ）

GitHub では自分が作成した PR を自分で承認できないため、`--admin` でブランチ保護ルールをバイパスして直接マージする（責任者・担当者とも同じ。担当者は上記の担当者マージ条件を満たしていること）。

1. ソースブランチ名を**マージ前に**取得しておく（`$prSource = gh pr view <PR番号> --json headRefName --jq ".headRefName"`。マージ後にブランチ削除済みだと取得できなくなるリスクを回避）
2. `gh pr merge <PR番号> --merge --admin` でバイパスマージ
3. `gh pr view <PR番号> --json state --jq ".state"` で `MERGED` を確認する。**`MERGED` を確認できた場合のみ**手順4に進む。確認できなければ中止してユーザーに報告する（ブランチ削除はしない）
4. `$prSource` が保護ブランチまたは既定ブランチでない場合のみリモートブランチを削除する（詳細は下記「保護ブランチ・既定ブランチの削除防止」参照）
5. ローカルのメインブランチに戻って最新を取り込む（`git switch <メインブランチ>` → `git pull`。`<メインブランチ>` は `main` / `develop` / `v5.2_BS` 等、PJ のメインブランチに読み替える）

### 保護ブランチ・既定ブランチの削除防止

マージ先が既定ブランチ以外（例: `develop`）の PR では、head が保護ブランチや既定ブランチであることがある。誤削除を防ぐため、削除前に必ず判定する（後述の逆マージ PR の head は本判定を行わず常に削除しない）。

```powershell
$defaultBranch = gh repo view --json defaultBranchRef --jq ".defaultBranchRef.name"
$protected = gh api "repos/{owner}/{repo}/branches/$prSource" --jq ".protected" 2>$null
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($protected)) {
    if ($protected -match '"status":\s*"404"') {
        Write-Output "INFO: '$prSource' は既に削除済みのため削除不要です。"
    } else {
        Write-Output "WARN: '$prSource' の保護ブランチ判定に失敗したため、安全側に倒して削除をスキップします。"
    }
} elseif ($protected -eq "true" -or $prSource -eq $defaultBranch) {
    Write-Output "INFO: '$prSource' は保護ブランチまたは既定ブランチのため削除をスキップします。"
} else {
    git push origin --delete $prSource
}
```

`delete_branch_on_merge` が有効なリポジトリではマージ直後に GitHub 側で作業ブランチが既に削除されており、404（レスポンスに `"status":"404"` を含む。実機確認済み）が返ることがある。この場合は「既に削除済みのため削除不要」として INFO で扱う。それ以外の理由で判定に失敗した場合（API エラー・空文字）は安全側に倒して削除しない（WARN）。

### 既定ブランチ以外へのマージ後の逆マージ

マージ先（`baseRefName`）がリポジトリの既定ブランチでない場合、その変更を既定ブランチにも反映するため、マージ先 → 既定ブランチの逆マージを提案する（AskUserQuestion で確認）。

承認されたら、マージ先ブランチをそのまま head にして既定ブランチ向け PR を作成する（作業ブランチは作らない）。

```powershell
gh pr create --base <既定ブランチ> --head <マージ先ブランチ> --title "..." --body "..."
```

- 逆マージ PR も上記の承認・マージ手順でマージする。マージできるのは元 PR をマージした人（および責任者）。**マージ方式は必ず `--merge`**（squash / rebase は履歴が揃わず逆マージの意味がなくなるため禁止）。**ただし逆マージ PR は「共通の前提条件」の例外として pr-reviewer の LGTM は不要**とする（既にレビュー済みの差分をそのまま既定ブランチへ反映するだけで新規コード変更を含まないため）。CI の pass は必須。
- コンフリクトは PR の `mergeable` フィールド（`gh pr view <PR番号> --json mergeable --jq ".mergeable"`）が `CONFLICTING` かどうかで検知する。コンフリクト時はユーザーに報告し、手動対応を促す。
- 逆マージ PR 自体（base が既定ブランチ）をマージした後は、その base は既定ブランチ自身なので、再度の逆マージ提案は発生しない。
- **逆マージ PR の head（マージ先ブランチ）は削除しない**（元 PR のマージ先＝長期運用ブランチであり、削除対象ではない）。`delete_branch_on_merge` が有効かつ head が未保護のリポジトリでは GitHub 側でマージ直後に自動削除される可能性があるが、これはスキル側では制御できないため、長期運用ブランチには branch protection を設定しておくこと。

詳細な手順は `/bs-cc-plugins:approve-pr` スキルの SKILL.md（手順 4a・4b）を参照する。
