for (CronTrigger t : [SELECT Id FROM CronTrigger WHERE CronJobDetail.Name = 'OrcamentoVencidoDiario']) {
    System.abortJob(t.Id);
}
