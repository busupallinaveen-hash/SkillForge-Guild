@IsTest
private class StrategicAnalyticsControllerTest {

    @TestSetup
    static void setupTestData() {

        // 1. Create Account
        Account acc = new Account(
            Name = 'Analytics Test Account',
            Industry_Vertical__c = 'Technology'
        );
        insert acc;

        // 2. Create Client Engagement
        Client_Engagement__c project =
            new Client_Engagement__c(
                Account__c = acc.Id,
                Project_Code__c = 'ANALYTICS-001',
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addMonths(6),
                Budget__c = 1250000,
                Status__c = getProjectStatus()
            );

        insert project;

        // 3. Create consultants with different bandwidths

        Consultant_Profile__c consultant1 =
            new Consultant_Profile__c(
                Name = 'Analytics Consultant One',
                Employee_ID__c = 'AN001',
                Designation__c = 'Java Developer',
                Email__c = 'an001@test.com',
                Bench_Status__c = 'Partially Allocated',
                Current_Bandwidth_Pct__c = 50,
                Daily_Cost_Rate__c = 1000
            );

        Consultant_Profile__c consultant2 =
            new Consultant_Profile__c(
                Name = 'Analytics Consultant Two',
                Employee_ID__c = 'AN002',
                Designation__c = 'Python Developer',
                Email__c = 'an002@test.com',
                Bench_Status__c = 'Available',
                Current_Bandwidth_Pct__c = 100,
                Daily_Cost_Rate__c = 2000
            );

        Consultant_Profile__c consultant3 =
            new Consultant_Profile__c(
                Name = 'Analytics Consultant Three',
                Employee_ID__c = 'AN003',
                Designation__c = 'Salesforce Developer',
                Email__c = 'an003@test.com',
                Bench_Status__c = 'Allocated',
                Current_Bandwidth_Pct__c = 0,
                Daily_Cost_Rate__c = 3000
            );

        Consultant_Profile__c consultant4 =
            new Consultant_Profile__c(
                Name = 'Analytics Consultant Four',
                Employee_ID__c = 'AN004',
                Designation__c = 'AWS Developer',
                Email__c = 'an004@test.com',
                Bench_Status__c = 'Notice Period',
                Current_Bandwidth_Pct__c = 75,
                Daily_Cost_Rate__c = 4000
            );

        insert new List<Consultant_Profile__c>{
            consultant1,
            consultant2,
            consultant3,
            consultant4
        };

        // 4. Create Role Requisition
        Role_Requisition__c requisition =
            new Role_Requisition__c(
                Role_Title__c = 'Analytics Developer',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'Python',
                Required_Allocation__c = 25,
                Open_Seats__c = 4,
                Priority__c =
                    getActivePicklistValue(
                        Role_Requisition__c.Priority__c
                    ),
                Status__c = 'Open',
                Client_Engagement__c = project.Id
            );

        insert requisition;

        // 5. Create allocation assignments
        Date startDate = Date.today().addDays(5);
        Date endDate = Date.today().addDays(30);

        List<Allocation_Assignment__c> assignments =
            new List<Allocation_Assignment__c>();

        assignments.add(createAssignment(
            consultant1.Id, requisition.Id,
            50, 'Proposed', startDate, endDate
        ));

        assignments.add(createAssignment(
            consultant2.Id, requisition.Id,
            25, 'Approved', startDate, endDate
        ));

        assignments.add(createAssignment(
            consultant3.Id, requisition.Id,
            100, 'Active', startDate, endDate
        ));

        assignments.add(createAssignment(
            consultant4.Id, requisition.Id,
            25, 'Rejected', startDate, endDate
        ));

        assignments.add(createAssignment(
            consultant1.Id, requisition.Id,
            20, 'Rolled Off', startDate, endDate
        ));

        insert assignments;

        // 6. Create skill badges
        List<Skill_Badge__c> badges =
            new List<Skill_Badge__c>();

        // Current verified Java badge
        badges.add(new Skill_Badge__c(
            Consultant_Profile__c = consultant1.Id,
            Skill_Name__c = 'Java',
            Proficiency_Level__c =
                getActivePicklistValue(
                    Skill_Badge__c.Proficiency_Level__c
                ),
            Verified__c = true,
            Expiry_Date__c = Date.today().addMonths(6)
        ));

        // Expired verified Python badge
        badges.add(new Skill_Badge__c(
            Consultant_Profile__c = consultant2.Id,
            Skill_Name__c = 'Python',
            Proficiency_Level__c =
                getActivePicklistValue(
                    Skill_Badge__c.Proficiency_Level__c
                ),
            Verified__c = true,
            Expiry_Date__c = Date.today().addDays(-10)
        ));

        // Current unverified SQL badge
        badges.add(new Skill_Badge__c(
            Consultant_Profile__c = consultant3.Id,
            Skill_Name__c = 'SQL',
            Proficiency_Level__c =
                getActivePicklistValue(
                    Skill_Badge__c.Proficiency_Level__c
                ),
            Verified__c = false,
            Expiry_Date__c = Date.today().addMonths(6)
        ));

        insert badges;
    }

