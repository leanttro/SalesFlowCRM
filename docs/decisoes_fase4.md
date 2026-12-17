# Decisões da Fase 4 (RAG)

- Documentos fictícios em knowledge/. Um trecho por seção.
- Embeddings locais: paraphrase-multilingual-MiniLM-L12-v2 (fastembed, sem GPU). Banco: Chroma.
- Modelo de resposta: openai/gpt-oss-120b na Groq (plano grátis tem limite de tokens por minuto).
- Recusa em duas camadas: similaridade mínima e resposta sem citação é descartada.
- O limite de similaridade (0,25) ainda não foi calibrado. Ajustar na avaliação (Fase 7).
- Preço não fica nos documentos: vem sempre do Salesforce.
