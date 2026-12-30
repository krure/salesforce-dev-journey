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
    //We need to add security to this DML operation , by getting the user permissions to insert records.
    //the deferred constant indicates that no child relationships will be loaded at this time
    if (
      Case.SObjectType.getDescribe(SObjectDescribeOptions.DEFERRED)
        .isCreateable()
    ) {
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
