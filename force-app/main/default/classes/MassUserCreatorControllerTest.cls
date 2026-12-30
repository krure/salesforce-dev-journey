@IsTest
private class MassUserCreatorControllerTest {
  private static Id getTestProfileId() {
    return [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id;
  }

  private static MassUserCreatorController.UserInputWrapper buildInput(
    String first,
    String last,
    String email,
    Id profileId
  ) {
    MassUserCreatorController.UserInputWrapper inp = new MassUserCreatorController.UserInputWrapper();
    inp.firstName = first;
    inp.lastName = last;
    inp.email = email;
    inp.username = email + '.muc';
    inp.profileId = profileId;
    inp.roleId = null;
    inp.permissionSetIds = new List<String>();
    return inp;
  }

  @IsTest
  static void testGetProfiles() {
    Test.startTest();
    List<MassUserCreatorController.OptionWrapper> result = MassUserCreatorController.getProfiles();
    Test.stopTest();
    System.assertNotEquals(0, result.size(), 'Debe haber al menos un perfil.');
  }

  @IsTest
  static void testGetUserRoles() {
    insert new UserRole(
      Name = 'Test Role MUC',
      DeveloperName = 'Test_Role_MUC'
    );
    Test.startTest();
    List<MassUserCreatorController.OptionWrapper> result = MassUserCreatorController.getUserRoles();
    Test.stopTest();
    System.assertNotEquals(0, result.size(), 'Debe haber al menos un rol.');
  }

  @IsTest
  static void testGetPermissionSets() {
    Test.startTest();
    List<MassUserCreatorController.OptionWrapper> result = MassUserCreatorController.getPermissionSets();
    Test.stopTest();
    System.assertNotEquals(null, result);
  }

  @IsTest
  static void testCreateUsersBulk() {
    Id profileId = getTestProfileId();
    List<MassUserCreatorController.UserInputWrapper> inputs = new List<MassUserCreatorController.UserInputWrapper>();
    for (Integer i = 0; i < 5; i++) {
      inputs.add(
        buildInput(
          'User',
          'Bulk' + i,
          'bulk.user.' + i + '@example.com',
          profileId
        )
      );
    }

    Test.startTest();
    List<MassUserCreatorController.UserResultWrapper> results = MassUserCreatorController.createUsers(
      inputs
    );
    Test.stopTest();

    System.assertEquals(5, results.size());
    for (MassUserCreatorController.UserResultWrapper r : results) {
      System.assertEquals(true, r.success, 'Fallo: ' + r.errorMessage);
    }
  }

  @IsTest
  static void testCreateUserWithPermissionSet() {
    PermissionSet ps = new PermissionSet(
      Name = 'TestPS_MUC',
      Label = 'Test PS MUC'
    );
    insert ps;

    MassUserCreatorController.UserInputWrapper input = buildInput(
      'Maria',
      'Garcia',
      'maria.garcia.test@example.com',
      getTestProfileId()
    );
    input.permissionSetIds = new List<String>{ ps.Id };

    Test.startTest();
    List<MassUserCreatorController.UserResultWrapper> results = MassUserCreatorController.createUsers(
      new List<MassUserCreatorController.UserInputWrapper>{ input }
    );
    Test.stopTest();

    System.assertEquals(true, results[0].success, results[0].errorMessage);
    System.assertEquals(
      1,
      [
        SELECT COUNT()
        FROM PermissionSetAssignment
        WHERE AssigneeId = :results[0].userId AND PermissionSetId = :ps.Id
      ]
    );
  }

  @IsTest
  static void testCreateUsersInvalidProfile() {
    // ID con formato válido (prefijo 00e) pero inexistente
    MassUserCreatorController.UserInputWrapper input = buildInput(
      'Error',
      'User',
      'error.user@example.com',
      '00e000000000000AAA'
    );

    Test.startTest();
    List<MassUserCreatorController.UserResultWrapper> results = MassUserCreatorController.createUsers(
      new List<MassUserCreatorController.UserInputWrapper>{ input }
    );
    Test.stopTest();

    System.assertEquals(false, results[0].success);
    System.assertNotEquals(null, results[0].errorMessage);
  }

  @IsTest
  static void testCreateUsersEmptyAndNull() {
    System.assertEquals(0, MassUserCreatorController.createUsers(null).size());
    System.assertEquals(
      0,
      MassUserCreatorController.createUsers(
          new List<MassUserCreatorController.UserInputWrapper>()
        )
        .size()
    );
  }
}
