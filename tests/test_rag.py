import re
import sys
from pathlib import Path

RAIZ = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(RAIZ / "agent"))
import rag  # noqa: E402

TRECHOS = [{"fonte": "politica_desconto.md", "secao": "Bloqueado", "texto": "x"}]


def ler(caminho):
    return (RAIZ / caminho).read_text(encoding="utf-8")


def test_limites_de_desconto_iguais_no_apex_e_no_documento():
    apex = ler("force-app/main/default/classes/OrcamentoService.cls")
    doc = ler("knowledge/politica_desconto.md")
    automatico = re.search(r"LIMITE_AUTOMATICO = (\d+)", apex).group(1)
    maximo = re.search(r"LIMITE_MAXIMO = (\d+)", apex).group(1)
    assert f"de 0% até {automatico}%" in doc
    assert f"acima de {automatico}% até {maximo}%" in doc
    assert f"acima de {maximo}% são bloqueados" in doc


def test_catalogo_igual_aos_dados_do_salesforce():
    apex = ler("scripts/dados_exemplo.apex")
    catalogo = ler("knowledge/catalogo.md")
    ativos = re.findall(r"Codigo__c='([^']+)'.*?QtdMinima__c=(\d+), PrazoProducaoDias__c=(\d+), Ativo__c=true", apex)
    assert len(ativos) == 5
    for codigo, minimo, prazo in ativos:
        secao = catalogo.split(f"## {codigo} ")[1].split("\n## ")[0]
        assert f"mínima: {minimo} unidades" in secao
        assert f"produção: {prazo} dias" in secao


def test_recusa_sem_trechos_nao_chama_o_modelo():
    def nao_pode(_):
        raise AssertionError("não deveria chamar")
    assert rag.responder("?", achados=[], modelo=nao_pode)["resposta"] == rag.RECUSA


def test_resposta_sem_citacao_vira_recusa():
    r = rag.responder("?", achados=TRECHOS, modelo=lambda _: "Pode dar 50%.")
    assert r == {"resposta": rag.RECUSA, "fontes": []}


def test_resposta_com_citacao_mostra_a_fonte():
    r = rag.responder("?", achados=TRECHOS, modelo=lambda _: "Bloqueado [1].")
    assert r["fontes"] == ["politica_desconto.md (Bloqueado)"]
