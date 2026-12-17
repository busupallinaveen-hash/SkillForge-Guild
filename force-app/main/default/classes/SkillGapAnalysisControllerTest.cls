@IsTest
private class SkillGapAnalysisControllerTest {

    // Returns an active picklist value.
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

    // Common test data.
    @TestSetup
    static void createTestData() {

        Account accountRecord = new Account(
            Name = 'Skill Gap Test Client',
            Industry_Vertical__c = 'Technology'
        );
        insert accountRecord;

        Client_Engagement__c engagement =
            new Client_Engagement__c(
                Name = 'Skill Gap Test Engagement',
                Project_Code__c = 'GAP-TEST-001',
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addDays(90),
                Budget__c = 500000,
                Status__c = getActivePicklistValue(
                    Client_Engagement__c.Status__c
                ),
                Account__c = accountRecord.Id
            );
        insert engagement;

        Consultant_Profile__c consultant =
            new Consultant_Profile__c(
                Name = 'Skill Gap Consultant',
                Employee_ID__c = 'GAP001',
                Designation__c = 'Java Developer',
                Email__c = 'gap001@test.com',
                Bench_Status__c = 'Available',
                Current_Bandwidth_Pct__c = 100
            );
        insert consultant;

        Role_Requisition__c requisition =
            new Role_Requisition__c(
                Role_Title__c = 'Java Developer',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'Python',
                Required_Allocation__c = 25,
                Open_Seats__c = 2,
                Priority__c = getActivePicklistValue(
                    Role_Requisition__c.Priority__c
                ),
                Status__c = 'Open',
                Client_Engagement__c = engagement.Id
            );
        insert requisition;

        insert new List<Skill_Badge__c>{

            new Skill_Badge__c(
                Consultant_Profile__c = consultant.Id,
                Skill_Name__c = 'Java',
                Verified__c = true,
                Expiry_Date__c = Date.today().addMonths(6)
            ),

            new Skill_Badge__c(
                Consultant_Profile__c = consultant.Id,
                Skill_Name__c = 'Python',
                Verified__c = true,
                Expiry_Date__c = Date.today().addDays(-10)
            ),

            new Skill_Badge__c(
                Consultant_Profile__c = consultant.Id,
                Skill_Name__c = 'Salesforce PD1',
                Verified__c = false,
                Expiry_Date__c = Date.today().addMonths(6)
            )
        };
    }

    // Test 1: Main skill gap analysis.
    @IsTest
    static void testSkillGapAnalysis() {

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(1, result.consultantsAnalyzed);
        System.assertEquals(1, result.rows.size());

        System.assertEquals(1, result.totalSkillGaps);
        System.assertEquals(1, result.verifiedSkillCount);
        System.assertEquals(1, result.expiredCertificationCount);
    }

    // Test 2: Verified and missing skills.
    @IsTest
    static void testVerifiedAndMissingSkills() {

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        SkillGapAnalysisController.SkillGapRow row =
            result.rows[0];

        System.assertEquals('Java, Python', row.requiredSkills);
        System.assertEquals('Java', row.verifiedSkills);
        System.assertEquals('Python', row.missingSkills);

        System.assertEquals(2, row.requiredSkillCount);
        System.assertEquals(1, row.verifiedSkillCount);
        System.assertEquals(1, row.missingSkillCount);

        System.assertEquals(
            'Recommended training: Python',
            row.recommendedTraining
        );
    }

    // Test 3: Expired and unverified badges.
    @IsTest
    static void testExpiredAndUnverifiedBadges() {

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        SkillGapAnalysisController.SkillGapRow row =
            result.rows[0];

        System.assertEquals(1, row.expiredBadgeCount);
        System.assertEquals(1, row.unverifiedBadgeCount);

        System.assertEquals(1, result.expiredCertificationCount);
    }

    // Test 4: Consultant details.
    @IsTest
    static void testConsultantDetails() {

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        SkillGapAnalysisController.SkillGapRow row =
            result.rows[0];

        System.assertNotEquals(null, row.consultantId);
        System.assertEquals(
            'Skill Gap Consultant',
            row.consultantName
        );
        System.assertEquals('GAP001', row.employeeId);
        System.assertEquals('Java Developer', row.designation);

        System.assertEquals(100, row.bandwidth);
        System.assertNotEquals(null, row.requisitionId);
        System.assertEquals('Java Developer', row.roleTitle);
    }

