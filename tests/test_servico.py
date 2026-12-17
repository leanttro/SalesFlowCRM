import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "agent"))
import servico

CORPO = servico.Pedido(
    pedido="100 canecas com 15%",
    lead={"Id": "00Q1", "Name": "Teste", "Company": "Padaria Ficticia"},
    produtos=[{"Codigo__c": "CAN-001", "Name": "Caneca", "PrecoBase__c": 24.9,
               "QtdMinima__c": 50, "Ativo__c": True}])


def modelo_falso(mensagens):
    args = {"lead_id": "00Q1", "desconto": 15, "itens": [{"codigo": "CAN-001", "quantidade": 100}]}
    return {"tool_calls": [{"id": "1", "function": {"name": "propor_orcamento",
                                                   "arguments": json.dumps(args)}}]}


def test_propoe_com_fonte(monkeypatch):
    monkeypatch.setattr(servico.agente, "registrar", lambda *a, **k: None)
    r = servico.propor(CORPO, modelo_falso, lambda p, n: [{"fonte": "politica_desconto.md", "secao": "Limites"}])
    assert r["ok"] and r["precisaGerente"] and r["total"] == 2116.5
    assert r["fontes"] == ["politica_desconto.md (Limites)"]


def test_pergunta_quando_falta_dado(monkeypatch):
    monkeypatch.setattr(servico.agente, "registrar", lambda *a, **k: None)
    r = servico.propor(CORPO, lambda m: {"content": "Quantas canecas?"})
    assert r == {"ok": False, "mensagem": "Quantas canecas?"}
