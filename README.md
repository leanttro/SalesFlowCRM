# 🔍 Consulta TJSP — Monitor de Processos

Automatiza a consulta de processos no TJSP, filtra por período e detecta novidades.

---

## Instalação

```bash
pip install playwright openpyxl
playwright install chromium
```

---

## Como usar

### 1. Edite a lista de processos

Abra o `consulta_tjsp.py` e edite a variável `PROCESSOS`:

```python
PROCESSOS = [
    "1000001-02.2020.8.26.0100",
    "1000002-03.2021.8.26.0100",
]
```

O formato padrão do TJSP é: `NNNNNNN-DD.AAAA.8.26.CCCC`

### 2. Defina quantos dias pra trás consultar

```python
DIAS_ATRAS = 5  # últimos 5 dias
```

### 3. Rode

```bash
python consulta_tjsp.py
```

---

## O que é gerado (pasta `saida/`)

| Arquivo | Conteúdo |
|---|---|
| `processos_hoje.xlsx` | Todas as movimentações do período |
| `processos_anterior.xlsx` | Backup da consulta anterior |
| `novidades.xlsx` | Só o que mudou desde a última consulta |

---

## Para rodar todo dia automaticamente

### Windows — Agendador de Tarefas
1. Abra o Agendador de Tarefas
2. Crie uma tarefa básica
3. Ação: `python C:\caminho\consulta_tjsp.py`
4. Gatilho: todo dia às 7h

### Mac/Linux — Cron
```bash
crontab -e
# Adicione a linha:
0 7 * * * /usr/bin/python3 /caminho/consulta_tjsp.py
```

---

## Próximos passos

- [ ] Integrar alerta no WhatsApp (Evolution API ou Baileys)
- [ ] Adicionar suporte ao TRT e STJ
- [ ] Criar painel web pra o cliente visualizar
