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
    [string]$Goal = 'install'
)
$ErrorActionPreference = 'Stop'

# MSBuild の出力を UTF-8 にする（config/msbuild.cmd が参照する）
$env:MSBUILD_CODEPAGE = '65001'
# 日本語 Windows では Maven の JVM が MS932 で出力し CI ログで文字化けするため UTF-8 にする。
# JDK 19 以降は file.encoding だけでは標準出力の文字コードが変わらないため stdout / stderr も指定する。
$env:MAVEN_OPTS = "$env:MAVEN_OPTS -Dfile.encoding=UTF-8 -Dstdout.encoding=UTF-8 -Dstderr.encoding=UTF-8".Trim()

# 未登録の Secrets は空文字で渡される。空のまま -D に渡すと空のキーでビルドされるため、値がある場合だけ指定する
$hasKey1 = -not [string]::IsNullOrWhiteSpace($env:SPP_KEY1)
$hasKey2 = -not [string]::IsNullOrWhiteSpace($env:SPP_KEY2)
if ($hasKey1 -ne $hasKey2) {
    Write-Output '::error::Set both SPP_KEY1 and SPP_KEY2, or neither.'
    exit 1
}

$mvnArgs = @('clean', $Goal, '-B')
if ($hasKey1) {
    Write-Output '::notice::SPP encryption key: fixed'
    $mvnArgs += "-DrandomString1=$env:SPP_KEY1", "-DrandomString2=$env:SPP_KEY2"
    # 指定値が反映されたことを spp の互換性テスト（SppInteropTest.ps1）で確認する
    $env:SPP_TEST_EXPECTED_KEY1 = $env:SPP_KEY1
    $env:SPP_TEST_EXPECTED_KEY2 = $env:SPP_KEY2
} else {
    Write-Output '::notice::SPP encryption key: random'
}

mvn @mvnArgs
exit $LASTEXITCODE
