# Copyright 2024 BrainSellers.com Corporation
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.

# GitHub Actions（build.yml / release.yml）から呼び出す一括ビルド。
# 環境変数 SPP_KEY1 / SPP_KEY2 が両方あれば固定の暗号化キー、両方なければランダムなキーでビルドする。
# キーの値はログに出力しない。メッセージは CI ログで文字化けしないよう ASCII にする。
param(
    # 固定キーのテスト用ビルド（ローカルリポジトリに install せず、注釈の文言も成果物のビルドと区別する）
    [switch]$KeyTest
)
$ErrorActionPreference = 'Stop'

# MSBuild の出力を UTF-8 にする（config/msbuild.cmd が参照する）
$env:MSBUILD_CODEPAGE = '65001'
# 日本語 Windows では Maven の JVM が MS932 で出力し CI ログで文字化けするため UTF-8 にする。
# JDK 19 以降は file.encoding だけでは標準出力の文字コードが変わらないため stdout / stderr も指定する。
$env:MAVEN_OPTS = "$env:MAVEN_OPTS -Dfile.encoding=UTF-8 -Dstdout.encoding=UTF-8 -Dstderr.encoding=UTF-8".Trim()

$goal = if ($KeyTest) { 'verify' } else { 'install' }
$label = if ($KeyTest) { 'SPP encryption key (test build)' } else { 'SPP encryption key' }
# 記号が mvn.cmd（cmd.exe）で解釈されないよう、キーは引数で渡さない。
# ルートの pom.xml が環境変数を直接読み取り、片方だけの指定や使用できない文字はそこでエラーにする。
if ($env:SPP_KEY1 -or $env:SPP_KEY2) {
    Write-Output "::notice::${label}: fixed"
    # 指定値が反映されたことを spp の互換性テスト（SppInteropTest.ps1）で確認する
    $env:SPP_TEST_EXPECTED_KEY1 = $env:SPP_KEY1
    $env:SPP_TEST_EXPECTED_KEY2 = $env:SPP_KEY2
} else {
    Write-Output "::notice::${label}: random"
    # 同じセッションで先に固定キーのビルドをした場合の期待値を残さない
    $env:SPP_TEST_EXPECTED_KEY1 = $null
    $env:SPP_TEST_EXPECTED_KEY2 = $null
}

mvn clean $goal -B
exit $LASTEXITCODE
