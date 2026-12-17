@IsTest
private class AllocationApprovalControllerTest {

    @TestSetup
    static void setupTestData() {

        // Create Account
        Account acc = new Account(
            Name = 'Approval Test Account',
            Industry_Vertical__c = 'Technology'
        );
        insert acc;

        // Create Client Engagement
        Client_Engagement__c engagement =
            new Client_Engagement__c();

        engagement.Account__c = acc.Id;
        engagement.Project_Code__c = 'APP-TEST-001';
        engagement.Start_Date__c = Date.today();
        engagement.End_Date__c = Date.today().addMonths(6);
        engagement.Budget__c = 500000;
        engagement.Status__c =
            getActivePicklistValue(
                Client_Engagement__c.Status__c
            );

        insert engagement;

        // Create Consultant
        Consultant_Profile__c consultant =
            new Consultant_Profile__c(
                Name = 'Approval Test Consultant',
                Employee_ID__c = 'APP001',
                Designation__c = 'Java Developer',
                Email__c = 'approval@test.com',
                Bench_Status__c = 'Available',
                Current_Bandwidth_Pct__c = 100
            );

        insert consultant;

        // Create Requisition
        Role_Requisition__c requisition =
            new Role_Requisition__c(
                Role_Title__c = 'Java Developer',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'Java',
                Required_Allocation__c = 25,
                Open_Seats__c = 2,
                Priority__c =
                    getActivePicklistValue(
                        Role_Requisition__c.Priority__c
                    ),
                Status__c = 'Open',
                Client_Engagement__c = engagement.Id
            );

        insert requisition;

        // Create Proposed Allocation
        Allocation_Assignment__c assignment =
            new Allocation_Assignment__c(
                Consultant_Profile__c = consultant.Id,
                Role_Requisition__c = requisition.Id,
                Allocation_Percentage__c = 25,
                Start_Date__c = Date.today().addDays(5),
                End_Date__c = Date.today().addDays(30),
                Billable_Rate__c = 500,
                Assignment_Status__c = 'Proposed'
            );

        insert assignment;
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

    // Retrieve test allocation
    private static Allocation_Assignment__c getTestAllocation() {
        return [
            SELECT Id, Assignment_Status__c
            FROM Allocation_Assignment__c
            LIMIT 1
        ];
    }

    // Verify that an AuraHandledException is thrown
    private static void assertApprovalFails(
        Id allocationId,
        String newStatus
    ) {
        Boolean exceptionThrown = false;

        try {
            AllocationApprovalController.updateAllocationStatus(
                allocationId,
                newStatus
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
            'Expected AuraHandledException was not thrown.'
        );
    }

    // 1. Retrieve allocation records
    @IsTest
    static void testGetAllocations() {

        Test.startTest();

        List<Allocation_Assignment__c> allocations =
            AllocationApprovalController.getAllocations();

        Test.stopTest();

        System.assertEquals(1, allocations.size());

        System.assertEquals(
            'Proposed',
            allocations[0].Assignment_Status__c
        );

        System.assertNotEquals(
            null,
            allocations[0].Consultant_Profile__r.Name
        );

        System.assertNotEquals(
            null,
            allocations[0].Role_Requisition__r.Role_Title__c
        );
    }

    // 2. Approve proposed allocation
    @IsTest
    static void testApproveAllocation() {

        Allocation_Assignment__c assignment =
            getTestAllocation();

        Test.startTest();

        String result =
            AllocationApprovalController.updateAllocationStatus(
                assignment.Id,
                'Approved'
            );

        Test.stopTest();

        System.assert(
            result.contains('approved'),
            'Approval success message expected.'
        );

        Allocation_Assignment__c updatedAssignment = [
            SELECT Assignment_Status__c
            FROM Allocation_Assignment__c
            WHERE Id = :assignment.Id
        ];

        System.assertEquals(
            'Approved',
            updatedAssignment.Assignment_Status__c
        );
    }

    // 3. Reject proposed allocation
    @IsTest
    static void testRejectAllocation() {

        Allocation_Assignment__c assignment =
            getTestAllocation();

        Test.startTest();

        String result =
            AllocationApprovalController.updateAllocationStatus(
                assignment.Id,
                'Rejected'
            );

        Test.stopTest();

        System.assert(
            result.contains('rejected'),
            'Rejection success message expected.'
        );

        Allocation_Assignment__c updatedAssignment = [
            SELECT Assignment_Status__c
            FROM Allocation_Assignment__c
            WHERE Id = :assignment.Id
        ];

        System.assertEquals(
            'Rejected',
            updatedAssignment.Assignment_Status__c
        );
    }

    // 4. Reject null allocation ID
    @IsTest
    static void testNullAllocationId() {

        Test.startTest();

        assertApprovalFails(null, 'Approved');

        Test.stopTest();
    }

    // 5. Reject invalid status
    @IsTest
    static void testInvalidStatus() {

        Allocation_Assignment__c assignment =
            getTestAllocation();

        Test.startTest();

        assertApprovalFails(
            assignment.Id,
            'Pending'
        );

        Test.stopTest();
    }

    // 6. Prevent changing an already approved allocation
    @IsTest
    static void testAlreadyApprovedAllocation() {

        Allocation_Assignment__c assignment =
            getTestAllocation();

        assignment.Assignment_Status__c = 'Approved';
        update assignment;

        Test.startTest();

        assertApprovalFails(
            assignment.Id,
            'Rejected'
        );

        Test.stopTest();
    }

    // 7. Prevent changing an already rejected allocation
    @IsTest
    static void testAlreadyRejectedAllocation() {

        Allocation_Assignment__c assignment =
            getTestAllocation();

        assignment.Assignment_Status__c = 'Rejected';
        update assignment;

        Test.startTest();

        assertApprovalFails(
            assignment.Id,
            'Approved'
        );

        Test.stopTest();
    }

    // 8. Reject nonexistent allocation ID
    @IsTest
    static void testNonexistentAllocation() {

        String prefix =
            Allocation_Assignment__c.SObjectType
                .getDescribe().getKeyPrefix();

        Id nonexistentId = Id.valueOf(
            prefix + '000000000000'
        );

        Test.startTest();

        assertApprovalFails(
            nonexistentId,
            'Approved'
        );

        Test.stopTest();
    }
}