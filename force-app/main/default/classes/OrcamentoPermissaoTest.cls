@isTest
private class OrcamentoPermissaoTest {
    static User criarUsuario(String apelido, String permissionSet) {
        User u = new User(
            Alias = apelido, LastName = apelido,
            Email = apelido + '@exemplo.com',
            Username = apelido + '.' + System.currentTimeMillis() + '@exemplo.com.teste',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Minimum Access - Salesforce'].Id,
            EmailEncodingKey = 'UTF-8', LanguageLocaleKey = 'pt_BR',
            LocaleSidKey = 'pt_BR', TimeZoneSidKey = 'America/Sao_Paulo');
        insert u;
        insert new PermissionSetAssignment(
            AssigneeId = u.Id,
            PermissionSetId = [SELECT Id FROM PermissionSet WHERE Name = :permissionSet].Id);
        return u;
    }

    @TestSetup
    static void dados() {
        System.runAs(new User(Id = UserInfo.getUserId())) {
            criarUsuario('vend1', 'Orcamento_Vendedor');
            criarUsuario('vend2', 'Orcamento_Vendedor');
            User gerente = criarUsuario('gerente', 'Orcamento_Gerente');
            insert new GroupMember(
                UserOrGroupId = gerente.Id,
                GroupId = [SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'Gerentes_Orcamento'].Id);
        }
        insert new Produto__c(Name = 'Caneca', Codigo__c = 'T-CAN', PrecoBase__c = 10, QtdMinima__c = 50, Ativo__c = true);
    }

    static User usuario(String apelido) {
        return [SELECT Id FROM User WHERE Alias = :apelido AND IsActive = true ORDER BY CreatedDate DESC LIMIT 1];
    }

    // O vendedor cria o proprio Lead e o orcamento, com as permissoes dele
    static Id criar(String apelido, Decimal desconto, Boolean enviar) {
        OrcamentoRest.Resposta r;
        System.runAs(usuario(apelido)) {
            Lead l = new Lead(LastName = 'Teste', Company = 'Padaria Ficticia');
            insert l;
            r = OrcamentoRest.processar(JSON.serialize(new Map<String, Object>{
                'leadId' => l.Id,
                'descontoPercentual' => desconto,
                'enviar' => enviar,
                'itens' => new List<Object>{
                    new Map<String, Object>{ 'codigo' => 'T-CAN', 'quantidade' => 100 }
                }
            }));
        }
        Assert.isTrue(r.ok, String.join(r.erros, '; '));
        return r.orcamentoId;
    }

    static Id pendencia(Id orcamentoId) {
        return [SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId = :orcamentoId].Id;
    }

    static Boolean decidir(String apelido, Id pendenciaId, String acao) {
        Boolean deuCerto = false;
        System.runAs(usuario(apelido)) {
            Approval.ProcessWorkitemRequest pedido = new Approval.ProcessWorkitemRequest();
            pedido.setWorkitemId(pendenciaId);
            pedido.setAction(acao);
            try {
                deuCerto = Approval.process(pedido).isSuccess();
            } catch (Exception e) {
                deuCerto = false;
            }
        }
        return deuCerto;
    }

    static String status(Id orcamentoId) {
        return [SELECT Status__c FROM Orcamento__c WHERE Id = :orcamentoId].Status__c;
    }

    @isTest static void quinzePassaPelaAprovacao() {
        Id id = criar('vend1', 15, true);
        Assert.areEqual(OrcamentoService.AGUARDANDO, status(id));
        Assert.isTrue(decidir('gerente', pendencia(id), 'Approve'));
        Assert.areEqual(OrcamentoService.APROVADO, status(id));
    }

    @isTest static void gerenteRejeita() {
        Id id = criar('vend1', 15, true);
        Assert.isTrue(decidir('gerente', pendencia(id), 'Reject'));
        Assert.areEqual('Rejeitado', status(id));
    }

    @isTest static void vendedorNaoAprovaOProprio() {
        Id id = criar('vend1', 15, true);
        Assert.isFalse(decidir('vend1', pendencia(id), 'Approve'));
        Assert.areEqual(OrcamentoService.AGUARDANDO, status(id));

        // Tambem nao consegue mudando o status direto, mesmo sem processo aberto
        Id rascunho = criar('vend1', 5, false);
        System.runAs(usuario('vend1')) {
            Orcamento__c o = new Orcamento__c(Id = rascunho, Status__c = OrcamentoService.APROVADO);
            Assert.isFalse(Database.update(o, false).isSuccess());
        }
    }

    @isTest static void vendedorSoVeOsProprios() {
        Id id = criar('vend1', 5, false);
        System.runAs(usuario('vend1')) {
            Assert.areEqual(1, [SELECT COUNT() FROM Orcamento__c WHERE Id = :id WITH USER_MODE]);
        }
        System.runAs(usuario('vend2')) {
            Assert.areEqual(0, [SELECT COUNT() FROM Orcamento__c WHERE Id = :id WITH USER_MODE]);
        }
    }

    @isTest static void vencidoNaoPodeSerAprovado() {
        Id id = criar('vend1', 15, true);
        Id pendenciaId = pendencia(id);
        update new Orcamento__c(Id = id, Status__c = OrcamentoService.VENCIDO);
        Assert.isFalse(decidir('gerente', pendenciaId, 'Approve'));
        Assert.areEqual(OrcamentoService.VENCIDO, status(id));
    }
}
