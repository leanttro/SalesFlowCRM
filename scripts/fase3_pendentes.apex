// Envia para aprovacao os orcamentos que ja estavam aguardando antes desta fase
Set<Id> abertos = new Set<Id>();
for (ProcessInstance p : [SELECT TargetObjectId FROM ProcessInstance WHERE Status = 'Pending']) {
    abertos.add(p.TargetObjectId);
}
List<Approval.ProcessSubmitRequest> pedidos = new List<Approval.ProcessSubmitRequest>();
for (Orcamento__c o : [SELECT Id, OwnerId FROM Orcamento__c
                       WHERE Status__c = :OrcamentoService.AGUARDANDO AND Id NOT IN :abertos LIMIT 50]) {
    Approval.ProcessSubmitRequest pedido = new Approval.ProcessSubmitRequest();
    pedido.setObjectId(o.Id);
    pedido.setSubmitterId(o.OwnerId);
    pedido.setProcessDefinitionNameOrId('Aprovacao_Desconto');
    pedidos.add(pedido);
}
if (!pedidos.isEmpty()) Approval.process(pedidos);
