function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
sf apex run --file scripts/desagendar_batch.apex --target-org SalesFlow
Conferir "cancelar agendamento"
sf project deploy start --source-dir "force-app/main/default/queues/Gerentes_Orcamento.queue-meta.xml" --source-dir "force-app/main/default/workflows/Orcamento__c.workflow-meta.xml" --source-dir "force-app/main/default/approvalProcesses/Orcamento__c.Aprovacao_Desconto.approvalProcess-meta.xml" --source-dir "force-app/main/default/permissionsets/Orcamento_Vendedor.permissionset-meta.xml" --source-dir "force-app/main/default/permissionsets/Orcamento_Gerente.permissionset-meta.xml" --source-dir "force-app/main/default/classes/OrcamentoService.cls" --source-dir "force-app/main/default/classes/OrcamentoPermissaoTest.cls" --target-org SalesFlow
$deploy = $LASTEXITCODE
# Agenda de novo mesmo se o deploy falhar
sf apex run --file scripts/agendar_batch.apex --target-org SalesFlow
Conferir "agendar de novo"
$global:LASTEXITCODE = $deploy
Conferir "deploy"
sf org assign permset --name Orcamento_Gerente --target-org SalesFlow
Conferir "permissao de gerente"
sf apex run --file scripts/fase3_org.apex --target-org SalesFlow
Conferir "fila e orcamentos pendentes"
sf apex run test --class-names OrcamentoServiceTest --class-names OrcamentoVencidoBatchTest --class-names OrcamentoRestTest --class-names OrcamentoPermissaoTest --result-format human --code-coverage --wait 10 --target-org SalesFlow
Conferir "testes"
Write-Host "FASE 3 OK" -ForegroundColor Green
