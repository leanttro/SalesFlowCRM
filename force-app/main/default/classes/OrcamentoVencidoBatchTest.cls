@isTest
private class OrcamentoVencidoBatchTest {
    @TestSetup
    static void dados() {
        insert new Lead(LastName = 'Teste', Company = 'Padaria Ficticia');
        insert new Produto__c(Name = 'Caneca', Codigo__c = 'T-CAN', PrecoBase__c = 10, QtdMinima__c = 50, Ativo__c = true);
    }

    static Id criar(Decimal desconto, Date validoAte, Boolean enviar) {
        Orcamento__c o = new Orcamento__c(
            Lead__c = [SELECT Id FROM Lead LIMIT 1].Id,
            DescontoPercentual__c = desconto,
            ValidoAte__c = validoAte);
        insert o;
        insert new ItemOrcamento__c(
            Orcamento__c = o.Id,
            Produto__c = [SELECT Id FROM Produto__c WHERE Codigo__c = 'T-CAN'].Id,
            Quantidade__c = 100);
        if (enviar) {
            OrcamentoService.enviar(new Set<Id>{ o.Id });
        }
        return o.Id;
    }

    static String status(Id id) {
        return [SELECT Status__c FROM Orcamento__c WHERE Id = :id].Status__c;
    }

    @isTest static void marcaSoOsVencidosEmAberto() {
        Id rascunhoVencido = criar(0, Date.today().addDays(-1), false);
        Id aguardandoVencido = criar(15, Date.today().addDays(-1), true);
        Id aprovadoVencido = criar(5, Date.today().addDays(-1), true);
        Id emDia = criar(0, Date.today().addDays(5), false);
        Id venceHoje = criar(0, Date.today(), false);

        Test.startTest();
        Database.executeBatch(new OrcamentoVencidoBatch(), 200);
        Test.stopTest();

        Assert.areEqual(OrcamentoService.VENCIDO, status(rascunhoVencido));
        Assert.areEqual(OrcamentoService.VENCIDO, status(aguardandoVencido));
        Assert.areEqual(OrcamentoService.APROVADO, status(aprovadoVencido), 'Aprovado nao vence');
        Assert.areEqual(OrcamentoService.RASCUNHO, status(emDia));
        Assert.areEqual(OrcamentoService.RASCUNHO, status(venceHoje), 'Vence so depois do dia');
    }

    @isTest static void agendamentoDiario() {
        Test.startTest();
        Id jobId = System.schedule('TesteVencidoDiario', '0 0 2 * * ?', new OrcamentoVencidoBatch());
        Test.stopTest();
        CronTrigger ct = [SELECT CronExpression FROM CronTrigger WHERE Id = :jobId];
        Assert.areEqual('0 0 2 * * ?', ct.CronExpression);
    }
}
