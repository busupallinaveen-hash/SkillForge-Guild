@IsTest
private class Consultant360ControllerTest {

    // Get an active picklist value.
    private static String getActivePicklistValue(
        Schema.SObjectField fieldToken,
        String preferredValue
    ) {
        for (Schema.PicklistEntry entry :
            fieldToken.getDescribe().getPicklistValues()) {

            if (entry.isActive() &&
                entry.getValue() == preferredValue) {
                return entry.getValue();
            }
        }

        for (Schema.PicklistEntry entry :
            fieldToken.getDescribe().getPicklistValues()) {

            if (entry.isActive()) {
                return entry.getValue();
            }
        }

        return null;
    }

    // Create test data.
    @TestSetup
    static void setupTestData() {

        // Consultant profile.
        Consultant_Profile__c consultant =
            new Consultant_Profile__c(
                Name = 'Test Consultant',
                Employee_ID__c = 'C360001',
                Designation__c = 'Java Developer',
                Email__c = 'c360@example.com',
                Bench_Status__c = 'Partially Allocated',
                Current_Bandwidth_Pct__c = 50,
                Daily_Cost_Rate__c = 5000
            );

        insert consultant;

        // Skill badge.
        Skill_Badge__c skill = new Skill_Badge__c(
            Skill_Name__c = 'Java',
            Proficiency_Level__c = getActivePicklistValue(
                Skill_Badge__c.Proficiency_Level__c,
                null
            ),
            Verified__c = true,
            Expiry_Date__c = Date.today().addDays(90),
            Consultant_Profile__c = consultant.Id
        );

        insert skill;

        // Account.
        Account accountRecord = new Account(
            Name = 'C360 Test Client',
            Industry_Vertical__c = 'Technology'
        );

        insert accountRecord;

        // Client engagement.
        Client_Engagement__c engagement =
            new Client_Engagement__c(
                Project_Code__c = 'C360-001',
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addDays(90),
                Budget__c = 100000,
                Status__c = getActivePicklistValue(
                    Client_Engagement__c.Status__c,
                    'Active'
                ),
                Account__c = accountRecord.Id
            );

        insert engagement;

        // Role requisition.
        Role_Requisition__c requisition =
            new Role_Requisition__c(
                Role_Title__c = 'Java Developer',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'Java',
                Required_Allocation__c = 25,
                Open_Seats__c = 1,
                Priority__c = getActivePicklistValue(
                    Role_Requisition__c.Priority__c,
                    'High'
                ),
                Status__c = 'Open',
                Client_Engagement__c = engagement.Id
            );

        insert requisition;

        // Allocation assignment.
        Allocation_Assignment__c assignment =
            new Allocation_Assignment__c(
                Consultant_Profile__c = consultant.Id,
                Role_Requisition__c = requisition.Id,
                Allocation_Percentage__c = 50,
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addDays(30),
                Billable_Rate__c = 500,
                Assignment_Status__c = 'Proposed'
            );

        insert assignment;
    }

    // Get consultant ID.
    private static Id getConsultantId() {

        return [
            SELECT Id
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'C360001'
            LIMIT 1
        ].Id;
    }

    // Test consultant profile retrieval.
    @IsTest
    static void testGetConsultantDetails() {

        Id consultantId = getConsultantId();

        Test.startTest();

        Consultant_Profile__c result =
            Consultant360Controller.getConsultantDetails(
                consultantId
            );

        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals('Test Consultant', result.Name);
        System.assertEquals('C360001', result.Employee_ID__c);
        System.assertEquals(
            'Java Developer',
            result.Designation__c
        );
        System.assertEquals(
            'Partially Allocated',
            result.Bench_Status__c
        );
    }

    // Test skill retrieval.
    @IsTest
    static void testGetConsultantSkills() {

        Id consultantId = getConsultantId();

        Test.startTest();

        List<Skill_Badge__c> results =
            Consultant360Controller.getConsultantSkills(
                consultantId
            );

        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals('Java', results[0].Skill_Name__c);
        System.assertEquals(true, results[0].Verified__c);
        System.assertEquals(
            consultantId,
            results[0].Consultant_Profile__c
        );
    }

    // Test project assignment retrieval.
    @IsTest
    static void testGetConsultantAssignments() {

        Id consultantId = getConsultantId();

        Test.startTest();

        List<Allocation_Assignment__c> results =
            Consultant360Controller.getConsultantAssignments(
                consultantId
            );

        Test.stopTest();

        System.assertEquals(1, results.size());

        System.assertEquals(
            50,
            results[0].Allocation_Percentage__c
        );

        System.assertEquals(
            'Proposed',
            results[0].Assignment_Status__c
        );

        System.assertNotEquals(
            null,
            results[0].Role_Requisition__r
        );

        System.assertEquals(
            'Java Developer',
            results[0].Role_Requisition__r.Role_Title__c
        );

        System.assertNotEquals(
            null,
            results[0].Role_Requisition__r.Client_Engagement__r
        );
    }

    // Test null ID validation for consultant details.
    @IsTest
    static void testConsultantDetailsNullId() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            Consultant360Controller.getConsultantDetails(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    // Test null ID validation for consultant skills.
    @IsTest
    static void testConsultantSkillsNullId() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            Consultant360Controller.getConsultantSkills(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    // Test null ID validation for consultant assignments.
    @IsTest
    static void testConsultantAssignmentsNullId() {

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            Consultant360Controller.getConsultantAssignments(null);
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    // Test exception handling in consultant details.
    @IsTest
    static void testConsultantDetailsException() {

        Consultant360Controller.forceExceptionForTest = 'DETAILS';

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            Consultant360Controller.getConsultantDetails(
                getConsultantId()
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        Consultant360Controller.forceExceptionForTest = null;

        System.assertEquals(
            true,
            exceptionThrown,
            'Consultant details exception should be handled.'
        );
    }

    // Test exception handling in consultant skills.
    @IsTest
    static void testConsultantSkillsException() {

        Consultant360Controller.forceExceptionForTest = 'SKILLS';

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            Consultant360Controller.getConsultantSkills(
                getConsultantId()
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        Consultant360Controller.forceExceptionForTest = null;

        System.assertEquals(
            true,
            exceptionThrown,
            'Consultant skills exception should be handled.'
        );
    }

    // Test exception handling in consultant assignments.
    @IsTest
    static void testConsultantAssignmentsException() {

        Consultant360Controller.forceExceptionForTest = 'ASSIGNMENTS';

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            Consultant360Controller.getConsultantAssignments(
                getConsultantId()
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        Consultant360Controller.forceExceptionForTest = null;

        System.assertEquals(
            true,
            exceptionThrown,
            'Consultant assignments exception should be handled.'
        );
    }
}