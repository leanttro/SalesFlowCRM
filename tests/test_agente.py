import json
import re
import sys
from pathlib import Path

import pytest

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "agent"))
import agente  # noqa: E402

PRODUTOS = [{"Codigo__c": "CAN-001", "Name": "Caneca branca", "PrecoBase__c": 20.0,
             "QtdMinima__c": 50, "Ativo__c": True}]


class Falso:
    criados = []

    def produtos(self):
        return PRODUTOS

    def leads(self):
        return [{"Id": "00Q1", "Name": "Ana Teste", "Company": "Acme"}]

    def criar(self, corpo):
        self.criados.append(corpo)
        return {"ok": True}


@pytest.fixture(autouse=True)
def sem_log(tmp_path, monkeypatch):
    monkeypatch.setattr(agente, "LOG", tmp_path / "log.jsonl")
    Falso.criados = []


def chamada(ferramenta, **args):
    return {"tool_calls": [{"id": ferramenta, "function": {"name": ferramenta, "arguments": json.dumps(args)}}]}


def test_limites_iguais_no_python_e_no_apex():
    apex = (RAIZ / "force-app/main/default/classes/OrcamentoService.cls").read_text(encoding="utf-8")
    assert int(re.search(r"LIMITE_AUTOMATICO = (\d+)", apex).group(1)) == agente.LIMITE_AUTOMATICO
    assert int(re.search(r"LIMITE_MAXIMO = (\d+)", apex).group(1)) == agente.LIMITE_MAXIMO


@pytest.mark.parametrize("desconto,ok,gerente", [(10, True, False), (15, True, True), (25, False, None)])
def test_regra_de_desconto(desconto, ok, gerente):
    r = agente.calcular([{"codigo": "CAN-001", "quantidade": 100}], desconto, PRODUTOS)
    assert r["ok"] is ok
    assert r.get("precisa_gerente") is gerente


def test_quantidade_abaixo_da_minima():
    assert not agente.calcular([{"codigo": "CAN-001", "quantidade": 5}], 0, PRODUTOS)["ok"]


def test_so_grava_depois_da_confirmacao():
    passos = iter([chamada("buscar_lead", nome="ana"), chamada(
        "propor_orcamento", lead_id="00Q1", desconto=15, itens=[{"codigo": "CAN-001", "quantidade": 100}])])
    a = agente.Agente(Falso(), modelo=lambda _: next(passos))
    a.conversar("100 canecas para Ana com 15%")
    assert a.proposta["total"] == 1700.0 and Falso.criados == []
    assert a.confirmar("n") is None and Falso.criados == []


def test_lead_inventado_e_recusado():
    a = agente.Agente(Falso())
    r = a.executar("propor_orcamento", {"lead_id": "00Qfalso", "desconto": 0, "itens": []})
    assert not r["ok"] and a.proposta is None


def test_limite_de_passos():
    a = agente.Agente(Falso(), modelo=lambda _: chamada("listar_produtos"))
    assert "limite de passos" in a.conversar("oi")
