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
    [string]$LibDir = 'src\DLL'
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
$failed = 0

function Write-Result([string]$name, [bool]$ok, [string]$detail) {
    if ($ok) {
        Write-Host "[PASS] $name"
    } else {
        Write-Host "[FAIL] $name ($detail)"
        $script:failed++
    }
}

# すべてが未置換でもキーは一致するため、クライアントのキーが置換済みであることを先に確認する
$constants = $client.GetType('BizPrintCommon.CommonConstants', $true)
foreach ($field in 'SPPPATH_BEFORE', 'SPPPATH_AFTER') {
    $value = [string]$constants.GetField($field).GetValue($null)
    Write-Result "client key is replaced: $field" ($value -ne '' -and $value -notlike '___RANDOM_STRINGS*') 'placeholder remains'
}

foreach ($case in @(@{ Name = 'password'; Value = 'test' }, @{ Name = 'nopassword'; Value = '' })) {
    $creator = [Activator]::CreateInstance($server.GetType('com.brainsellers.bizstream.bizprint.CreateEncryptSpp', $true))
    $creator.setPassword($case.Value)
    $spps = [ordered]@{
        'server-java'   = [IO.File]::ReadAllBytes((Resolve-Path -LiteralPath (Join-Path $JavaSppDir "java-$($case.Name).spp")).ProviderPath)
        'server-csharp' = $creator.createCompressedSpp('jobName=test', 'job', [Text.Encoding]::ASCII.GetBytes($pdfText))
    }
    foreach ($source in $spps.Keys) {
        # クライアント本体（パスワードは Base64 で受け取る）
        $extracter = [Activator]::CreateInstance($client.GetType('BizPrintCommon.SppExtracter', $true))
        [void]$extracter.InitPass([Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($case.Value)))
        $code = $extracter.DoExtract($spps[$source])
        $ok = $code -eq 0 -and [Text.Encoding]::ASCII.GetString($extracter.PdfFileByte) -eq $pdfText
        Write-Result "$source -> client ($($case.Name))" $ok "code=$code"

        # spp 展開ツール（パスワードは平文で受け取る）
        $extractor = [Activator]::CreateInstance($tool.GetType('SppFileExtractTool.SppExtracorForTool', $true), $true)
        [void]$extractor.InitPass($case.Value)
        $code = $extractor.DoExtract($spps[$source])
        $ok = $code -eq 0 -and [Text.Encoding]::ASCII.GetString($extractor.PdfByte) -eq $pdfText
        Write-Result "$source -> SppFileExtractTool ($($case.Name))" $ok "code=$code"
    }
}

if ($failed -gt 0) {
    Write-Host "[ERROR] spp interop test: $failed failed. Run 'mvn clean install' for all modules."
    exit 1
}
Write-Host 'spp interop test: all passed'
exit 0
