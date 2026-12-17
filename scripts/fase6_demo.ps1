$py = ".\.venv\Scripts\python.exe"
$env:PYTHONUTF8 = "1"
$nc = "$PWD\force-app\main\default\namedCredentials\Agente.namedCredential-meta.xml"
$pasta = "$env:LOCALAPPDATA\cloudflared"
$cf = "$pasta\cloudflared.exe"
if (-not (Test-Path $cf)) {
    New-Item -ItemType Directory -Force $pasta | Out-Null
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $ProgressPreference = "SilentlyContinue"
    Invoke-WebRequest "https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-windows-amd64.exe" -OutFile $cf -UseBasicParsing
}
New-Item -ItemType Directory -Force logs | Out-Null
$log = "$PWD\logs\tunel.log"
$servico = $null; $tunel = $null
try {
    $servico = Start-Process $py -ArgumentList "-m uvicorn servico:app --app-dir agent --port 8000" -PassThru
    $tunel = Start-Process $cf -ArgumentList "tunnel --url http://localhost:8000" -RedirectStandardError $log -PassThru -WindowStyle Hidden
    $url = $null
    foreach ($n in 1..40) {
        Start-Sleep 2
        $achou = Select-String -Path $log -Pattern "https://[a-z0-9]+(-[a-z0-9]+)+\.trycloudflare\.com" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($achou) { $url = $achou.Matches[0].Value; break }
    }
    if (-not $url) { Write-Host "PAROU em: tunel. Mande o print." -ForegroundColor Red; return }
    $original = [IO.File]::ReadAllText($nc)
    [IO.File]::WriteAllText($nc, $original.Replace("https://example.com", $url))
    sf project deploy start --source-dir $nc --target-org SalesFlow
    $falhou = $LASTEXITCODE
    [IO.File]::WriteAllText($nc, $original)
    if ($falhou -ne 0) { Write-Host "PAROU em: deploy da URL. Mande o print." -ForegroundColor Red; return }
    (Select-String -Path .env -Pattern "^AGENT_TOKEN=(.+)$").Matches[0].Groups[1].Value.Trim() | Set-Clipboard
    Write-Host "`nDEMO NO AR. A chave esta copiada (Ctrl+V no Salesforce)." -ForegroundColor Green
    Read-Host "Deixe esta janela aberta. ENTER encerra a demo"
} finally {
    if ($tunel) { Stop-Process -Id $tunel.Id -ErrorAction SilentlyContinue }
    if ($servico) { Stop-Process -Id $servico.Id -ErrorAction SilentlyContinue }
}
