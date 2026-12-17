function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
$d = "force-app/main/default/classes"
sf project deploy start --source-dir "$d/OrcamentoVencidoBatch.cls" --source-dir "$d/OrcamentoVencidoBatchTest.cls" --source-dir "$d/OrcamentoRest.cls" --source-dir "$d/OrcamentoRestTest.cls" --target-org SalesFlow
Conferir "deploy"
sf apex run --file scripts/agendar_batch.apex --target-org SalesFlow
Conferir "agendamento"
sf data query --query "SELECT CronJobDetail.Name, CronExpression, State FROM CronTrigger WHERE CronJobDetail.Name = 'OrcamentoVencidoDiario'" --target-org SalesFlow
Conferir "conferir agendamento"
sf apex run test --class-names OrcamentoServiceTest --class-names OrcamentoVencidoBatchTest --class-names OrcamentoRestTest --result-format human --code-coverage --wait 10 --target-org SalesFlow
Conferir "testes"
Write-Host "FASE 2 OK (batch + REST). Falta so o teste pelo terminal." -ForegroundColor Green
