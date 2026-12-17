// Coloca voce na fila dos gerentes
Group fila = [SELECT Id FROM Group WHERE Type = 'Queue' AND DeveloperName = 'Gerentes_Orcamento'];
if ([SELECT COUNT() FROM GroupMember WHERE GroupId = :fila.Id AND UserOrGroupId = :UserInfo.getUserId()] == 0) {
    insert new GroupMember(GroupId = fila.Id, UserOrGroupId = UserInfo.getUserId());
}
