trigger OrcamentoTrigger on Orcamento__c (before insert, before update, before delete) {
    if (Trigger.isDelete) {
        OrcamentoService.impedirExclusao(Trigger.old);
    } else {
        OrcamentoService.validar(Trigger.new, Trigger.oldMap);
    }
}
