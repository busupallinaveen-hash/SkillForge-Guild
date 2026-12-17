@IsTest
private class AllocationManagementControllerTest {

    // Get active picklist value.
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

    // Create test data.
    @TestSetup
    static void setupTestData() {

        Account acc = new Account(
            Name = 'SkillForge Test Account',
            Industry_Vertical__c = 'Technology'
        );
        insert acc;

        Client_Engagement__c engagement =
            new Client_Engagement__c(
                Account__c = acc.Id,
                Project_Code__c = 'SF-TEST-001',
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addMonths(6),
                Budget__c = 500000,
                Status__c = getActivePicklistValue(
                    Client_Engagement__c.Status__c
                )
            );

        insert engagement;

        Consultant_Profile__c consultant1 =
            new Consultant_Profile__c(
                Name = 'Test Consultant One',
                Employee_ID__c = 'SF001',
                Designation__c = 'Java Developer',
                Email__c = 'sf001@test.com',
                Bench_Status__c = 'Available',
                Current_Bandwidth_Pct__c = 100
            );

        Consultant_Profile__c consultant2 =
            new Consultant_Profile__c(
                Name = 'Test Consultant Two',
                Employee_ID__c = 'SF002',
                Designation__c = 'Salesforce Developer',
                Email__c = 'sf002@test.com',
                Bench_Status__c = 'Partially Allocated',
                Current_Bandwidth_Pct__c = 20
            );

        insert new List<Consultant_Profile__c>{
            consultant1,
            consultant2
        };

        Role_Requisition__c requisition =
            new Role_Requisition__c(
                Role_Title__c = 'Java Developer',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'Java',
                Required_Allocation__c = 25,
                Open_Seats__c = 2,
                Priority__c = getActivePicklistValue(
                    Role_Requisition__c.Priority__c
                ),
                Status__c = 'Open',
                Client_Engagement__c = engagement.Id
            );

        insert requisition;
    }

    // Get consultant.
    private static Consultant_Profile__c getConsultant(
        String employeeId
    ) {
        return [
            SELECT Id, Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = :employeeId
            LIMIT 1
        ];
    }

    // Get open requisition.
    private static Role_Requisition__c getRequisition() {
        return [
            SELECT Id, Status__c, Open_Seats__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            LIMIT 1
        ];
    }

    // Verify expected exception.
    private static void assertAllocationFails(
        Id consultantId,
        Id requisitionId,
        Decimal percentage,
        Date startDate,
        Date endDate,
        Decimal rate,
        String expectedMessage
    ) {
        Boolean exceptionThrown = false;

        try {
            AllocationManagementController.createAllocation(
                consultantId,
                requisitionId,
                percentage,
                startDate,
                endDate,
                rate
            );
        } catch (AuraHandledException e) {
            exceptionThrown = true;
        } catch (Exception e) {
            System.assert(
                false,
                'Unexpected exception type: ' +
                e.getTypeName() + ' - ' + e.getMessage()
            );
        }

        System.assert(
            exceptionThrown,
            'Expected AuraHandledException: ' + expectedMessage
        );
    }

    // 1. Successful allocation creation.
    @IsTest
    static void testSuccessfulAllocationCreation() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Date startDate = Date.today().addDays(5);
        Date endDate = Date.today().addDays(30);

        Test.startTest();

        String result =
            AllocationManagementController.createAllocation(
                consultant.Id,
                requisition.Id,
                25,
                startDate,
                endDate,
                500
            );

        Test.stopTest();

        System.assert(result.contains('successfully'));

        Allocation_Assignment__c assignment = [
            SELECT Id, Consultant_Profile__c,
                   Role_Requisition__c,
                   Allocation_Percentage__c,
                   Start_Date__c, End_Date__c,
                   Billable_Rate__c,
                   Assignment_Status__c
            FROM Allocation_Assignment__c
            WHERE Consultant_Profile__c = :consultant.Id
            LIMIT 1
        ];

