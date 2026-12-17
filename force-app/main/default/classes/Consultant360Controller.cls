public with sharing class Consultant360Controller {

    // Used only by Apex tests to exercise catch blocks.
    @TestVisible
    private static String forceExceptionForTest;

    private class TestSimulationException extends Exception {}

    // 1. Get consultant profile.
    @AuraEnabled(cacheable=true)
    public static Consultant_Profile__c getConsultantDetails(Id recordId) {

        if (recordId == null) {
            throw new AuraHandledException(
                'Consultant record ID is required.'
            );
        }

        try {
            if (Test.isRunningTest() &&
                forceExceptionForTest == 'DETAILS') {
                throw new TestSimulationException();
            }

            return [
                SELECT Id, Name, Employee_ID__c,
                       Designation__c, Email__c,
                       Bench_Status__c,
                       Current_Bandwidth_Pct__c,
                       Roll_Off_Date__c,
                       Daily_Cost_Rate__c,
                       Verified_Skill_Count__c
                FROM Consultant_Profile__c
                WHERE Id = :recordId
                LIMIT 1
            ];

        } catch (Exception e) {
            throw new AuraHandledException(
                'Unable to load consultant details: ' + e.getMessage()
            );
        }
    }

    // 2. Get consultant skills.
    @AuraEnabled(cacheable=true)
    public static List<Skill_Badge__c> getConsultantSkills(Id recordId) {

        if (recordId == null) {
            throw new AuraHandledException(
                'Consultant record ID is required.'
            );
        }

        try {
            if (Test.isRunningTest() &&
                forceExceptionForTest == 'SKILLS') {
                throw new TestSimulationException();
            }

            return [
                SELECT Id, Name, Skill_Name__c,
                       Proficiency_Level__c, Verified__c,
                       Expiry_Date__c, Consultant_Profile__c
                FROM Skill_Badge__c
                WHERE Consultant_Profile__c = :recordId
                ORDER BY CreatedDate DESC
            ];

        } catch (Exception e) {
            throw new AuraHandledException(
                'Unable to load consultant skills: ' + e.getMessage()
            );
        }
    }

    // 3. Get consultant assignments.
    @AuraEnabled(cacheable=true)
    public static List<Allocation_Assignment__c> getConsultantAssignments(
        Id recordId
    ) {

        if (recordId == null) {
            throw new AuraHandledException(
                'Consultant record ID is required.'
            );
        }

        try {
            if (Test.isRunningTest() &&
                forceExceptionForTest == 'ASSIGNMENTS') {
                throw new TestSimulationException();
            }

            return [
                SELECT Id, Name, Allocation_Percentage__c,
                       Start_Date__c, End_Date__c,
                       Billable_Rate__c, Assignment_Status__c,
                       Consultant_Profile__c, Role_Requisition__c,
                       Role_Requisition__r.Name,
                       Role_Requisition__r.Role_Title__c,
                       Role_Requisition__r.Client_Engagement__c,
                       Role_Requisition__r.Client_Engagement__r.Name
                FROM Allocation_Assignment__c
                WHERE Consultant_Profile__c = :recordId
                ORDER BY Start_Date__c DESC
            ];

        } catch (Exception e) {
            throw new AuraHandledException(
                'Unable to load consultant assignments: ' + e.getMessage()
            );
        }
    }
}