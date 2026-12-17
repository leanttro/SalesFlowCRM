function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
sf project deploy start --source-dir "force-app/main/default/classes/OrcamentoServiceTest.cls" --target-org SalesFlow
Conferir "deploy"
sf apex run test --class-names OrcamentoServiceTest --class-names OrcamentoVencidoBatchTest --class-names OrcamentoRestTest --class-names OrcamentoPermissaoTest --result-format human --code-coverage --wait 10 --target-org SalesFlow
Conferir "testes"
Write-Host "FASE 3 OK" -ForegroundColor Green