        System.assertEquals(25, assignment.Allocation_Percentage__c);
        System.assertEquals(500, assignment.Billable_Rate__c);
        System.assertEquals('Proposed', assignment.Assignment_Status__c);
        System.assertEquals(requisition.Id, assignment.Role_Requisition__c);
    }

    // 2. Invalid allocation percentage: zero.
    @IsTest
    static void testInvalidAllocationPercentage() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            0,
            Date.today(),
            Date.today().addDays(10),
            500,
            'Allocation must be between 1 and 100 percent.'
        );

        Test.stopTest();
    }

    // 3. Invalid allocation percentage: null.
    @IsTest
    static void testNullAllocationPercentage() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            null,
            Date.today(),
            Date.today().addDays(10),
            500,
            'Allocation must be between 1 and 100 percent.'
        );

        Test.stopTest();
    }

    // 4. Invalid allocation percentage: above 100.
    @IsTest
    static void testAllocationAbove100() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            101,
            Date.today(),
            Date.today().addDays(10),
            500,
            'Allocation must be between 1 and 100 percent.'
        );

        Test.stopTest();
    }

    // 5. Insufficient bandwidth.
    @IsTest
    static void testInsufficientBandwidth() {

        Consultant_Profile__c consultant = getConsultant('SF002');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            30,
            Date.today(),
            Date.today().addDays(10),
            500,
            'exceeds the consultant bandwidth'
        );

        Test.stopTest();
    }

    // 6. Null consultant bandwidth.
    @IsTest
    static void testNullConsultantBandwidth() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        consultant.Current_Bandwidth_Pct__c = null;
        update consultant;

        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            25,
            Date.today(),
            Date.today().addDays(10),
            500,
            'exceeds the consultant bandwidth'
        );

        Test.stopTest();
    }

    // 7. Overlapping allocation conflict.
    @IsTest
    static void testOverlappingAllocationConflict() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Date startDate = Date.today().addDays(5);
        Date endDate = Date.today().addDays(30);

        Allocation_Assignment__c existing =
            new Allocation_Assignment__c(
                Consultant_Profile__c = consultant.Id,
                Role_Requisition__c = requisition.Id,
                Allocation_Percentage__c = 60,
                Start_Date__c = startDate,
                End_Date__c = endDate,
                Billable_Rate__c = 500,
                Assignment_Status__c = 'Proposed'
            );

        insert existing;

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            50,
            startDate,
            endDate,
            500,
            'overlapping assignments exceed 100%'
        );

        Test.stopTest();
    }

    // 8. Null existing allocation percentage.
    @IsTest
    static void testNullExistingAllocationPercentage() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Allocation_Assignment__c existing =
            new Allocation_Assignment__c(
                Consultant_Profile__c = consultant.Id,
                Role_Requisition__c = requisition.Id,
                Allocation_Percentage__c = null,
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addDays(20),
                Billable_Rate__c = 500,
                Assignment_Status__c = 'Proposed'
            );

        insert existing;

        Test.startTest();

        String result =
            AllocationManagementController.createAllocation(
                consultant.Id,
                requisition.Id,
                25,
                Date.today(),
                Date.today().addDays(10),
                500
            );

        Test.stopTest();

        System.assert(result.contains('successfully'));
    }

    // 9. Closed requisition.
    @IsTest
    static void testClosedRequisition() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        requisition.Status__c = 'Closed';
        update requisition;

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            25,
            Date.today(),
            Date.today().addDays(10),
            500,
            'requisition is no longer open'
        );

        Test.stopTest();
    }

    // 10. Zero open seats.
    @IsTest
    static void testRequisitionWithZeroSeats() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        requisition.Open_Seats__c = 0;
        update requisition;

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            25,
            Date.today(),
            Date.today().addDays(10),
            500,
            'This requisition is no longer open.'
        );

        Test.stopTest();
    }

    // 11. Invalid allocation dates.
    @IsTest
    static void testInvalidAllocationDates() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            25,
            Date.today().addDays(10),
            Date.today(),
            500,
            'Enter valid allocation dates.'
        );

        Test.stopTest();
    }

    // 12. Missing start date.
    @IsTest
    static void testMissingStartDate() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            25,
            null,
            Date.today().addDays(10),
            500,
            'Enter valid allocation dates.'
        );

        Test.stopTest();
    }

    // 13. Missing end date.
    @IsTest
    static void testMissingEndDate() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            25,
            Date.today(),
            null,
            500,
            'Enter valid allocation dates.'
        );

        Test.stopTest();
    }

    // 14. Negative billable rate.
    @IsTest
    static void testNegativeBillableRate() {

        Consultant_Profile__c consultant = getConsultant('SF001');
        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            requisition.Id,
            25,
            Date.today(),
            Date.today().addDays(10),
            -100,
            'Billable rate cannot be negative.'
        );

        Test.stopTest();
    }

    // 15. Missing consultant ID.
    @IsTest
    static void testMissingConsultantId() {

        Role_Requisition__c requisition = getRequisition();

        Test.startTest();

        assertAllocationFails(
            null,
            requisition.Id,
            25,
            Date.today(),
            Date.today().addDays(10),
            500,
            'Select a consultant and a requisition.'
        );

        Test.stopTest();
    }

    // 16. Missing requisition ID.
    @IsTest
    static void testMissingRequisitionId() {

        Consultant_Profile__c consultant = getConsultant('SF001');

        Test.startTest();

        assertAllocationFails(
            consultant.Id,
            null,
            25,
            Date.today(),
            Date.today().addDays(10),
            500,
            'Select a consultant and a requisition.'
        );

        Test.stopTest();
    }

    // 17. Initial data loading.
    @IsTest
    static void testGetInitialData() {

        Test.startTest();

        AllocationManagementController.InitialData result =
            AllocationManagementController.getInitialData();

        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assertEquals(2, result.consultants.size());
        System.assertEquals(1, result.requisitions.size());
    }
}