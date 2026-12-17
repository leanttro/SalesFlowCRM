import { createElement } from 'lwc';
import GerarProposta from 'c/gerarProposta';
import propor from '@salesforce/apex/PropostaController.propor';
import criar from '@salesforce/apex/PropostaController.criar';

jest.mock('@salesforce/apex/PropostaController.propor', () => ({ default: jest.fn() }), { virtual: true });
jest.mock('@salesforce/apex/PropostaController.criar', () => ({ default: jest.fn() }), { virtual: true });

const esperar = () => new Promise((r) => setTimeout(r, 0));

function montar() {
    const el = createElement('c-gerar-proposta', { is: GerarProposta });
    el.recordId = '00Q1';
    document.body.appendChild(el);
    return el;
}

describe('c-gerar-proposta', () => {
    afterEach(() => {
        document.body.innerHTML = '';
        jest.clearAllMocks();
    });

    it('propõe e só cria depois de confirmar', async () => {
        propor.mockResolvedValue({ ok: true, desconto: 15, total: 850, itens: [{ codigo: 'CAN-001', quantidade: 100 }], fontes: [] });
        criar.mockResolvedValue({ status: 'Aguardando aprovação', total: 850 });
        const el = montar();
        el.shadowRoot.querySelector('.propor').click();
        await esperar();
        expect(criar).not.toHaveBeenCalled();

        el.shadowRoot.querySelector('.confirmar').click();
        await esperar();
        expect(criar).toHaveBeenCalledTimes(1);
        expect(el.shadowRoot.querySelector('.mensagem').textContent).toContain('Aguardando');
    });

    it('mostra a pergunta do agente sem botão de confirmar', async () => {
        propor.mockResolvedValue({ ok: false, mensagem: 'Quantas canecas?' });
        const el = montar();
        el.shadowRoot.querySelector('.propor').click();
        await esperar();
        expect(el.shadowRoot.querySelector('.confirmar')).toBeNull();
        expect(el.shadowRoot.querySelector('.mensagem').textContent).toBe('Quantas canecas?');
    });
});
