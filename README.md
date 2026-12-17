# Assistente de Propostas com IA para Salesforce

Assistente que ajuda vendedores a montar propostas comerciais dentro do Salesforce. O vendedor abre um Lead, escreve o pedido em português e a IA monta o orçamento, aplica a regra de desconto e, se precisar, envia para aprovação do gerente.

> Projeto próprio, com dados fictícios, feito com apoio de IA.

## Demonstração

[GIF ou prints: pedido → resumo → confirmação → orçamento criado]

Exemplo: `100 canecas com 15% de desconto`

1. A IA entende o pedido e busca o produto e as políticas.
2. A tela mostra o resumo: itens, desconto, total e as fontes usadas.
3. Como 15% passa do limite automático, o resumo avisa que vai para o gerente.
4. O vendedor clica em **Confirmar e criar** e o orçamento nasce com status *Aguardando aprovação*.

## Regras de desconto

| Desconto | Resultado |
|---|---|
| Até 10% | Aprovado automaticamente |
| De 10% a 20% | Aprovação do gerente |
| Acima de 20% | Bloqueado |

## Como funciona

LWC no Lead → Apex → [serviço Python / Groq] → [RAG sobre as políticas] → orçamento criado no Salesforce

Decisões de projeto:

- **Preço e regra ficam no Salesforce e em código.** O modelo interpreta o pedido e explica, mas não calcula dinheiro nem decide aprovação.
- **Um humano confirma** antes de o orçamento ser criado (duas etapas: propor e confirmar).
- **Fontes citadas** na resposta, para o vendedor conferir a política usada.

## Tecnologias

- Salesforce: Apex, LWC, [Flow / processo de aprovação], Permission Sets, Named Credential
- IA: Groq ([modelo])
- [RAG: Chroma + embeddings locais]
- [Python / FastAPI]

## Modelo de dados

- `Produto__c`: código, descrição, preço base, quantidade mínima, prazo, ativo
- `Orcamento__c`: Lead, status, desconto, valor bruto, valor total, validade, resumo da IA
- `ItemOrcamento__c`: orçamento, produto, quantidade, preço unitário, subtotal

## Como rodar

1. Crie uma Developer Edition gratuita e conecte com o Salesforce CLI:
   ```bash
   sf org login web --alias SalesFlow
   ```
2. Envie os metadados:
   ```bash
   sf project deploy start --source-dir force-app --target-org SalesFlow
   ```
3. Configure a chave da IA em uma **External Credential** e uma **Named Credential** (a chave nunca vai no código).
4. Atribua os Permission Sets e adicione o componente na página do Lead.
5. [Passos do serviço Python, se existir]

## Testes

- [Testes Apex: descontos de 5%, 10%, 15% e 25%, lote de 200 registros]
- [Avaliação do agente: nº de casos e resultado]

Se ainda não existem, apague esta seção ou escreva "Em andamento".

## Segurança

- Apenas dados fictícios.
- Nenhuma chave ou token no repositório (Named Credential).
- Acesso respeitando as permissões do usuário.

## Limitações e próximos passos

- Sem envio da proposta por e-mail nem assinatura digital.
- [Testes e avaliação ainda em construção]
- [Aprovação do gerente: o que já está feito]

## Autor

Leandro Andrade · [LinkedIn] · [Portfólio]
