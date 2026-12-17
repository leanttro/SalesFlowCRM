trigger ItemOrcamentoTrigger on ItemOrcamento__c (before insert, before update, before delete) {
    OrcamentoService.validarItens(Trigger.isDelete ? Trigger.old : Trigger.new, Trigger.oldMap);
}
