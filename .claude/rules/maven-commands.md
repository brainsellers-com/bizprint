---
version: "1.0.0"
has_placeholders: false
description: "Maven コマンドの共通注意点（-pl と -am、-Dtest 併用、-D 引数の引用符、JaCoCo check のフェーズ）"
---

# Maven コマンドの共通注意点

全 PJ 共通の Maven コマンドの規範。PJ 固有のコマンド（JDK 切替、`-f` 指定等）は各 PJ の CLAUDE.md に記載する。
**CLAUDE.md・スキル（ローカル上書き含む）のコマンド例が本ルールと食い違う場合は本ルールに従い、食い違いをユーザーに報告する。**

## MUST

1. **`-pl` でモジュールを指定する場合は `-am` を付ける**（test / compile / package / verify 等のライフサイクルフェーズ共通）。`-pl` のみだと依存モジュールが reactor に入らず、ローカルリポジトリに install 済みの古い jar で解決される。依存解決を行わないプラグインゴールの直接実行（`checkstyle:check`・`editorconfig:check` 等）は対象外で、`-am` は不要
2. **`-am` と `-Dtest` を併用する場合は `"-Dsurefire.failIfNoSpecifiedTests=false"` を付ける。** 該当テストのない依存モジュールで surefire が失敗するため
3. **ドットを含む `-D` 引数は引用符で囲む。** PowerShell が分割するため（詳細: `powershell-environment.md` の「ドットを含む `-D` 引数は引用符で囲む」）
4. **カバレッジチェック（`jacoco:check`）の既定フェーズは `verify`。** `mvn test` / `mvn package` ではチェックされない（PJ の pom のバインド次第）。確認時は `mvn verify -pl <module> -am` 等を使う

```powershell
# NG: 依存モジュールが reactor に入らず、古い jar で解決される
mvn test -pl <module>

# OK
mvn test -pl <module> -am

# NG（MUST 2）: 該当テストのない依存モジュールで surefire が失敗する
mvn test -pl <module> -am -Dtest=FooTest

# NG（MUST 3）: ドットを含む引数が分割され Unknown lifecycle phase になる
mvn test -pl <module> -am -Dtest=FooTest -Dsurefire.failIfNoSpecifiedTests=false

# OK
mvn test -pl <module> -am -Dtest=FooTest "-Dsurefire.failIfNoSpecifiedTests=false"
```

## 関連

- `powershell-environment.md`: `-D` 引数の引用符
- `java-checkstyle.md`: CheckStyle / EditorConfig のチェックコマンド
