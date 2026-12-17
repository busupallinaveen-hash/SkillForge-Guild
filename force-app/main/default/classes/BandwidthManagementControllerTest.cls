@IsTest
private class BandwidthManagementControllerTest {

    // Get active picklist value.
    private static String getActivePicklistValue(
        Schema.SObjectField fieldToken
    ) {
        for (Schema.PicklistEntry entry :
            fieldToken.getDescribe().getPicklistValues()
        ) {
            if (entry.isActive()) {
                return entry.getValue();
            }
        }
        return null;
    }

    // Create test data.
    @TestSetup
    static void setupTestData() {

        Account acc = new Account(
            Name = 'Bandwidth Test Account',
            Industry_Vertical__c = 'Technology'
        );
        insert acc;

        Client_Engagement__c engagement =
            new Client_Engagement__c(
                Account__c = acc.Id,
                Project_Code__c = 'BW-TEST-001',
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addMonths(6),
                Budget__c = 500000,
                Status__c = getActivePicklistValue(
                    Client_Engagement__c.Status__c
                )
            );
        insert engagement;

        List<Consultant_Profile__c> consultants =
            new List<Consultant_Profile__c>();

        consultants.add(new Consultant_Profile__c(
            Name = 'Bandwidth Consultant One',
            Employee_ID__c = 'BW001',
            Designation__c = 'Java Developer',
            Email__c = 'bw001@test.com',
            Bench_Status__c = 'Available',
            Current_Bandwidth_Pct__c = 100
        ));

        consultants.add(new Consultant_Profile__c(
            Name = 'Bandwidth Consultant Two',
            Employee_ID__c = 'BW002',
            Designation__c = 'Python Developer',
            Email__c = 'bw002@test.com',
            Bench_Status__c = 'Available',
            Current_Bandwidth_Pct__c = 100
        ));

        consultants.add(new Consultant_Profile__c(
            Name = 'Bandwidth Consultant Three',
            Employee_ID__c = 'BW003',
            Designation__c = 'Salesforce Developer',
            Email__c = 'bw003@test.com',
            Bench_Status__c = 'Partially Allocated',
            Current_Bandwidth_Pct__c = 100
        ));

        consultants.add(new Consultant_Profile__c(
            Name = 'Bandwidth Consultant Four',
            Employee_ID__c = 'BW004',
            Designation__c = 'AWS Developer',
            Email__c = 'bw004@test.com',
            Bench_Status__c = 'Notice Period',
            Current_Bandwidth_Pct__c = 75
        ));

        insert consultants;

        Role_Requisition__c requisition =
            new Role_Requisition__c(
                Role_Title__c = 'Java Developer',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'Python',
                Required_Allocation__c = 25,
                Open_Seats__c = 4,
                Priority__c = getActivePicklistValue(
                    Role_Requisition__c.Priority__c
                ),
                Status__c = 'Open',
                Client_Engagement__c = engagement.Id
            );
        insert requisition;

        Date startDate = Date.today().addDays(5);
        Date endDate = Date.today().addDays(30);

        List<Allocation_Assignment__c> assignments =
            new List<Allocation_Assignment__c>();

        // Consultant 1: Approved 30%.
        assignments.add(new Allocation_Assignment__c(
            Consultant_Profile__c = consultants[0].Id,
            Role_Requisition__c = requisition.Id,
            Allocation_Percentage__c = 30,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Billable_Rate__c = 500,
            Assignment_Status__c = 'Approved'
        ));

        // Consultant 1: Active 20%.
        assignments.add(new Allocation_Assignment__c(
            Consultant_Profile__c = consultants[0].Id,
            Role_Requisition__c = requisition.Id,
            Allocation_Percentage__c = 20,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Billable_Rate__c = 500,
            Assignment_Status__c = 'Active'
        ));

        // Consultant 1: Proposed 40%.
        assignments.add(new Allocation_Assignment__c(
            Consultant_Profile__c = consultants[0].Id,
            Role_Requisition__c = requisition.Id,
            Allocation_Percentage__c = 40,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Billable_Rate__c = 500,
            Assignment_Status__c = 'Proposed'
        ));

        // Consultant 3: Approved 80%.
        assignments.add(new Allocation_Assignment__c(
            Consultant_Profile__c = consultants[2].Id,
            Role_Requisition__c = requisition.Id,
            Allocation_Percentage__c = 80,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Billable_Rate__c = 600,
            Assignment_Status__c = 'Approved'
        ));

        // Consultant 3: Active 50%.
        assignments.add(new Allocation_Assignment__c(
            Consultant_Profile__c = consultants[2].Id,
            Role_Requisition__c = requisition.Id,
            Allocation_Percentage__c = 50,
            Start_Date__c = startDate,
            End_Date__c = endDate,
            Billable_Rate__c = 600,
            Assignment_Status__c = 'Active'
        ));

        insert assignments;
    }

