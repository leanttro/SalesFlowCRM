public with sharing class PropostaController {
    public class Item {
        @AuraEnabled public String codigo;
        @AuraEnabled public String nome;
        @AuraEnabled public Integer quantidade;
        @AuraEnabled public Decimal preco;
        @AuraEnabled public Decimal subtotal;
    }

    public class Proposta {
        @AuraEnabled public Boolean ok;
        @AuraEnabled public String mensagem;
        @AuraEnabled public List<Item> itens;
        @AuraEnabled public Decimal bruto;
        @AuraEnabled public Decimal desconto;
        @AuraEnabled public Decimal total;
        @AuraEnabled public Boolean precisaGerente;
        @AuraEnabled public List<String> fontes;
    }

    public class Resultado {
        @AuraEnabled public Id orcamentoId;
        @AuraEnabled public String status;
        @AuraEnabled public Decimal total;
    }

    // Etapa 1: só propõe. Nada é gravado.
    @AuraEnabled
    public static Proposta propor(Id leadId, String pedido) {
        if (String.isBlank(pedido)) throw erro('Escreva o pedido.');
        Lead cliente = [SELECT Id, Name, Company FROM Lead WHERE Id = :leadId WITH USER_MODE];
        List<Produto__c> produtos = [
            SELECT Codigo__c, Name, PrecoBase__c, QtdMinima__c, Ativo__c
            FROM Produto__c WHERE Ativo__c = true WITH USER_MODE LIMIT 200];

        HttpRequest req = new HttpRequest();
        req.setEndpoint('callout:Agente/propor');
        req.setMethod('POST');
        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(120000);
        req.setBody(JSON.serialize(new Map<String, Object>{
            'pedido' => pedido, 'lead' => cliente, 'produtos' => produtos }));

        HttpResponse res;
        try {
            res = new Http().send(req);
        } catch (CalloutException e) {
            throw erro('Não consegui falar com o agente: ' + e.getMessage());
        }
        if (res.getStatusCode() != 200) throw erro('O agente respondeu ' + res.getStatusCode() + '.');
        return (Proposta) JSON.deserialize(res.getBody(), Proposta.class);
    }

    // Etapa 2: o vendedor confirmou. Preço e desconto são validados de novo pela trigger.
    @AuraEnabled
    public static Resultado criar(Id leadId, Decimal desconto, String itensJson, String fontes) {
        OrcamentoRest.Payload p = new OrcamentoRest.Payload();
        p.leadId = leadId;
        p.descontoPercentual = desconto;
        p.itens = (List<OrcamentoRest.ItemPayload>) JSON.deserialize(itensJson, List<OrcamentoRest.ItemPayload>.class);
        p.criadoPorIA = true;
        p.fontesIA = fontes;
        p.enviar = true;

        OrcamentoRest.Resposta r = OrcamentoRest.processar(JSON.serialize(p));
        if (!r.ok) throw erro(String.join(r.erros, ' '));
        Resultado saida = new Resultado();
        saida.orcamentoId = r.orcamentoId;
        saida.status = r.status;
        saida.total = r.valorTotal;
        return saida;
    }

    static AuraHandledException erro(String mensagem) {
        AuraHandledException e = new AuraHandledException(mensagem);
        e.setMessage(mensagem);
        return e;
    }
}
