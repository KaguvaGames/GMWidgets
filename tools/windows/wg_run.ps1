# Compiles the demo with Igor and runs its autotest (GMWG_AUTOTEST=1). Windows needs no DLL: every widget call answers
# NotSupported and the in-game preview is GML. Must run in the desktop session (see wg_task.ps1).
# Usage: wg_run.ps1 -Root <repo folder> -Work <scratch folder>
param([string]$Root = (Resolve-Path "$PSScriptRoot\..\..").Path, [string]$Work = 'C:\gmx\gmwidgets\work')
$ErrorActionPreference = 'Continue'
$out = "$Work\out"; $bin = "$Work\bin"; $src = "$Work\proj"
Remove-Item -Recurse -Force "$Work\cache", "$Work\temp", $bin, $src, "$Work\game.zip" -ErrorAction SilentlyContinue   # a stale cache runs old GML
New-Item -ItemType Directory -Force $Work, $out, $bin | Out-Null
Get-ChildItem $out -File | Remove-Item -Force
Copy-Item -Recurse "$Root\source\GMWidgets_gml" $src
$rt = (Get-ChildItem 'C:\ProgramData\GameMakerStudio2\Cache\runtimes' -Directory -Filter 'runtime-*' | Sort-Object { [version]($_.Name -replace 'runtime-', '') } -Descending | Select-Object -First 1).FullName
$uf = Get-ChildItem "$env:APPDATA\GameMakerStudio2" -Directory | Where-Object { Test-Path (Join-Path $_.FullName 'licence.plist') } | Select-Object -First 1
"runtime: $rt"
Push-Location $Work
& "$rt\bin\igor\windows\x64\Igor.exe" -j=8 "--project=$src\GMWidgets.yyp" "--rp=$rt" "--uf=$($uf.FullName)" "--cache=$Work\cache" "--temp=$Work\temp" "--of=$bin\game.win" "--tf=$Work\game.zip" -r=VM -- windows PackageZip *> "$out\igor.log"
Pop-Location
if (-not (Test-Path "$Work\game.zip")) {
    'COMPILE FAILED'
    Select-String -Path "$out\igor.log" -Pattern 'error|Error' | ForEach-Object { $_.Line } | Select-Object -Unique -First 40
    Get-Content "$out\igor.log" -Tail 25
    exit 1
}
'build ok'
Expand-Archive "$Work\game.zip" -DestinationPath $bin -Force
$save = Join-Path $env:LOCALAPPDATA 'GMWidgets'
Get-ChildItem $save -Filter 'gmwidgets_*' -ErrorAction SilentlyContinue | Remove-Item -Force
$env:GMWG_AUTOTEST = '1'
$env:GMWG_NOW = [string][DateTimeOffset]::UtcNow.ToUnixTimeSeconds()
$p = Start-Process -FilePath "$rt\windows\x64\Runner.exe" -ArgumentList "-game `"$bin\data.win`" -debugoutput `"$out\runner.log`"" -WorkingDirectory $bin -PassThru
if (-not $p.WaitForExit(180000)) { $p.Kill(); 'TIMEOUT' }
"exit code: $($p.ExitCode)"
Get-ChildItem $save -Filter 'gmwidgets_autotest_*' -ErrorAction SilentlyContinue | Copy-Item -Destination $out
if (Test-Path "$out\gmwidgets_autotest_log.txt") { Get-Content "$out\gmwidgets_autotest_log.txt" } else { 'NO gmwidgets_autotest_log.txt' }
Select-String -Path "$out\runner.log" -Pattern 'ERROR|exception|not found|failed to load' | ForEach-Object { $_.Line } | Select-Object -First 30
