# Decisões da Fase 6

- Fluxo: LWC → Apex → serviço Python. Duas etapas: propor (não grava) e confirmar (Apex grava).
- O serviço Python não tem acesso à org: o Apex envia o Lead e os produtos no pedido. Por isso não há OAuth nem External Client App neste fluxo (menor privilégio). O agente por linha de comando continua usando o login do sf CLI.
- Autenticação Salesforce → Python: Named Credential + External Credential (Custom), com chave no cabeçalho X-Token. A chave fica no .env e na org, nunca no código.
- Túnel: Cloudflare Quick Tunnel, só em demonstração. Sem garantia de disponibilidade e a URL muda a cada execução.
- A confirmação reaproveita OrcamentoRest.processar; a trigger valida preço e desconto de novo.
- Limitação: as fontes citadas na tela são os trechos da política de desconto recuperados pelo RAG.
