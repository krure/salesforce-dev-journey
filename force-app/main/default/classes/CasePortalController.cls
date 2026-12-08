public with sharing class CasePortalController {
  @AuraEnabled
  public static Id createCase(
    String subject,
    String description,
    String priority
  ) {
    Case c = new Case(
      Subject = subject,
      Description = description,
      Priority = priority,
      Status = 'New'
    );
    //We need to add security to this DML operation
    if (Case.SObjectType.getDescribe().isCreateable()) {
      insert c;
    }

    return c.Id;
  }

  @AuraEnabled(cacheable=true)
  public static List<Case> getMyCases() {
    return [
      SELECT
        Id,
        CaseNumber,
        Subject,
        Status,
        CreatedDate,
        Priority,
        Integration_Status__c,
        Last_Integration_Error__c
      FROM Case
      WHERE CreatedById = :UserInfo.getUserId()
      WITH USER_MODE
      ORDER BY CreatedDate DESC
    ];
  }
}
