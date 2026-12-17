# Decisões da Fase 2

- OrcamentoVencidoBatch marca como Vencido só Rascunho e Aguardando aprovação com ValidoAte__c anterior a hoje. Aprovado nunca vence. O dia de validade ainda conta como válido.
- Agendamento diário às 02:00 (cron `0 0 2 * * ?`), nome OrcamentoVencidoDiario. O script remove o agendamento antigo antes de criar, então pode rodar mais de uma vez.
- REST /services/apexrest/orcamentos: POST cria, GET /{id} consulta.
- Criação é tudo-ou-nada (Savepoint + rollback): se um item falha, nenhum orçamento fica.
- O preço nunca vem do chamador. Os itens vão por código de produto e a trigger copia o preço do cadastro.
- DML e consultas do REST em modo de usuário (respeita permissões).
- As regras (desconto, quantidade mínima, produto inativo) continuam só no OrcamentoService. O REST reaproveita, não duplica.
