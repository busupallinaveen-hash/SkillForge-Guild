public with sharing class AllocationApprovalController {

    @AuraEnabled(cacheable=true)
    public static List<Allocation_Assignment__c> getAllocations() {

        return [
            SELECT Id,
                   Name,
                   Allocation_Percentage__c,
                   Start_Date__c,
                   End_Date__c,
                   Billable_Rate__c,
                   Assignment_Status__c,
                   Consultant_Profile__c,
                   Consultant_Profile__r.Name,
                   Role_Requisition__c,
                   Role_Requisition__r.Name,
                   Role_Requisition__r.Role_Title__c
            FROM Allocation_Assignment__c
            ORDER BY CreatedDate DESC
            LIMIT 500
        ];
    }

    @AuraEnabled
    public static String updateAllocationStatus(
        Id allocationId,
        String newStatus
    ) {

        if (allocationId == null) {
            throw new AuraHandledException(
                'Allocation record ID is required.'
            );
        }

        if (newStatus != 'Approved' && newStatus != 'Rejected') {
            throw new AuraHandledException(
                'Only Approved or Rejected status is allowed.'
            );
        }

        List<Allocation_Assignment__c> records = [
            SELECT Id, Assignment_Status__c
            FROM Allocation_Assignment__c
            WHERE Id = :allocationId
            LIMIT 1
            FOR UPDATE
        ];

        if (records.isEmpty()) {
            throw new AuraHandledException(
                'Allocation request was not found.'
            );
        }

        Allocation_Assignment__c assignment = records[0];

        if (assignment.Assignment_Status__c != 'Proposed') {
            throw new AuraHandledException(
                'Only Proposed requests can be approved or rejected.'
            );
        }

        assignment.Assignment_Status__c = newStatus;

        update assignment;

        return 'Allocation request successfully ' +
            newStatus.toLowerCase() + '.';
    }
}