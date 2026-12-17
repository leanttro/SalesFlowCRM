# Decisões da Fase 1

- ValorBruto__c é roll-up (soma dos subtotais). ValorTotal__c é calculado em Apex.
- Preço unitário é copiado do Produto__c. O valor enviado por quem chama é ignorado.
- O orçamento nasce como Rascunho. OrcamentoService.enviar() aprova até 10% ou manda para o gerente.
- Aprovado e Vencido travam desconto, Lead, itens e exclusão.
- Aprovar manualmente exige a permissão customizada Aprovar_Orcamento.
