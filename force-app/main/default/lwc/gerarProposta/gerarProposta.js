import { LightningElement, api } from 'lwc';
import proporApex from '@salesforce/apex/PropostaController.propor';
import criarApex from '@salesforce/apex/PropostaController.criar';

export default class GerarProposta extends LightningElement {
    @api recordId;
    pedido = '';
    proposta;
    mensagem;
    ocupado = false;

    get situacao() {
        return this.proposta.precisaGerente ? 'Vai para o gerente.' : 'Aprovação automática.';
    }

    get fontes() {
        return (this.proposta.fontes || []).join('; ');
    }

    mudar(event) {
        this.pedido = event.target.value;
        // Pedido mudou: a proposta antiga não vale mais
        this.limpar();
    }

    limpar() {
        this.proposta = undefined;
        this.mensagem = undefined;
    }

    async executar(acao) {
        this.ocupado = true;
        this.mensagem = undefined;
        try {
            await acao();
        } catch (e) {
            this.mensagem = e?.body?.message || 'Erro inesperado.';
        } finally {
            this.ocupado = false;
        }
    }

    propor() {
        this.proposta = undefined;
        return this.executar(async () => {
            const r = await proporApex({ leadId: this.recordId, pedido: this.pedido });
            if (r.ok) this.proposta = r;
            else this.mensagem = r.mensagem;
        });
    }

    confirmar() {
        const p = this.proposta;
        return this.executar(async () => {
            const r = await criarApex({
                leadId: this.recordId,
                desconto: p.desconto,
                itensJson: JSON.stringify(p.itens.map((i) => ({ codigo: i.codigo, quantidade: i.quantidade }))),
                fontes: this.fontes
            });
            this.proposta = undefined;
            this.mensagem = `Orçamento criado. Status: ${r.status}. Total: R$ ${r.total}`;
        });
    }
}
