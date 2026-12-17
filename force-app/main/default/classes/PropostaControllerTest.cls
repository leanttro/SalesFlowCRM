@isTest
private class PropostaControllerTest {
    class Falso implements HttpCalloutMock {
        Integer codigo;
        Falso(Integer codigo) { this.codigo = codigo; }
        public HttpResponse respond(HttpRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(codigo);
            res.setBody('{"ok":true,"total":850,"desconto":15,"precisaGerente":true,"itens":[{"codigo":"T-CAN","quantidade":100}],"fontes":["politica_desconto.md"]}');
            return res;
        }
    }

    @TestSetup
    static void dados() {
        insert new Lead(LastName = 'Teste', Company = 'Padaria Ficticia');
        insert new Produto__c(Name = 'Caneca', Codigo__c = 'T-CAN', PrecoBase__c = 10, QtdMinima__c = 50, Ativo__c = true);
    }

    static Id lead() {
        return [SELECT Id FROM Lead LIMIT 1].Id;
    }

    @isTest static void proporNaoGravaNada() {
        Test.setMock(HttpCalloutMock.class, new Falso(200));
        Test.startTest(); PropostaController.Proposta p = PropostaController.propor(lead(), '100 canecas com 15%'); Test.stopTest();
        Assert.areEqual(850, p.total);
        Assert.areEqual(0, [SELECT COUNT() FROM Orcamento__c]);
    }

    @isTest static void falhaDoAgenteViraErro() {
        Test.setMock(HttpCalloutMock.class, new Falso(500));
        try {
            Test.startTest(); PropostaController.propor(lead(), 'pedido'); Test.stopTest();
            Assert.fail('Deveria falhar');
        } catch (AuraHandledException e) {
            Assert.isTrue(e.getMessage().contains('500'));
        }
    }

    @isTest static void confirmarCriaEEnviaParaGerente() {
        PropostaController.Resultado r = PropostaController.criar(
            lead(), 15, '[{"codigo":"T-CAN","quantidade":100}]', 'politica_desconto.md');
        Assert.areEqual('Aguardando aprovação', r.status);
        Assert.areEqual(850, r.total);
    }

    @isTest static void confirmarNaoFuraORegraDeDesconto() {
        try {
            PropostaController.criar(lead(), 25, '[{"codigo":"T-CAN","quantidade":100}]', null);
            Assert.fail('Deveria bloquear');
        } catch (AuraHandledException e) {
            Assert.areEqual(0, [SELECT COUNT() FROM Orcamento__c]);
        }
    }
}
