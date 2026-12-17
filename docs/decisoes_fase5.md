# Fase 5: agente

- O modelo só escolhe ferramentas. Cálculo, validação e gravação são código.
- Não existe ferramenta de gravação: o POST só roda depois do "s" do vendedor.
- Preço vem do Salesforce; o Apex copia o preço de novo ao gravar.
- Lead precisa ter saído de buscar_lead (o modelo não inventa Id).
- Limite de 8 passos. Log em logs/agente.jsonl (fora do Git).
- Acesso à org pelo sf CLI nesta fase; OAuth fica para a Fase 6.
- Limitação: prompt injection é reduzida, não eliminada; a proteção real são as travas no código.
