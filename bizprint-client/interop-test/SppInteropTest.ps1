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

# サーバー（Java / C#）で作成した spp を、クライアントで開けることを確認する。
# BizPrintCommon.dll が x86 のため、32bit 版の Windows PowerShell 5.1 で実行する。
# キーの値はログに出力しない。メッセージは CI ログで文字化けしないよう ASCII にする。
param(
    [string]$JavaSppDir = 'target\interop-test',
    [string]$ServerCSharpDll = '..\bizprint-server-csharp\target\bizprint-server-csharp.dll',
    [string]$ClientDll = 'target\temp-src\BizPrintCommon\bin\Release\BizPrintCommon.dll',
    [string]$ExtractToolExe = 'target\temp-src\SppFileExtractTool\bin\Release\SppFileExtractTool.exe',
    [string]$LibDir = 'src\DLL',
    # 固定キーを指定したビルドで、指定値が反映されたことも確認する場合に設定する
    [string]$ExpectedKey1 = $env:SPP_TEST_EXPECTED_KEY1,
    [string]$ExpectedKey2 = $env:SPP_TEST_EXPECTED_KEY2
)
$ErrorActionPreference = 'Stop'

trap {
    Write-Host "[ERROR] spp interop test: $($_.Exception.Message)"
    exit 1
}

function Import-Assembly([string]$path) {
    return [Reflection.Assembly]::LoadFrom((Resolve-Path -LiteralPath $path).ProviderPath)
}

[void](Import-Assembly (Join-Path $LibDir 'Ionic.Zip.dll'))
[void](Import-Assembly (Join-Path $LibDir 'log4net.dll'))
$server = Import-Assembly $ServerCSharpDll
$client = Import-Assembly $ClientDll
$tool = Import-Assembly $ExtractToolExe

$pdfText = '%PDF-1.4 dummy'
$paramText = 'jobName=test'
$failed = 0

function Write-Result([string]$name, [bool]$ok, [string]$detail) {
    if ($ok) {
        Write-Host "[PASS] $name"
    } else {
        Write-Host "[FAIL] $name ($detail)"
        $script:failed++
    }
}

function Test-Content([byte[]]$pdf, [byte[]]$param) {
    return [Text.Encoding]::ASCII.GetString($pdf) -eq $pdfText -and [Text.Encoding]::UTF8.GetString($param) -eq $paramText
}

# クライアント本体で展開する（パスワードは Base64 で受け取る）
function Open-WithClient([byte[]]$spp, [string]$password) {
    $extracter = [Activator]::CreateInstance($client.GetType('BizPrintCommon.SppExtracter', $true))
    [void]$extracter.InitPass([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($password)))
    $code = $extracter.DoExtract($spp)
    return @{ Code = $code; Ok = ($code -eq 0 -and (Test-Content $extracter.PdfFileByte $extracter.ParamFileByte)) }
}

# spp 展開ツールで展開する（パスワードは平文で受け取る）
function Open-WithTool([byte[]]$spp, [string]$password) {
    $extractor = [Activator]::CreateInstance($tool.GetType('SppFileExtractTool.SppExtracorForTool', $true), $true)
    [void]$extractor.InitPass($password)
    $code = $extractor.DoExtract($spp)
    return @{ Code = $code; Ok = ($code -eq 0 -and (Test-Content $extractor.PdfByte $extractor.ParamByte)) }
}

# すべてが未置換でもキーは一致するため、クライアントのキーが置換済みであることを先に確認する
$constants = $client.GetType('BizPrintCommon.CommonConstants', $true)
$expectedKeys = [ordered]@{ SPPPATH_BEFORE = $ExpectedKey1; SPPPATH_AFTER = $ExpectedKey2 }
foreach ($field in $expectedKeys.Keys) {
    $value = [string]$constants.GetField($field).GetValue($null)
    Write-Result "client key is replaced: $field" ($value -ne '' -and $value -notlike '___RANDOM_STRINGS*') 'placeholder remains'
    if ($expectedKeys[$field]) {
        Write-Result "client key equals the specified value: $field" ($value -ceq $expectedKeys[$field]) 'specified key is not applied'
    }
}

# unset は setPassword を呼ばない場合
foreach ($case in @(@{ Name = 'password'; Value = 'test' }, @{ Name = 'nopassword'; Value = '' }, @{ Name = 'unset'; Value = $null })) {
    $creator = [Activator]::CreateInstance($server.GetType('com.brainsellers.bizstream.bizprint.CreateEncryptSpp', $true))
    if ($null -ne $case.Value) {
        $creator.setPassword($case.Value)
    }
    $spps = [ordered]@{
        'server-java'   = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath (Join-Path $JavaSppDir "java-$($case.Name).spp")).ProviderPath)
        'server-csharp' = $creator.createCompressedSpp($paramText, 'job', [Text.Encoding]::ASCII.GetBytes($pdfText))
    }
    foreach ($source in $spps.Keys) {
        $result = Open-WithClient $spps[$source] $case.Value
        Write-Result "$source -> client ($($case.Name))" $result.Ok "code=$($result.Code)"
        $result = Open-WithTool $spps[$source] $case.Value
        Write-Result "$source -> SppFileExtractTool ($($case.Name))" $result.Ok "code=$($result.Code)"

        # 誤ったパスワードでは開けないこと（102 と -1 はパスワードエラー）
        $result = Open-WithClient $spps[$source] 'wrong'
        Write-Result "$source -> client ($($case.Name), wrong password is rejected)" ($result.Code -eq 102) "code=$($result.Code)"
        $result = Open-WithTool $spps[$source] 'wrong'
        Write-Result "$source -> SppFileExtractTool ($($case.Name), wrong password is rejected)" ($result.Code -eq -1) "code=$($result.Code)"
    }
}

if ($failed -gt 0) {
    Write-Host "[ERROR] spp interop test: $failed failed. Run 'mvn clean install' for all modules."
    exit 1
}
Write-Host 'spp interop test: all passed'
exit 0
