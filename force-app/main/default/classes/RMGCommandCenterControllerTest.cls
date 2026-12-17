@IsTest
private class RMGCommandCenterControllerTest {

    private static String getPicklistValue(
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

    private static Boolean isActiveValue(
        Schema.SObjectField fieldToken,
        String value
    ) {
        for (Schema.PicklistEntry entry :
            fieldToken.getDescribe().getPicklistValues()) {

            if (entry.isActive() && entry.getValue() == value) {
                return true;
            }
        }

        return false;
    }

    @TestSetup
    static void setupTestData() {

        // Create Account
        Account accountRecord = new Account(
            Name = 'Test Technology Client',
            Industry_Vertical__c = 'Technology'
        );
        insert accountRecord;

        // Create Client Engagement
        Client_Engagement__c engagement =
            new Client_Engagement__c();

        engagement.Name = 'Test Engagement';
        engagement.Project_Code__c = 'RMG-TEST-001';
        engagement.Account__c = accountRecord.Id;
        engagement.Start_Date__c = Date.today();
        engagement.End_Date__c = Date.today().addDays(90);
        engagement.Budget__c = 100000;
        engagement.Status__c = getPicklistValue(
            Client_Engagement__c.Status__c,
            'Active'
        );

        insert engagement;

        // Create consultants with all four statuses.
        List<Consultant_Profile__c> consultants =
            new List<Consultant_Profile__c>();

        consultants.add(new Consultant_Profile__c(
            Name = 'Available Consultant',
            Employee_ID__c = 'RMG001',
            Designation__c = 'Java Developer',
            Email__c = 'rmg001@example.com',
            Bench_Status__c = 'Available',
            Current_Bandwidth_Pct__c = 100
        ));

        consultants.add(new Consultant_Profile__c(
            Name = 'Partially Allocated Consultant',
            Employee_ID__c = 'RMG002',
            Designation__c = 'Python Developer',
            Email__c = 'rmg002@example.com',
            Bench_Status__c = 'Partially Allocated',
            Current_Bandwidth_Pct__c = 50
        ));

        consultants.add(new Consultant_Profile__c(
            Name = 'Fully Allocated Consultant',
            Employee_ID__c = 'RMG003',
            Designation__c = 'Salesforce Developer',
            Email__c = 'rmg003@example.com',
            Bench_Status__c = 'Allocated',
            Current_Bandwidth_Pct__c = 0
        ));

        consultants.add(new Consultant_Profile__c(
            Name = 'Notice Period Consultant',
            Employee_ID__c = 'RMG004',
            Designation__c = 'Java Developer',
            Email__c = 'rmg004@example.com',
            Bench_Status__c = 'Notice Period',
            Current_Bandwidth_Pct__c = null
        ));

        insert consultants;

        // Create requisitions for active priority values.
        List<String> priorities = new List<String>{
            'Critical', 'High', 'Medium', 'Low'
        };

        List<Role_Requisition__c> requisitions =
            new List<Role_Requisition__c>();

        Integer counter = 1;

        for (String priority : priorities) {

            if (isActiveValue(
                Role_Requisition__c.Priority__c,
                priority
            )) {
                requisitions.add(new Role_Requisition__c(
                    Name = 'Test Requisition ' + counter,
                    Role_Title__c = 'Java Developer',
                    Primary_Skill__c = 'Java',
                    Secondary_Skill__c = 'Java',
                    Required_Allocation__c = 25,
                    Open_Seats__c = 1,
                    Priority__c = priority,
                    Status__c = 'Open',
                    Client_Engagement__c = engagement.Id
                ));

                counter++;
            }
        }

        insert requisitions;
    }

    // Test dashboard metrics.
    @IsTest
    static void testGetDashboardMetrics() {

        Test.startTest();

        RMGCommandCenterController.DashboardMetrics result =
            RMGCommandCenterController.getDashboardMetrics();

        Test.stopTest();

        System.assertEquals(4, result.totalConsultants);
        System.assertEquals(1, result.availableConsultants);
        System.assertEquals(1, result.partiallyAllocated);
        System.assertEquals(1, result.fullyAllocated);
        System.assertEquals(1, result.noticePeriod);

        System.assertEquals(
            50,
            result.averageUtilization,
            'Average utilization should be 50%.'
        );

        System.assert(
            result.openRequisitions > 0,
            'Open requisitions should be counted.'
        );
    }

    // Test consultant directory.
    @IsTest
    static void testGetConsultants() {

        Test.startTest();

        List<RMGCommandCenterController.ConsultantRow> results =
            RMGCommandCenterController.getConsultants();

        Test.stopTest();

        System.assertEquals(4, results.size());

        Boolean foundNullBandwidth = false;

        for (RMGCommandCenterController.ConsultantRow row : results) {

            System.assertNotEquals(null, row.recordId);
            System.assertNotEquals(null, row.consultantName);

            if (row.employeeId == 'RMG004') {
                foundNullBandwidth = true;

                System.assertEquals(0, row.currentBandwidth);
                System.assertEquals(100, row.utilization);
            }
        }

        System.assert(
            foundNullBandwidth,
            'Consultant with null bandwidth should be returned.'
        );
    }

    // Test allocation distribution chart.
    @IsTest
    static void testGetAllocationDistribution() {

        Test.startTest();

        List<RMGCommandCenterController.ChartItem> results =
            RMGCommandCenterController.getAllocationDistribution();

        Test.stopTest();

        System.assertEquals(4, results.size());

        Map<String, Integer> distribution =
            new Map<String, Integer>();

        for (RMGCommandCenterController.ChartItem item : results) {
            distribution.put(item.label, item.value);
        }

        System.assertEquals(1, distribution.get('Available'));
        System.assertEquals(1, distribution.get('Partially Allocated'));
        System.assertEquals(1, distribution.get('Allocated'));
        System.assertEquals(1, distribution.get('Notice Period'));
    }

    // Test requisition priority chart.
    @IsTest
    static void testGetRequisitionPriority() {

        Test.startTest();

        List<RMGCommandCenterController.ChartItem> results =
            RMGCommandCenterController.getRequisitionPriority();

        Test.stopTest();

        System.assertEquals(4, results.size());

        Map<String, Integer> priorityCounts =
            new Map<String, Integer>();

        for (RMGCommandCenterController.ChartItem item : results) {
            priorityCounts.put(item.label, item.value);
        }

        System.assert(priorityCounts.containsKey('Critical'));
        System.assert(priorityCounts.containsKey('High'));
        System.assert(priorityCounts.containsKey('Medium'));
        System.assert(priorityCounts.containsKey('Low'));

        for (String priority : new List<String>{
            'Critical', 'High', 'Medium', 'Low'
        }) {
            Integer expectedCount = isActiveValue(
                Role_Requisition__c.Priority__c,
                priority
            ) ? 1 : 0;

            System.assertEquals(
                expectedCount,
                priorityCounts.get(priority),
                'Incorrect count for priority: ' + priority
            );
        }
    }
}