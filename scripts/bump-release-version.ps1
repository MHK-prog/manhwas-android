$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$gradleFile = Join-Path $projectRoot 'app/build.gradle'
$content = [IO.File]::ReadAllText($gradleFile)

$codeMatch = [regex]::Match($content, '(?m)^[ ]*versionCode[ ]+([0-9]+)[ ]*$')
$nameMatch = [regex]::Match($content, "(?m)^[ ]*versionName[ ]+'([0-9]+)[.]([0-9]+)[.]([0-9]+)'[ ]*$")
if (-not $codeMatch.Success -or -not $nameMatch.Success) {
    throw 'Could not find versionCode and semantic versionName in app/build.gradle.'
}

$newCode = [int]$codeMatch.Groups[1].Value + 1
$newPatch = [int]$nameMatch.Groups[3].Value + 1
$content = $content.Remove($codeMatch.Groups[1].Index, $codeMatch.Groups[1].Length).Insert($codeMatch.Groups[1].Index, [string]$newCode)
$patchGroup = [regex]::Match($content, "(?m)^[ ]*versionName[ ]+'[0-9]+[.][0-9]+[.]([0-9]+)'[ ]*$").Groups[1]
$content = $content.Remove($patchGroup.Index, $patchGroup.Length).Insert($patchGroup.Index, [string]$newPatch)
[IO.File]::WriteAllText($gradleFile, $content, [Text.UTF8Encoding]::new($false))
