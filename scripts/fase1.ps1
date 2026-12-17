function Conferir($etapa) {
    if ($LASTEXITCODE -ne 0) { Write-Host "PAROU em: $etapa. Mande o print." -ForegroundColor Red; exit 1 }
}
sf project deploy start --source-dir force-app/main/default/objects/Produto__c --source-dir force-app/main/default/objects/Orcamento__c --source-dir force-app/main/default/objects/ItemOrcamento__c --source-dir force-app/main/default/tabs/Produto__c.tab-meta.xml --source-dir force-app/main/default/tabs/Orcamento__c.tab-meta.xml --source-dir force-app/main/default/customPermissions/Aprovar_Orcamento.customPermission-meta.xml --source-dir force-app/main/default/permissionsets/Orcamento_Acesso.permissionset-meta.xml --source-dir force-app/main/default/classes/OrcamentoService.cls --source-dir force-app/main/default/classes/OrcamentoServiceTest.cls --source-dir force-app/main/default/triggers/OrcamentoTrigger.trigger --source-dir force-app/main/default/triggers/ItemOrcamentoTrigger.trigger --target-org SalesFlow
Conferir "deploy"
sf org assign permset --name Orcamento_Acesso --target-org SalesFlow
Conferir "permissao"
sf apex run --file scripts/dados_exemplo.apex --target-org SalesFlow
Conferir "dados de exemplo"
sf apex run test --class-names OrcamentoServiceTest --result-format human --code-coverage --wait 10 --target-org SalesFlow
Conferir "testes"
Write-Host "FASE 1 OK" -ForegroundColor Green
