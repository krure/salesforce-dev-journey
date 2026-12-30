/**
 * @description Controlador Apex para el componente LWC massUserCreator.
 *              Devuelve Perfiles, Roles y Conjuntos de Permisos, y crea
 *              usuarios de forma masiva con asignación de permission sets.
 */
public with sharing class MassUserCreatorController {
  public class OptionWrapper {
    @AuraEnabled
    public String label { get; set; }
    @AuraEnabled
    public String value { get; set; }
    public OptionWrapper(String label, String value) {
      this.label = label;
      this.value = value;
    }
  }

  public class UserInputWrapper {
    @AuraEnabled
    public String firstName { get; set; }
    @AuraEnabled
    public String lastName { get; set; }
    @AuraEnabled
    public String email { get; set; }
    @AuraEnabled
    public String username { get; set; }
    @AuraEnabled
    public String profileId { get; set; }
    @AuraEnabled
    public String roleId { get; set; }
    @AuraEnabled
    public List<String> permissionSetIds { get; set; }
  }

  public class UserResultWrapper {
    @AuraEnabled
    public Boolean success { get; set; }
    @AuraEnabled
    public String userId { get; set; }
    @AuraEnabled
    public String fullName { get; set; }
    @AuraEnabled
    public String email { get; set; }
    @AuraEnabled
    public String errorMessage { get; set; }

    public UserResultWrapper(
      Boolean success,
      String userId,
      String fullName,
      String email,
      String errorMessage
    ) {
      this.success = success;
      this.userId = userId;
      this.fullName = fullName;
      this.email = email;
      this.errorMessage = errorMessage;
    }
  }

  // ── Consultas ────────────────────────────────────────────────────────────

  @AuraEnabled(cacheable=true)
  public static List<OptionWrapper> getProfiles() {
    List<OptionWrapper> options = new List<OptionWrapper>();
    for (Profile p : [
      SELECT Id, Name
      FROM Profile
      WITH USER_MODE
      ORDER BY Name ASC
      LIMIT 200
    ]) {
      options.add(new OptionWrapper(p.Name, p.Id));
    }
    return options;
  }

  @AuraEnabled(cacheable=true)
  public static List<OptionWrapper> getUserRoles() {
    List<OptionWrapper> options = new List<OptionWrapper>();
    for (UserRole r : [
      SELECT Id, Name
      FROM UserRole
      WITH USER_MODE
      ORDER BY Name ASC
      LIMIT 500
    ]) {
      options.add(new OptionWrapper(r.Name, r.Id));
    }
    return options;
  }

  @AuraEnabled(cacheable=true)
  public static List<OptionWrapper> getPermissionSets() {
    List<OptionWrapper> options = new List<OptionWrapper>();
    for (PermissionSet ps : [
      SELECT Id, Label
      FROM PermissionSet
      WHERE IsOwnedByProfile = FALSE
      WITH USER_MODE
      ORDER BY Label ASC
      LIMIT 500
    ]) {
      options.add(new OptionWrapper(ps.Label, ps.Id));
    }
    return options;
  }

  // ── Creación masiva ──────────────────────────────────────────────────────

  @AuraEnabled
  public static List<UserResultWrapper> createUsers(
    List<UserInputWrapper> userInputs
  ) {
    List<UserResultWrapper> results = new List<UserResultWrapper>();
    if (userInputs == null || userInputs.isEmpty()) {
      return results;
    }

    List<User> usersToInsert = new List<User>();
    for (UserInputWrapper input : userInputs) {
      usersToInsert.add(
        new User(
          FirstName = input.firstName,
          LastName = input.lastName,
          Email = input.email,
          Username = String.isNotBlank(input.username)
            ? input.username
            : input.email,
          Alias = buildAlias(input.firstName, input.lastName),
          ProfileId = input.profileId,
          UserRoleId = String.isNotBlank(input.roleId) ? input.roleId : null,
          TimeZoneSidKey = 'America/Mexico_City',
          LocaleSidKey = 'es_MX',
          EmailEncodingKey = 'UTF-8',
          LanguageLocaleKey = 'es'
        )
      );
    }

    Database.SaveResult[] saveResults = Database.insert(usersToInsert, false);
    List<PermissionSetAssignment> assignments = new List<PermissionSetAssignment>();

    for (Integer i = 0; i < saveResults.size(); i++) {
      Database.SaveResult sr = saveResults[i];
      UserInputWrapper inp = userInputs[i];
      String fullName = inp.firstName + ' ' + inp.lastName;

      if (sr.isSuccess()) {
        results.add(
          new UserResultWrapper(true, sr.getId(), fullName, inp.email, null)
        );
        if (inp.permissionSetIds != null) {
          for (String psId : inp.permissionSetIds) {
            assignments.add(
              new PermissionSetAssignment(
                AssigneeId = sr.getId(),
                PermissionSetId = psId
              )
            );
          }
        }
      } else {
        results.add(
          new UserResultWrapper(
            false,
            null,
            fullName,
            inp.email,
            sr.getErrors()[0].getMessage()
          )
        );
      }
    }

    if (!assignments.isEmpty()) {
      if (
        PermissionSetAssignment.SObjectType.getDescribe(
            SObjectDescribeOptions.DEFERRED
          )
          .isCreateable()
      )
        Database.insert(assignments, false);
    }
    return results;
  }

  private static String buildAlias(String firstName, String lastName) {
    String base = '';
    if (String.isNotBlank(firstName))
      base += firstName.left(1);
    if (String.isNotBlank(lastName))
      base += lastName.left(7);
    return base.left(8).toLowerCase();
  }
}
