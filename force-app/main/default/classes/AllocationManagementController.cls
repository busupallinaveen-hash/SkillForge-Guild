public with sharing class AllocationManagementController {

    public class InitialData {
        @AuraEnabled public List<Consultant_Profile__c> consultants;
        @AuraEnabled public List<Role_Requisition__c> requisitions;
    }

    @AuraEnabled(cacheable=true)
    public static InitialData getInitialData() {

        InitialData result = new InitialData();

        result.consultants = [
            SELECT Id, Name, Employee_ID__c, Designation__c,
                   Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            ORDER BY Name
        ];

        result.requisitions = [
            SELECT Id, Name, Role_Title__c, Primary_Skill__c,
                   Required_Allocation__c, Open_Seats__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            AND Open_Seats__c > 0
            ORDER BY CreatedDate DESC
        ];

        return result;
    }

    @AuraEnabled
    public static String createAllocation(
        Id consultantId,
        Id requisitionId,
        Decimal allocationPercentage,
        Date startDate,
        Date endDate,
        Decimal billableRate
    ) {

        if (consultantId == null || requisitionId == null) {
            throw new AuraHandledException(
                'Select a consultant and a requisition.'
            );
        }

        if (allocationPercentage == null ||
            allocationPercentage <= 0 ||
            allocationPercentage > 100) {
            throw new AuraHandledException(
                'Allocation must be between 1 and 100 percent.'
            );
        }

        if (startDate == null || endDate == null ||
            endDate < startDate) {
            throw new AuraHandledException(
                'Enter valid allocation dates.'
            );
        }

        if (billableRate != null && billableRate < 0) {
            throw new AuraHandledException(
                'Billable rate cannot be negative.'
            );
        }

        Consultant_Profile__c consultant = [
            SELECT Id, Name, Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            WHERE Id = :consultantId
            LIMIT 1
        ];

        Role_Requisition__c requisition = [
            SELECT Id, Status__c, Open_Seats__c,
                   Required_Allocation__c
            FROM Role_Requisition__c
            WHERE Id = :requisitionId
            LIMIT 1
        ];

        if (requisition.Status__c != 'Open' ||
            requisition.Open_Seats__c <= 0) {
            throw new AuraHandledException(
                'This requisition is no longer open.'
            );
        }

        Decimal availableBandwidth =
            consultant.Current_Bandwidth_Pct__c == null
            ? 0
            : consultant.Current_Bandwidth_Pct__c;

        if (allocationPercentage > availableBandwidth) {
            throw new AuraHandledException(
                'The requested allocation exceeds the consultant bandwidth.'
            );
        }

        // Check overlapping proposed, approved and active assignments.
        List<Allocation_Assignment__c> conflicts = [
            SELECT Id, Name, Start_Date__c, End_Date__c,
                   Allocation_Percentage__c, Assignment_Status__c
            FROM Allocation_Assignment__c
            WHERE Consultant_Profile__c = :consultantId
            AND Assignment_Status__c IN ('Proposed', 'Approved', 'Active')
            AND Start_Date__c <= :endDate
            AND End_Date__c >= :startDate
        ];

        Decimal overlappingAllocation = 0;

        for (Allocation_Assignment__c existing : conflicts) {
            overlappingAllocation +=
                existing.Allocation_Percentage__c == null
                ? 0
                : existing.Allocation_Percentage__c;
        }

        if (overlappingAllocation + allocationPercentage > 100) {
            throw new AuraHandledException(
                'Allocation conflict: overlapping assignments exceed 100%.'
            );
        }

        Allocation_Assignment__c assignment =
            new Allocation_Assignment__c();

        assignment.Consultant_Profile__c = consultantId;
        assignment.Role_Requisition__c = requisitionId;
        assignment.Allocation_Percentage__c = allocationPercentage;
        assignment.Start_Date__c = startDate;
        assignment.End_Date__c = endDate;
        assignment.Billable_Rate__c = billableRate;
        assignment.Assignment_Status__c = 'Proposed';

        insert assignment;

        return 'Allocation request created successfully with Proposed status.';
    }
}