    // Find summary by employee ID.
    private static BandwidthManagementController.BandwidthSummary
        getSummaryByEmployeeId(
            List<BandwidthManagementController.BandwidthSummary> rows,
            String employeeId
        ) {

        for (BandwidthManagementController.BandwidthSummary row : rows) {
            if (row.employeeId == employeeId) {
                return row;
            }
        }

        return null;
    }

    // 1. Test summary retrieval.
    @IsTest
    static void testGetBandwidthSummary() {

        Test.startTest();

        List<BandwidthManagementController.BandwidthSummary> results =
            BandwidthManagementController.getBandwidthSummary();

        Test.stopTest();

        System.assertEquals(4, results.size());
        System.assertNotEquals(
            null,
            getSummaryByEmployeeId(results, 'BW001')
        );
        System.assertNotEquals(
            null,
            getSummaryByEmployeeId(results, 'BW002')
        );
    }

    // 2. Test approved and active allocation calculation.
    @IsTest
    static void testAllocatedBandwidthCalculation() {

        List<BandwidthManagementController.BandwidthSummary> results =
            BandwidthManagementController.getBandwidthSummary();

        BandwidthManagementController.BandwidthSummary row =
            getSummaryByEmployeeId(results, 'BW001');

        System.assertNotEquals(null, row);
        System.assertEquals(50, row.allocatedBandwidth);
        System.assertEquals(50, row.availableBandwidth);
        System.assertEquals(2, row.activeAssignments);
    }

    // 3. Test allocation cap at 100%.
    @IsTest
    static void testBandwidthCapAt100() {

        List<BandwidthManagementController.BandwidthSummary> results =
            BandwidthManagementController.getBandwidthSummary();

        BandwidthManagementController.BandwidthSummary row =
            getSummaryByEmployeeId(results, 'BW003');

        System.assertNotEquals(null, row);
        System.assertEquals(100, row.allocatedBandwidth);
        System.assertEquals(0, row.availableBandwidth);
        System.assertEquals(2, row.activeAssignments);
    }

    // 4. Test bandwidth refresh.
    @IsTest
    static void testRefreshBandwidth() {

        Test.startTest();
        BandwidthManagementController.refreshBandwidth();
        Test.stopTest();

        Map<String, Consultant_Profile__c> consultants =
            new Map<String, Consultant_Profile__c>();

        for (Consultant_Profile__c consultant : [
            SELECT Employee_ID__c,
                   Current_Bandwidth_Pct__c,
                   Bench_Status__c
            FROM Consultant_Profile__c
        ]) {
            consultants.put(consultant.Employee_ID__c, consultant);
        }

        System.assertEquals(
            50,
            consultants.get('BW001').Current_Bandwidth_Pct__c
        );
        System.assertEquals(
            'Partially Allocated',
            consultants.get('BW001').Bench_Status__c
        );

        System.assertEquals(
            100,
            consultants.get('BW002').Current_Bandwidth_Pct__c
        );
        System.assertEquals(
            'Available',
            consultants.get('BW002').Bench_Status__c
        );

        System.assertEquals(
            0,
            consultants.get('BW003').Current_Bandwidth_Pct__c
        );
        System.assertEquals(
            'Allocated',
            consultants.get('BW003').Bench_Status__c
        );
    }