    // Return an active picklist value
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

    // Use Active project status if available
    private static String getProjectStatus() {

        for (Schema.PicklistEntry entry :
            Client_Engagement__c.Status__c
                .getDescribe().getPicklistValues()) {

            if (entry.isActive() &&
                entry.getValue() == 'Active') {
                return 'Active';
            }
        }

        return getActivePicklistValue(
            Client_Engagement__c.Status__c
        );
    }

    // Create allocation assignment
    private static Allocation_Assignment__c createAssignment(
        Id consultantId,
        Id requisitionId,
        Decimal percentage,
        String status,
        Date startDate,
        Date endDate
    ) {
        return new Allocation_Assignment__c(
            Consultant_Profile__c = consultantId,
            Role_Requisition__c = requisitionId,
            Allocation_Percentage__c = percentage,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Billable_Rate__c = 500,
            Assignment_Status__c = status
        );
    }

    // 1. Test consultant workforce metrics
    @IsTest
    static void testConsultantMetrics() {

        Test.startTest();

        StrategicAnalyticsController.AnalyticsData result =
            StrategicAnalyticsController.getAnalytics();

        Test.stopTest();

        System.assertEquals(4, result.totalConsultants);
        System.assertEquals(1, result.availableConsultants);
        System.assertEquals(1, result.partiallyAllocated);
        System.assertEquals(1, result.fullyAllocated);
        System.assertEquals(1, result.noticePeriod);

        // Utilization:
        // Consultant 1 = 50%
        // Consultant 2 = 0%
        // Consultant 3 = 100%
        // Consultant 4 = 25%
        // Average = 43.75%
        System.assertEquals(
            43.75,
            result.averageUtilization
        );

        // Bench cost:
        // 1000*50/100 + 2000*100/100
        // + 3000*0/100 + 4000*75/100 = 5500
        System.assertEquals(
            5500,
            result.estimatedDailyBenchCost
        );
    }

    // 2. Test assignment status metrics
    @IsTest
    static void testAssignmentMetrics() {

        StrategicAnalyticsController.AnalyticsData result =
            StrategicAnalyticsController.getAnalytics();

        System.assertEquals(5, result.totalAssignments);
        System.assertEquals(1, result.proposedAssignments);
        System.assertEquals(1, result.approvedAssignments);
        System.assertEquals(1, result.activeAssignments);
        System.assertEquals(1, result.rejectedAssignments);
        System.assertEquals(1, result.rolledOffAssignments);
    }

    // 3. Test project metrics
    @IsTest
    static void testProjectMetrics() {

        StrategicAnalyticsController.AnalyticsData result =
            StrategicAnalyticsController.getAnalytics();

        System.assertEquals(1, result.totalProjects);

        System.assertEquals(
            1250000,
            result.totalProjectBudget
        );

        // Active project count depends on whether
        // Active is an available project status value.
        Boolean activeStatusAvailable = false;

        for (Schema.PicklistEntry entry :
            Client_Engagement__c.Status__c
                .getDescribe().getPicklistValues()) {

            if (entry.isActive() &&
                entry.getValue() == 'Active') {
                activeStatusAvailable = true;
            }
        }

        System.assertEquals(
            activeStatusAvailable ? 1 : 0,
            result.activeProjects
        );
    }

    // 4. Test skill badge metrics
    @IsTest
    static void testSkillBadgeMetrics() {

        StrategicAnalyticsController.AnalyticsData result =
            StrategicAnalyticsController.getAnalytics();

        System.assertEquals(
            3,
            result.totalSkillBadges
        );

        System.assertEquals(
            2,
            result.verifiedSkills
        );

        System.assertEquals(
            1,
            result.expiredCertifications
        );
    }

    // 5. Test overall analytics data
    @IsTest
    static void testOverallAnalytics() {

        Test.startTest();

        StrategicAnalyticsController.AnalyticsData result =
            StrategicAnalyticsController.getAnalytics();

        Test.stopTest();

        System.assertNotEquals(null, result);

        System.assertEquals(4, result.totalConsultants);
        System.assertEquals(5, result.totalAssignments);
        System.assertEquals(1, result.totalProjects);
        System.assertEquals(3, result.totalSkillBadges);
    }
}