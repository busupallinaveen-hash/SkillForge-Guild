public with sharing class BandwidthManagementController {

    @TestVisible
    private static Boolean simulateDmlFailure = false;

    @TestVisible
    private static Boolean simulateHandledFailure = false;

    @TestVisible
    private static Boolean simulateUnexpectedFailure = false;

    public class BandwidthSummary {
        @AuraEnabled public Id consultantId;
        @AuraEnabled public String consultantName;
        @AuraEnabled public String employeeId;
        @AuraEnabled public String designation;
        @AuraEnabled public String benchStatus;
        @AuraEnabled public Decimal allocatedBandwidth;
        @AuraEnabled public Decimal availableBandwidth;
        @AuraEnabled public Integer activeAssignments;
    }

    @AuraEnabled(cacheable=true)
    public static List<BandwidthSummary> getBandwidthSummary() {

        List<Consultant_Profile__c> consultants = [
            SELECT Id, Name, Employee_ID__c, Designation__c,
                   Bench_Status__c, Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            ORDER BY Name
        ];

        Map<Id, Decimal> allocatedMap = new Map<Id, Decimal>();
        Map<Id, Integer> countMap = new Map<Id, Integer>();

        for (Allocation_Assignment__c assignment : [
            SELECT Consultant_Profile__c, Allocation_Percentage__c
            FROM Allocation_Assignment__c
            WHERE Consultant_Profile__c != null
            AND Assignment_Status__c IN ('Approved', 'Active')
        ]) {

            Id consultantId = assignment.Consultant_Profile__c;

            Decimal percentage =
                assignment.Allocation_Percentage__c == null
                ? 0 : assignment.Allocation_Percentage__c;

            Decimal total = allocatedMap.containsKey(consultantId)
                ? allocatedMap.get(consultantId) : 0;

            allocatedMap.put(consultantId, total + percentage);

            Integer count = countMap.containsKey(consultantId)
                ? countMap.get(consultantId) : 0;

            countMap.put(consultantId, count + 1);
        }

        List<BandwidthSummary> results = new List<BandwidthSummary>();

        for (Consultant_Profile__c consultant : consultants) {

            Decimal allocated = allocatedMap.containsKey(consultant.Id)
                ? allocatedMap.get(consultant.Id) : 0;

            allocated = Math.min(allocated, 100);

            BandwidthSummary row = new BandwidthSummary();

            row.consultantId = consultant.Id;
            row.consultantName = consultant.Name;
            row.employeeId = consultant.Employee_ID__c;
            row.designation = consultant.Designation__c;
            row.benchStatus = consultant.Bench_Status__c;
            row.allocatedBandwidth = allocated;
            row.availableBandwidth = 100 - allocated;
            row.activeAssignments = countMap.containsKey(consultant.Id)
                ? countMap.get(consultant.Id) : 0;

            results.add(row);
        }

        return results;
    }

    @AuraEnabled
    public static void refreshBandwidth() {

        try {

            if (Test.isRunningTest() && simulateHandledFailure) {
                throw new AuraHandledException(
                    'Simulated handled exception.'
                );
            }

            if (Test.isRunningTest() && simulateUnexpectedFailure) {
                throw new IllegalArgumentException(
                    'Simulated unexpected exception.'
                );
            }

            List<Consultant_Profile__c> consultants = [
                SELECT Id, Name, Bench_Status__c,
                       Current_Bandwidth_Pct__c
                FROM Consultant_Profile__c
            ];

            Map<Id, Decimal> allocatedMap = new Map<Id, Decimal>();

            for (Allocation_Assignment__c assignment : [
                SELECT Consultant_Profile__c, Allocation_Percentage__c
                FROM Allocation_Assignment__c
                WHERE Consultant_Profile__c != null
                AND Assignment_Status__c IN ('Approved', 'Active')
            ]) {

                Id consultantId = assignment.Consultant_Profile__c;

                Decimal percentage =
                    assignment.Allocation_Percentage__c == null
                    ? 0 : assignment.Allocation_Percentage__c;

                Decimal total = allocatedMap.containsKey(consultantId)
                    ? allocatedMap.get(consultantId) : 0;

                allocatedMap.put(consultantId, total + percentage);
            }

            List<Consultant_Profile__c> updates =
                new List<Consultant_Profile__c>();

            for (Consultant_Profile__c consultant : consultants) {

                if (consultant.Bench_Status__c == 'Notice Period') {
                    continue;
                }

                Decimal allocated = allocatedMap.containsKey(consultant.Id)
                    ? allocatedMap.get(consultant.Id) : 0;

                allocated = Math.min(allocated, 100);

                Decimal available = 100 - allocated;

                String newStatus;

                if (available == 100) {
                    newStatus = 'Available';
                } else if (available > 0) {
                    newStatus = 'Partially Allocated';
                } else {
                    newStatus = 'Allocated';
                }

                if (
                    consultant.Current_Bandwidth_Pct__c != available ||
                    consultant.Bench_Status__c != newStatus
                ) {
                    consultant.Current_Bandwidth_Pct__c = available;
                    consultant.Bench_Status__c = newStatus;
                    updates.add(consultant);
                }
            }

            if (!updates.isEmpty()) {

                try {

                    if (Test.isRunningTest() && simulateDmlFailure) {
                        // Deliberately cause a DML exception in a test.
                        update new Consultant_Profile__c();
                    }

                    update updates;

                } catch (DmlException e) {

                    throw new AuraHandledException(
                        'Bandwidth update failed: ' +
                        e.getDmlMessage(0)
                    );
                }
            }

        } catch (AuraHandledException e) {

            throw e;

        } catch (Exception e) {

            throw new AuraHandledException(
                'Unexpected bandwidth refresh error: ' +
                e.getMessage()
            );
        }
    }
}