    // 5. Test Notice Period preservation.
    @IsTest
    static void testNoticePeriodPreservation() {

        Consultant_Profile__c beforeRefresh = [
            SELECT Id, Bench_Status__c,
                   Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'BW004'
            LIMIT 1
        ];

        Test.startTest();
        BandwidthManagementController.refreshBandwidth();
        Test.stopTest();

        Consultant_Profile__c afterRefresh = [
            SELECT Id, Bench_Status__c,
                   Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            WHERE Id = :beforeRefresh.Id
        ];

        System.assertEquals(
            'Notice Period',
            afterRefresh.Bench_Status__c
        );
        System.assertEquals(
            beforeRefresh.Current_Bandwidth_Pct__c,
            afterRefresh.Current_Bandwidth_Pct__c
        );
    }

    // 6. Test empty summary.
    @IsTest
    static void testNoConsultants() {

        delete [SELECT Id FROM Consultant_Profile__c];

        Test.startTest();

        List<BandwidthManagementController.BandwidthSummary> results =
            BandwidthManagementController.getBandwidthSummary();

        Test.stopTest();

        System.assertEquals(0, results.size());
    }

    // 7. Test null allocation percentage.
    @IsTest
    static void testNullAllocationPercentage() {

        Consultant_Profile__c consultant = [
            SELECT Id
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'BW002'
            LIMIT 1
        ];

        Role_Requisition__c requisition = [
            SELECT Id
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            LIMIT 1
        ];

        insert new Allocation_Assignment__c(
            Consultant_Profile__c = consultant.Id,
            Role_Requisition__c = requisition.Id,
            Allocation_Percentage__c = null,
            Start_Date__c = Date.today(),
            End_Date__c = Date.today().addDays(30),
            Billable_Rate__c = 500,
            Assignment_Status__c = 'Approved'
        );

        Test.startTest();

        List<BandwidthManagementController.BandwidthSummary> results =
            BandwidthManagementController.getBandwidthSummary();

        BandwidthManagementController.BandwidthSummary row =
            getSummaryByEmployeeId(results, 'BW002');

        System.assertNotEquals(null, row);
        System.assertEquals(0, row.allocatedBandwidth);
        System.assertEquals(100, row.availableBandwidth);
        System.assertEquals(1, row.activeAssignments);

        BandwidthManagementController.refreshBandwidth();

        Test.stopTest();

        Consultant_Profile__c refreshed = [
            SELECT Current_Bandwidth_Pct__c, Bench_Status__c
            FROM Consultant_Profile__c
            WHERE Id = :consultant.Id
        ];

        System.assertEquals(100, refreshed.Current_Bandwidth_Pct__c);
        System.assertEquals('Available', refreshed.Bench_Status__c);
    }

    // 8. Test refresh with no consultants.
    @IsTest
    static void testRefreshWithNoConsultants() {

        delete [SELECT Id FROM Consultant_Profile__c];

        Test.startTest();
        BandwidthManagementController.refreshBandwidth();
        Test.stopTest();

        System.assertEquals(
            0,
            [SELECT COUNT() FROM Consultant_Profile__c]
        );
    }

    // 9. Test DML exception.
    @IsTest
    static void testDmlExceptionHandling() {

        BandwidthManagementController.simulateDmlFailure = true;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            BandwidthManagementController.refreshBandwidth();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        BandwidthManagementController.simulateDmlFailure = false;

        System.assert(
            exceptionThrown,
            'DML exception should be handled.'
        );
    }

    // 10. Test handled exception.
    @IsTest
    static void testAuraHandledExceptionHandling() {

        BandwidthManagementController.simulateHandledFailure = true;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            BandwidthManagementController.refreshBandwidth();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        BandwidthManagementController.simulateHandledFailure = false;

        System.assert(
            exceptionThrown,
            'Handled exception should be rethrown.'
        );
    }

    // 11. Test unexpected exception.
    @IsTest
    static void testUnexpectedExceptionHandling() {

        BandwidthManagementController.simulateUnexpectedFailure = true;

        Boolean exceptionThrown = false;

        Test.startTest();

        try {
            BandwidthManagementController.refreshBandwidth();
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        }

        Test.stopTest();

        BandwidthManagementController.simulateUnexpectedFailure = false;

        System.assert(
            exceptionThrown,
            'Unexpected exception should be converted.'
        );
    }
}