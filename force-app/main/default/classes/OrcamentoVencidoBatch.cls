public with sharing class OrcamentoVencidoBatch implements Database.Batchable<SObject>, Schedulable {
    public Database.QueryLocator start(Database.BatchableContext bc) {
        List<String> abertos = new List<String>{ OrcamentoService.RASCUNHO, OrcamentoService.AGUARDANDO };
        return Database.getQueryLocator([
            SELECT Id FROM Orcamento__c
            WHERE ValidoAte__c < TODAY AND Status__c IN :abertos
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Orcamento__c> lote) {
        for (Orcamento__c o : lote) {
            o.Status__c = OrcamentoService.VENCIDO;
        }
        Database.update(lote, false);
    }

    public void finish(Database.BatchableContext bc) {}

    public void execute(SchedulableContext sc) {
        Database.executeBatch(new OrcamentoVencidoBatch(), 200);
    }
}
