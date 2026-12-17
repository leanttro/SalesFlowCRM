@isTest
private class OrcamentoServiceTest {
    @TestSetup
    static void dados() {
        // Usuario SEM a permissao de aprovar (o admin que roda o teste pode ser gerente)
        System.runAs(new User(Id = UserInfo.getUserId())) {
            User u = new User(
                Alias = 'semperm', LastName = 'semperm', Email = 'semperm@exemplo.com',
                Username = 'semperm.' + System.currentTimeMillis() + '@exemplo.com.teste',
                ProfileId = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce'].Id,
                EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'pt_BR',
                LocaleSidKey = 'pt_BR', TimeZoneSidKey = 'America/Sao_Paulo');
            insert u;
            insert new PermissionSetAssignment(
                AssigneeId = u.Id,
                PermissionSetId = [SELECT Id FROM PermissionSet WHERE Name = 'Orcamento_Vendedor'].Id);
        }
        insert new Lead(LastName = 'Teste', Company = 'Padaria Ficticia');
        insert new List<Produto__c>{
            new Produto__c(Name = 'Caneca', Codigo__c = 'T-CAN', PrecoBase__c = 10, QtdMinima__c = 50, Ativo__c = true),
            new Produto__c(Name = 'Antigo', Codigo__c = 'T-OLD', PrecoBase__c = 10, QtdMinima__c = 1, Ativo__c = false)
        };
    }

    // Passa o orcamento para o usuario sem permissao e devolve esse usuario
    static User donoSemPermissao(Id orcamentoId) {
        User u = [SELECT Id FROM User WHERE Alias = 'semperm' AND IsActive = true ORDER BY CreatedDate DESC LIMIT 1];
        update new Orcamento__c(Id = orcamentoId, OwnerId = u.Id);
        return u;
    }

    static Id produto(String codigo) {
        return [SELECT Id FROM Produto__c WHERE Codigo__c = :codigo].Id;
    }

    static Orcamento__c novo(Decimal desconto) {
        return new Orcamento__c(Lead__c = [SELECT Id FROM Lead LIMIT 1].Id, DescontoPercentual__c = desconto);
    }

    static ItemOrcamento__c item(Id orcamentoId, String codigo, Integer qtd) {
        return new ItemOrcamento__c(Orcamento__c = orcamentoId, Produto__c = produto(codigo), Quantidade__c = qtd);
    }

    static Id enviado(Decimal desconto) {
        Orcamento__c o = novo(desconto);
        insert o;
        insert item(o.Id, 'T-CAN', 100);
        OrcamentoService.enviar(new Set<Id>{ o.Id });
        return o.Id;
    }

    static Orcamento__c ler(Id orcamentoId) {
        return [SELECT Status__c, ValorBruto__c, ValorTotal__c FROM Orcamento__c WHERE Id = :orcamentoId];
    }

    @isTest static void cincoEDezAprovamSozinhos() {
        Orcamento__c cinco = ler(enviado(5));
        Assert.areEqual('Aprovado', cinco.Status__c);
        Assert.areEqual(1000, cinco.ValorBruto__c);
        Assert.areEqual(950, cinco.ValorTotal__c);
        Assert.areEqual('Aprovado', ler(enviado(10)).Status__c);
    }

    @isTest static void quinzeAguardaGerente() {
        Orcamento__c o = ler(enviado(15));
        Assert.areEqual('Aguardando aprovação', o.Status__c);
        Assert.areEqual(850, o.ValorTotal__c);
    }

    @isTest static void vinteECincoBloqueado() {
        Database.SaveResult r = Database.insert(novo(25), false);
        Assert.isFalse(r.isSuccess());
    }

    @isTest static void quantidadeMinimaEProdutoInativo() {
        Orcamento__c o = novo(0);
        insert o;
        Assert.isFalse(Database.insert(item(o.Id, 'T-CAN', 10), false).isSuccess());
        Assert.isFalse(Database.insert(item(o.Id, 'T-OLD', 10), false).isSuccess());
    }

    @isTest static void vendedorNaoAprova() {
        Id orcamentoId = enviado(15);
        System.runAs(donoSemPermissao(orcamentoId)) {
            Orcamento__c o = new Orcamento__c(Id = orcamentoId, Status__c = 'Aprovado');
            Assert.isFalse(Database.update(o, false).isSuccess());
        }
    }

    @isTest static void gerenteAprova() {
        Id orcamentoId = enviado(15);
        OrcamentoService.simularGerente = true;
        update new Orcamento__c(Id = orcamentoId, Status__c = 'Aprovado');
        Assert.areEqual('Aprovado', ler(orcamentoId).Status__c);
    }

    @isTest static void aprovadoFicaTravado() {
        Id orcamentoId = enviado(5);
        System.runAs(donoSemPermissao(orcamentoId)) {
            ItemOrcamento__c existente = [SELECT Id FROM ItemOrcamento__c WHERE Orcamento__c = :orcamentoId];
            existente.Quantidade__c = 200;

            Assert.isFalse(Database.update(new Orcamento__c(Id = orcamentoId, DescontoPercentual__c = 8), false).isSuccess());
            Assert.isFalse(Database.update(new Orcamento__c(Id = orcamentoId, Status__c = 'Rascunho'), false).isSuccess());
            Assert.isFalse(Database.insert(item(orcamentoId, 'T-CAN', 60), false).isSuccess());
            Assert.isFalse(Database.update(existente, false).isSuccess());
            Assert.isFalse(Database.delete(existente, false).isSuccess());
            Assert.isFalse(Database.delete(new Orcamento__c(Id = orcamentoId), false).isSuccess());
        }
    }

    @isTest static void loteDe200() {
        List<Orcamento__c> lista = new List<Orcamento__c>();
        Id leadId = [SELECT Id FROM Lead LIMIT 1].Id; for (Integer n = 0; n < 200; n++) lista.add(new Orcamento__c(Lead__c = leadId, DescontoPercentual__c = Math.mod(n, 2) == 0 ? 5 : 15));
        insert lista;
        Id caneca = produto('T-CAN');
        List<ItemOrcamento__c> itens = new List<ItemOrcamento__c>();
        for (Orcamento__c o : lista) {
            itens.add(new ItemOrcamento__c(Orcamento__c = o.Id, Produto__c = caneca, Quantidade__c = 100));
        }

        Test.startTest();
        insert itens;
        OrcamentoService.enviar(new Map<Id, Orcamento__c>(lista).keySet());
        Test.stopTest();

        Assert.areEqual(100, [SELECT COUNT() FROM Orcamento__c WHERE Status__c = 'Aprovado' AND ValorTotal__c = 950]);
        Assert.areEqual(100, [SELECT COUNT() FROM Orcamento__c WHERE Status__c = 'Aguardando aprovação' AND ValorTotal__c = 850]);
    }
}
