function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
sf apex run --file scripts/fase3_org.apex --target-org SalesFlow
Conferir "fila dos gerentes"
sf apex run --file scripts/fase3_pendentes.apex --target-org SalesFlow
Conferir "orcamentos pendentes"
sf apex run test --class-names OrcamentoServiceTest --class-names OrcamentoVencidoBatchTest --class-names OrcamentoRestTest --class-names OrcamentoPermissaoTest --result-format human --code-coverage --wait 10 --target-org SalesFlow
Conferir "testes"
Write-Host "FASE 3 OK" -ForegroundColor Green
