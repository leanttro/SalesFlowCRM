@isTest
private class OrcamentoRestTest {
    @TestSetup
    static void dados() {
        insert new Lead(LastName = 'Teste', Company = 'Padaria Ficticia');
        insert new List<Produto__c>{
            new Produto__c(Name = 'Caneca', Codigo__c = 'T-CAN', PrecoBase__c = 10, QtdMinima__c = 50, Ativo__c = true),
            new Produto__c(Name = 'Antigo', Codigo__c = 'T-OLD', PrecoBase__c = 10, QtdMinima__c = 1, Ativo__c = false)
        };
    }

    static String corpo(Decimal desconto, Boolean enviar, String codigo, Integer qtd) {
        return JSON.serialize(new Map<String, Object>{
            'leadId' => [SELECT Id FROM Lead LIMIT 1].Id,
            'descontoPercentual' => desconto,
            'enviar' => enviar,
            'criadoPorIA' => true,
            'resumoIA' => 'Resumo de teste',
            'fontesIA' => 'politica_desconto.md',
            'itens' => new List<Object>{
                new Map<String, Object>{ 'codigo' => codigo, 'quantidade' => qtd }
            }
        });
    }

    static Map<String, Object> chamar(String texto) {
        RestRequest req = new RestRequest();
        req.requestBody = Blob.valueOf(texto);
        req.httpMethod = 'POST';
        RestContext.request = req;
        RestContext.response = new RestResponse();
        OrcamentoRest.criar();
        return (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
    }

    static Integer total() {
        return [SELECT COUNT() FROM Orcamento__c];
    }

    @isTest static void payloadValidoCriaRascunho() {
        Map<String, Object> r = chamar(corpo(0, false, 'T-CAN', 100));
        Assert.areEqual(201, RestContext.response.statusCode);
        Assert.areEqual(OrcamentoService.RASCUNHO, (String) r.get('status'));
        Assert.areEqual(1000, (Decimal) r.get('valorBruto'));
        Orcamento__c o = [SELECT CriadoPorIA__c, FontesIA__c FROM Orcamento__c];
        Assert.isTrue(o.CriadoPorIA__c);
        Assert.areEqual('politica_desconto.md', o.FontesIA__c);
    }

    @isTest static void enviarAprovaCincoSozinho() {
        Map<String, Object> r = chamar(corpo(5, true, 'T-CAN', 100));
        Assert.areEqual(OrcamentoService.APROVADO, (String) r.get('status'));
        Assert.areEqual(950, (Decimal) r.get('valorTotal'));
    }

    @isTest static void enviarQuinzeAguardaGerente() {
        Map<String, Object> r = chamar(corpo(15, true, 'T-CAN', 100));
        Assert.areEqual(OrcamentoService.AGUARDANDO, (String) r.get('status'));
        Assert.areEqual(850, (Decimal) r.get('valorTotal'));
    }

    @isTest static void vinteECincoBloqueadoSemCriarNada() {
        chamar(corpo(25, true, 'T-CAN', 100));
        Assert.areEqual(400, RestContext.response.statusCode);
        Assert.areEqual(0, total());
    }

    @isTest static void quantidadeAbaixoDoMinimoDesfazTudo() {
        chamar(corpo(0, false, 'T-CAN', 10));
        Assert.areEqual(400, RestContext.response.statusCode);
        Assert.areEqual(0, total(), 'Rollback: nenhum orcamento fica para tras');
    }

    @isTest static void produtoInexistenteEInativo() {
        chamar(corpo(0, false, 'NAO-EXISTE', 100));
        Assert.areEqual(400, RestContext.response.statusCode);
        chamar(corpo(0, false, 'T-OLD', 10));
        Assert.areEqual(400, RestContext.response.statusCode);
        Assert.areEqual(0, total());
    }

    @isTest static void payloadInvalido() {
        chamar('{ isto nao e json');
        Assert.areEqual(400, RestContext.response.statusCode);
        chamar('{"itens": []}');
        Assert.areEqual(400, RestContext.response.statusCode);
        chamar('{"leadId":"' + [SELECT Id FROM Lead LIMIT 1].Id + '","itens":[{"codigo":"T-CAN","quantidade":-5}]}');
        Assert.areEqual(400, RestContext.response.statusCode);
        Assert.areEqual(0, total());
    }

    @isTest static void consultaPorId() {
        Map<String, Object> r = chamar(corpo(15, true, 'T-CAN', 100));
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/orcamentos/' + (String) r.get('orcamentoId');
        req.httpMethod = 'GET';
        RestContext.request = req;
        RestContext.response = new RestResponse();
        OrcamentoRest.consultar();
        Assert.areEqual(200, RestContext.response.statusCode);
        Map<String, Object> g = (Map<String, Object>) JSON.deserializeUntyped(RestContext.response.responseBody.toString());
        Assert.areEqual(OrcamentoService.AGUARDANDO, (String) g.get('status'));
    }
}