    // Test 5: No open requisitions.
    @IsTest
    static void testNoOpenRequisitions() {

        Role_Requisition__c req = [
            SELECT Id, Status__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            LIMIT 1
        ];

        req.Status__c = 'Closed';
        update req;

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        System.assertEquals(0, result.rows.size());
        System.assertEquals(0, result.consultantsAnalyzed);
        System.assertEquals(0, result.totalSkillGaps);
    }

    // Test 6: No consultants.
    @IsTest
    static void testNoConsultants() {

        delete [
            SELECT Id
            FROM Consultant_Profile__c
        ];

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        System.assertEquals(0, result.consultantsAnalyzed);
        System.assertEquals(0, result.rows.size());
        System.assertEquals(0, result.verifiedSkillCount);
        System.assertEquals(0, result.expiredCertificationCount);
    }

    // Test 7: Consultant without badges.
    @IsTest
    static void testConsultantWithoutBadges() {

        delete [
            SELECT Id
            FROM Skill_Badge__c
        ];

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        System.assertEquals(1, result.rows.size());

        SkillGapAnalysisController.SkillGapRow row =
            result.rows[0];

        System.assertEquals('None', row.verifiedSkills);
        System.assertEquals('Java, Python', row.missingSkills);
        System.assertEquals(0, row.verifiedSkillCount);
        System.assertEquals(2, row.missingSkillCount);
        System.assertEquals(0, row.expiredBadgeCount);
        System.assertEquals(0, row.unverifiedBadgeCount);
    }

    // Test 8: Badge without expiry date.
    @IsTest
    static void testBadgeWithoutExpiryDate() {

        delete [
            SELECT Id
            FROM Skill_Badge__c
        ];

        Consultant_Profile__c consultant = [
            SELECT Id
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'GAP001'
            LIMIT 1
        ];

        insert new Skill_Badge__c(
            Consultant_Profile__c = consultant.Id,
            Skill_Name__c = 'Java',
            Verified__c = true,
            Expiry_Date__c = null
        );

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        System.assertEquals(1, result.verifiedSkillCount);
        System.assertEquals(0, result.expiredCertificationCount);

        System.assertEquals(
            'Java',
            result.rows[0].verifiedSkills
        );
    }

    // Test 9: Badge with blank skill name.
    @IsTest
    static void testBlankSkillName() {

        delete [
            SELECT Id
            FROM Skill_Badge__c
        ];

        Consultant_Profile__c consultant = [
            SELECT Id
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'GAP001'
            LIMIT 1
        ];

        insert new Skill_Badge__c(
            Consultant_Profile__c = consultant.Id,
            Skill_Name__c = '   ',
            Verified__c = true,
            Expiry_Date__c = Date.today().addMonths(6)
        );

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        System.assertEquals(0, result.verifiedSkillCount);
        System.assertEquals('None', result.rows[0].verifiedSkills);
    }

    // Test 10: All required skills verified.
    @IsTest
    static void testAllRequiredSkillsVerified() {

        Consultant_Profile__c consultant = [
            SELECT Id
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'GAP001'
            LIMIT 1
        ];

        insert new Skill_Badge__c(
            Consultant_Profile__c = consultant.Id,
            Skill_Name__c = 'Python',
            Verified__c = true,
            Expiry_Date__c = Date.today().addMonths(6)
        );

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        SkillGapAnalysisController.SkillGapRow row =
            result.rows[0];

        System.assertEquals(0, row.missingSkillCount);
        System.assertEquals('None', row.missingSkills);

        System.assertEquals(
            'No additional training identified',
            row.recommendedTraining
        );

        System.assertEquals(2, row.verifiedSkillCount);
    }

    // Test 11: Duplicate primary and secondary skills.
    @IsTest
    static void testDuplicateRequiredSkills() {

        Role_Requisition__c req = [
            SELECT Id, Primary_Skill__c, Secondary_Skill__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            LIMIT 1
        ];

        req.Primary_Skill__c = 'Java';
        req.Secondary_Skill__c = 'Java';
        update req;

        Test.startTest();

        SkillGapAnalysisController.DashboardData result =
            SkillGapAnalysisController.getSkillGapAnalysis();

        Test.stopTest();

        SkillGapAnalysisController.SkillGapRow row =
            result.rows[0];

        System.assertEquals(1, row.requiredSkillCount);
        System.assertEquals('Java', row.requiredSkills);
        System.assertEquals('Java', row.verifiedSkills);
        System.assertEquals(0, row.missingSkillCount);
    }
}