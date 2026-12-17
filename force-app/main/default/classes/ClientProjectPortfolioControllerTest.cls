@IsTest
private class ClientProjectPortfolioControllerTest {

    @TestSetup
    static void setupTestData() {

        // Create test Account
        Account acc = new Account(
            Name = 'SkillForge Portfolio Client',
            Industry_Vertical__c = 'Technology'
        );
        insert acc;

        // Create first Client Engagement
        Client_Engagement__c project1 =
            new Client_Engagement__c(
                Account__c = acc.Id,
                Project_Code__c = 'PORT-001',
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addMonths(6),
                Budget__c = 500000,
                Status__c =
                    getActivePicklistValue(
                        Client_Engagement__c.Status__c
                    )
            );

        // Create second Client Engagement
        Client_Engagement__c project2 =
            new Client_Engagement__c(
                Account__c = acc.Id,
                Project_Code__c = 'PORT-002',
                Start_Date__c = Date.today().addDays(10),
                End_Date__c = Date.today().addMonths(12),
                Budget__c = 750000,
                Status__c =
                    getActivePicklistValue(
                        Client_Engagement__c.Status__c
                    )
            );

        insert new List<Client_Engagement__c>{
            project1, project2
        };
    }

    // Get active picklist value
    private static String getActivePicklistValue(
        Schema.SObjectField fieldToken
    ) {
        for (Schema.PicklistEntry entry :
            fieldToken.getDescribe().getPicklistValues()) {

            if (entry.isActive()) {
                return entry.getValue();
            }
        }

        return null;
    }

    // 1. Test project retrieval
    @IsTest
    static void testGetProjects() {

        Test.startTest();

        List<Client_Engagement__c> projects =
            ClientProjectPortfolioController.getProjects();

        Test.stopTest();

        System.assertEquals(
            2,
            projects.size(),
            'Two projects should be returned.'
        );
    }

    // 2. Test project field values
    @IsTest
    static void testProjectDetails() {

        Test.startTest();

        List<Client_Engagement__c> projects =
            ClientProjectPortfolioController.getProjects();

        Test.stopTest();

        Map<String, Client_Engagement__c> projectsByCode =
            new Map<String, Client_Engagement__c>();

        for (Client_Engagement__c project : projects) {
            projectsByCode.put(
                project.Project_Code__c,
                project
            );
        }

        Client_Engagement__c project1 =
            projectsByCode.get('PORT-001');

        System.assertNotEquals(
            null,
            project1,
            'First project should exist.'
        );

        System.assertEquals(
            500000,
            project1.Budget__c
        );

        System.assertEquals(
            Date.today(),
            project1.Start_Date__c
        );

        System.assertEquals(
            Date.today().addMonths(6),
            project1.End_Date__c
        );
    }

    // 3. Test Account relationship
    @IsTest
    static void testAccountRelationship() {

        Test.startTest();

        List<Client_Engagement__c> projects =
            ClientProjectPortfolioController.getProjects();

        Test.stopTest();

        for (Client_Engagement__c project : projects) {

            System.assertNotEquals(
                null,
                project.Account__c,
                'Project should have an Account.'
            );

            System.assertEquals(
                'SkillForge Portfolio Client',
                project.Account__r.Name,
                'Related Account name should be returned.'
            );
        }
    }

    // 4. Test project status and budget
    @IsTest
    static void testProjectStatusAndBudget() {

        Test.startTest();

        List<Client_Engagement__c> projects =
            ClientProjectPortfolioController.getProjects();

        Test.stopTest();

        Decimal totalBudget = 0;

        for (Client_Engagement__c project : projects) {

            System.assertNotEquals(
                null,
                project.Status__c
            );

            if (project.Budget__c != null) {
                totalBudget += project.Budget__c;
            }
        }

        System.assertEquals(
            1250000,
            totalBudget,
            'Combined project budget should be 1,250,000.'
        );
    }

    // 5. Test empty project results
    @IsTest
    static void testNoProjects() {

        delete [
            SELECT Id
            FROM Client_Engagement__c
        ];

        Test.startTest();

        List<Client_Engagement__c> projects =
            ClientProjectPortfolioController.getProjects();

        Test.stopTest();

        System.assertEquals(
            0,
            projects.size(),
            'No projects should be returned.'
        );
    }
}