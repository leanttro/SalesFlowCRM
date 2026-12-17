function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$env:PYTHONUTF8 = "1"
$py = ".\.venv\Scripts\python.exe"
if (-not (Select-String -Path .gitignore -Pattern "logs/" -SimpleMatch -Quiet)) { Add-Content .gitignore "`r`nlogs/" }

& $py -m pytest tests -q
Conferir "testes"
sf org display --target-org SalesFlow | Out-Null
Conferir "conexao com a org"
Write-Host "`nFASE 5 OK. Abrindo o agente..." -ForegroundColor Green
& $py agent/agente.py
Conferir "agente"
