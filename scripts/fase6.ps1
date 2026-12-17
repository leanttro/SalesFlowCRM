function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$env:PYTHONUTF8 = "1"
$py = ".\.venv\Scripts\python.exe"

& $py -m pip install -q fastapi uvicorn
Conferir "instalar fastapi"
if (-not (Select-String -Path .env -Pattern "^AGENT_TOKEN=" -Quiet)) {
    $chave = [guid]::NewGuid().ToString("N") + [guid]::NewGuid().ToString("N")
    Add-Content .env "`r`nAGENT_TOKEN=$chave"
}
& $py -m pytest tests -q
Conferir "testes Python"

$m = "force-app/main/default"
sf project deploy start --target-org SalesFlow --source-dir "$m/classes/PropostaController.cls" --source-dir "$m/classes/PropostaControllerTest.cls" --source-dir "$m/lwc/gerarProposta" --source-dir "$m/externalCredentials/Agente.externalCredential-meta.xml" --source-dir "$m/namedCredentials/Agente.namedCredential-meta.xml" --source-dir "$m/permissionsets/Proposta_IA.permissionset-meta.xml"
Conferir "deploy"
sf org assign permset --name Proposta_IA --target-org SalesFlow
Conferir "permission set"
sf apex run test --class-names OrcamentoServiceTest --class-names OrcamentoVencidoBatchTest --class-names OrcamentoRestTest --class-names OrcamentoPermissaoTest --class-names PropostaControllerTest --result-format human --wait 10 --target-org SalesFlow
Conferir "testes Apex"

if (Get-Command npm.cmd -ErrorAction SilentlyContinue) {
    npm.cmd install --no-audit --no-fund
    Conferir "npm install"
    npm.cmd run test:unit
    Conferir "testes Jest"
} else {
    Write-Host "AVISO: Node.js nao encontrado. Testes Jest NAO rodaram." -ForegroundColor Yellow
}
Write-Host "FASE 6 OK" -ForegroundColor Green
