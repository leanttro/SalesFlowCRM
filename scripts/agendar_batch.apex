String nome = 'OrcamentoVencidoDiario';
for (CronTrigger c : [SELECT Id FROM CronTrigger WHERE CronJobDetail.Name = :nome]) {
    System.abortJob(c.Id);
}
System.schedule(nome, '0 0 2 * * ?', new OrcamentoVencidoBatch());
