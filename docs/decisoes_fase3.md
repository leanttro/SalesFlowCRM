# Decisões da Fase 3

## Aprovação: processo clássico
A Salesforce investe hoje nas Flow Approval Processes, que são a opção indicada para aprovações novas. Aqui foi usado o processo de aprovação clássico, que continua suportado, porque:
- é uma etapa só, com um aprovador (fila de gerentes);
- dá para testar de ponta a ponta em Apex, com System.runAs.

Limitação: em um projeto real, avaliar Flow Approval Processes.

## Permissões
- Vendedor: cria, lê e edita os próprios orçamentos (editar é necessário para incluir itens). Não exclui. Objeto é Private.
- Gerente: lê todos os orçamentos e é o único com a Custom Permission Aprovar_Orcamento.
- Orcamento_Acesso (fase 1) continua só para o administrador.

## Mudanças no OrcamentoService
- enviar() agora submete ao processo de aprovação quando o desconto passa de 10%.
- Orçamento vencido não pode ser aprovado, mesmo com pendência aberta.

## Deploy
- Classe usada por job agendado não pode ser alterada: o script cancela o agendamento, publica e agenda de novo.
