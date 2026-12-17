@RestResource(urlMapping='/orcamentos/*')
global with sharing class OrcamentoRest {
    public class ItemPayload {
        public String codigo;
        public Decimal quantidade;
    }

    public class Payload {
        public Id leadId;
        public Decimal descontoPercentual;
        public Boolean criadoPorIA;
        public String resumoIA;
        public String fontesIA;
        public Boolean enviar;
        public List<ItemPayload> itens;
    }

    public class Resposta {
        public Boolean ok = false;
        public Id orcamentoId;
        public String status;
        public Decimal valorBruto;
        public Decimal valorTotal;
        public List<String> erros = new List<String>();
    }

    @HttpPost
    global static void criar() {
        String corpo = RestContext.request.requestBody == null ? null : RestContext.request.requestBody.toString();
        Resposta r = processar(corpo);
        responder(r.ok ? 201 : 400, r);
    }

    @HttpGet
    global static void consultar() {
        Resposta r = new Resposta();
        try {
            Id id = Id.valueOf(RestContext.request.requestURI.substringAfterLast('/'));
            Orcamento__c o = [
                SELECT Status__c, ValorBruto__c, ValorTotal__c
                FROM Orcamento__c WHERE Id = :id WITH USER_MODE];
            preencher(r, o);
            r.ok = true;
            responder(200, r);
        } catch (Exception e) {
            r.erros.add('Orçamento não encontrado ou id inválido.');
            responder(404, r);
        }
    }

    // Toda a logica fica aqui (testavel). Tudo ou nada: se algo falha, desfaz tudo.
    public static Resposta processar(String corpo) {
        Resposta r = new Resposta();
        Payload p;
        try {
            p = (Payload) JSON.deserialize(corpo, Payload.class);
        } catch (Exception e) {
            r.erros.add('JSON inválido: ' + e.getMessage());
            return r;
        }
        if (p == null) {
            r.erros.add('Corpo vazio.');
            return r;
        }
        if (p.leadId == null) r.erros.add('Informe leadId.');
        if (p.itens == null || p.itens.isEmpty()) r.erros.add('Informe ao menos um item.');
        if (!r.erros.isEmpty()) return r;

        Set<String> codigos = new Set<String>();
        for (ItemPayload i : p.itens) {
            if (i == null || String.isBlank(i.codigo) || i.quantidade == null || i.quantidade <= 0) {
                r.erros.add('Item inválido: informe codigo e quantidade maior que zero.');
            } else {
                codigos.add(i.codigo.toUpperCase());
            }
        }
        if (!r.erros.isEmpty()) return r;

        // Uma consulta so, fora de loop. O preco NAO vem do chamador: a trigger copia do cadastro.
        Map<String, Id> produtos = new Map<String, Id>();
        for (Produto__c pr : [SELECT Id, Codigo__c FROM Produto__c WHERE Codigo__c IN :codigos WITH USER_MODE]) {
            produtos.put(pr.Codigo__c.toUpperCase(), pr.Id);
        }
        for (String c : codigos) {
            if (!produtos.containsKey(c)) r.erros.add('Produto não encontrado: ' + c);
        }
        if (!r.erros.isEmpty()) return r;

        Savepoint sp = Database.setSavepoint();
        Orcamento__c o = new Orcamento__c(
            Lead__c = p.leadId,
            DescontoPercentual__c = p.descontoPercentual == null ? 0 : p.descontoPercentual,
            CriadoPorIA__c = p.criadoPorIA == true,
            ResumoIA__c = p.resumoIA,
            FontesIA__c = p.fontesIA);
        Database.SaveResult sr = Database.insert(o, false, AccessLevel.USER_MODE);
        if (!sr.isSuccess()) {
            coletar(r, 'Orçamento', sr.getErrors());
            Database.rollback(sp);
            return r;
        }

        List<ItemOrcamento__c> itens = new List<ItemOrcamento__c>();
        for (ItemPayload i : p.itens) {
            itens.add(new ItemOrcamento__c(
                Orcamento__c = o.Id,
                Produto__c = produtos.get(i.codigo.toUpperCase()),
                Quantidade__c = i.quantidade));
        }
        List<Database.SaveResult> srs = Database.insert(itens, false, AccessLevel.USER_MODE);
        for (Integer n = 0; n < srs.size(); n++) {
            if (!srs[n].isSuccess()) coletar(r, 'Item ' + (n + 1), srs[n].getErrors());
        }
        if (!r.erros.isEmpty()) {
            Database.rollback(sp);
            return r;
        }

        if (p.enviar == true) {
            try {
                OrcamentoService.enviar(new Set<Id>{ o.Id });
            } catch (Exception e) {
                r.erros.add('Falha ao enviar: ' + e.getMessage());
                Database.rollback(sp);
                return r;
            }
        }

        Orcamento__c salvo = [
            SELECT Status__c, ValorBruto__c, ValorTotal__c
            FROM Orcamento__c WHERE Id = :o.Id WITH USER_MODE];
        preencher(r, salvo);
        r.orcamentoId = o.Id;
        r.ok = true;
        return r;
    }

    static void preencher(Resposta r, Orcamento__c o) {
        r.orcamentoId = o.Id;
        r.status = o.Status__c;
        r.valorBruto = o.ValorBruto__c;
        r.valorTotal = o.ValorTotal__c;
    }

    static void coletar(Resposta r, String origem, List<Database.Error> erros) {
        for (Database.Error e : erros) {
            r.erros.add(origem + ': ' + e.getMessage());
        }
    }

    static void responder(Integer codigo, Resposta r) {
        RestContext.response.statusCode = codigo;
        RestContext.response.addHeader('Content-Type', 'application/json');
        RestContext.response.responseBody = Blob.valueOf(JSON.serialize(r));
    }
}
