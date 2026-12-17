public with sharing class OrcamentoService {
    public static final String RASCUNHO = 'Rascunho';
    public static final String AGUARDANDO = 'Aguardando aprovação';
    public static final String APROVADO = 'Aprovado';
    public static final String VENCIDO = 'Vencido';
    static final Decimal LIMITE_AUTOMATICO = 10;
    static final Decimal LIMITE_MAXIMO = 20;

    static Boolean aprovacaoAutomatica = false;
    @TestVisible static Boolean simularGerente = false;

    static Boolean ehGerente() {
        return simularGerente || FeatureManagement.checkPermission('Aprovar_Orcamento');
    }

    static Boolean bloqueado(String status) {
        return status == APROVADO || status == VENCIDO;
    }

    // Regras do orcamento (before insert / before update)
    public static void validar(List<Orcamento__c> novos, Map<Id, Orcamento__c> antigos) {
        for (Orcamento__c o : novos) {
            Orcamento__c antigo = antigos == null ? null : antigos.get(o.Id);
            if (o.DescontoPercentual__c == null) o.DescontoPercentual__c = 0;
            Decimal desconto = o.DescontoPercentual__c;

            if (antigo == null && o.Lead__c == null) {
                o.addError('Informe o Lead do orçamento.');
                continue;
            }
            if (desconto < 0 || desconto > LIMITE_MAXIMO) {
                o.addError('Desconto bloqueado: o limite é de 0% a 20%.');
                continue;
            }
            if (antigo != null && bloqueado(antigo.Status__c)) {
                if (desconto != antigo.DescontoPercentual__c || o.Lead__c != antigo.Lead__c) {
                    o.addError('Orçamento aprovado ou vencido não pode ser alterado.');
                }
                if (o.Status__c != antigo.Status__c && o.Status__c != VENCIDO && !ehGerente()) {
                    o.addError('Somente o gerente pode reabrir este orçamento.');
                }
            }
            if (antigo != null && antigo.Status__c == VENCIDO && o.Status__c == APROVADO) {
                o.addError('Orçamento vencido não pode ser aprovado.');
            }
            Boolean virouAprovado = o.Status__c == APROVADO
                && (antigo == null || antigo.Status__c != APROVADO);
            if (virouAprovado && !ehGerente()
                && !(aprovacaoAutomatica && desconto <= LIMITE_AUTOMATICO)) {
                o.addError('Você não tem permissão para aprovar este orçamento.');
            }
            if (antigo == null && o.ValidoAte__c == null) o.ValidoAte__c = Date.today().addDays(15);

            Decimal bruto = o.ValorBruto__c == null ? 0 : o.ValorBruto__c;
            o.ValorTotal__c = (bruto * (100 - desconto) / 100).setScale(2, System.RoundingMode.HALF_UP);
        }
    }

    public static void impedirExclusao(List<Orcamento__c> antigos) {
        for (Orcamento__c o : antigos) {
            if (bloqueado(o.Status__c)) o.addError('Orçamento aprovado ou vencido não pode ser excluído.');
        }
    }

    // Regras dos itens (before insert / update / delete)
    public static void validarItens(List<ItemOrcamento__c> itens, Map<Id, ItemOrcamento__c> antigos) {
        Set<Id> orcamentoIds = new Set<Id>();
        Set<Id> produtoIds = new Set<Id>();
        for (ItemOrcamento__c i : itens) {
            orcamentoIds.add(i.Orcamento__c);
            produtoIds.add(i.Produto__c);
        }
        Map<Id, Orcamento__c> orcamentos = new Map<Id, Orcamento__c>(
            [SELECT Status__c FROM Orcamento__c WHERE Id IN :orcamentoIds WITH SYSTEM_MODE]);
        Map<Id, Produto__c> produtos = new Map<Id, Produto__c>(
            [SELECT Name, Ativo__c, PrecoBase__c, QtdMinima__c
             FROM Produto__c WHERE Id IN :produtoIds WITH SYSTEM_MODE]);

        for (ItemOrcamento__c i : itens) {
            if (bloqueado(orcamentos.get(i.Orcamento__c)?.Status__c)) {
                i.addError('Os itens de um orçamento aprovado ou vencido não podem mudar.');
                continue;
            }
            if (Trigger.isDelete) continue;

            Produto__c p = produtos.get(i.Produto__c);
            if (p == null || !p.Ativo__c) {
                i.addError('Produto inativo ou inexistente.');
            } else if (i.Quantidade__c == null || i.Quantidade__c < p.QtdMinima__c) {
                i.addError('Quantidade abaixo da mínima de ' + p.Name + ': ' + p.QtdMinima__c);
            } else {
                // O preco sempre vem do cadastro, nunca de quem chamou
                ItemOrcamento__c antigo = antigos == null ? null : antigos.get(i.Id);
                i.PrecoUnitario__c = antigo != null && antigo.Produto__c == i.Produto__c
                    ? antigo.PrecoUnitario__c : p.PrecoBase__c;
                i.Subtotal__c = i.Quantidade__c * i.PrecoUnitario__c;
            }
        }
    }

    // Envia rascunhos: ate 10% aprova sozinho, acima disso vai para o gerente
    public static void enviar(Set<Id> ids) {
        List<Orcamento__c> lista = [
            SELECT DescontoPercentual__c, OwnerId FROM Orcamento__c
            WHERE Id IN :ids AND Status__c = :RASCUNHO AND ValorBruto__c > 0
            WITH SYSTEM_MODE];
        for (Orcamento__c o : lista) {
            o.Status__c = o.DescontoPercentual__c > LIMITE_AUTOMATICO ? AGUARDANDO : APROVADO;
        }
        aprovacaoAutomatica = true;
        try {
            update lista;
        } finally {
            aprovacaoAutomatica = false;
        }

        // Acima de 10%: abre o processo de aprovacao para a fila dos gerentes
        List<Approval.ProcessSubmitRequest> pedidos = new List<Approval.ProcessSubmitRequest>();
        for (Orcamento__c o : lista) {
            if (o.Status__c != AGUARDANDO) continue;
            Approval.ProcessSubmitRequest pedido = new Approval.ProcessSubmitRequest();
            pedido.setObjectId(o.Id);
            pedido.setSubmitterId(o.OwnerId);
            pedido.setProcessDefinitionNameOrId('Aprovacao_Desconto');
            pedidos.add(pedido);
        }
        if (!pedidos.isEmpty()) Approval.process(pedidos);
    }
}
