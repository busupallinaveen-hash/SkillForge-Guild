public with sharing class StrategicAnalyticsController {

    public class AnalyticsData {
        @AuraEnabled public Integer totalConsultants;
        @AuraEnabled public Integer availableConsultants;
        @AuraEnabled public Integer partiallyAllocated;
        @AuraEnabled public Integer fullyAllocated;
        @AuraEnabled public Integer noticePeriod;

        @AuraEnabled public Decimal averageUtilization;
        @AuraEnabled public Decimal estimatedDailyBenchCost;

        @AuraEnabled public Integer totalAssignments;
        @AuraEnabled public Integer proposedAssignments;
        @AuraEnabled public Integer approvedAssignments;
        @AuraEnabled public Integer activeAssignments;
        @AuraEnabled public Integer rejectedAssignments;
        @AuraEnabled public Integer rolledOffAssignments;

        @AuraEnabled public Integer totalProjects;
        @AuraEnabled public Integer activeProjects;
        @AuraEnabled public Decimal totalProjectBudget;

        @AuraEnabled public Integer totalSkillBadges;
        @AuraEnabled public Integer verifiedSkills;
        @AuraEnabled public Integer expiredCertifications;
    }

    @AuraEnabled(cacheable=true)
    public static AnalyticsData getAnalytics() {

        AnalyticsData data = new AnalyticsData();

        data.totalConsultants = 0;
        data.availableConsultants = 0;
        data.partiallyAllocated = 0;
        data.fullyAllocated = 0;
        data.noticePeriod = 0;
        data.averageUtilization = 0;
        data.estimatedDailyBenchCost = 0;

        data.totalAssignments = 0;
        data.proposedAssignments = 0;
        data.approvedAssignments = 0;
        data.activeAssignments = 0;
        data.rejectedAssignments = 0;
        data.rolledOffAssignments = 0;

        data.totalProjects = 0;
        data.activeProjects = 0;
        data.totalProjectBudget = 0;

        data.totalSkillBadges = 0;
        data.verifiedSkills = 0;
        data.expiredCertifications = 0;

        Decimal totalUtilization = 0;

        for (Consultant_Profile__c consultant : [
            SELECT Bench_status__c,
                   Current_Bandwidth_Pct__c,
                   Daily_Cost_Rate__c
            FROM Consultant_Profile__c
        ]) {
            data.totalConsultants++;

            Decimal bandwidth =
                consultant.Current_Bandwidth_Pct__c == null
                ? 0 : consultant.Current_Bandwidth_Pct__c;

            Decimal utilization = 100 - bandwidth;
            totalUtilization += utilization;

            if (consultant.Bench_status__c == 'Available') {
                data.availableConsultants++;
            } else if (
                consultant.Bench_status__c == 'Partially Allocated'
            ) {
                data.partiallyAllocated++;
            } else if (consultant.Bench_status__c == 'Allocated') {
                data.fullyAllocated++;
            } else if (consultant.Bench_status__c == 'Notice Period') {
                data.noticePeriod++;
            }

            if (consultant.Daily_Cost_Rate__c != null) {
                data.estimatedDailyBenchCost +=
                    consultant.Daily_Cost_Rate__c * bandwidth / 100;
            }
        }

        if (data.totalConsultants > 0) {
            data.averageUtilization =
                totalUtilization / data.totalConsultants;
        }

        for (Allocation_Assignment__c assignment : [
            SELECT Assignment_Status__c
            FROM Allocation_Assignment__c
        ]) {
            data.totalAssignments++;

            if (assignment.Assignment_Status__c == 'Proposed') {
                data.proposedAssignments++;
            } else if (assignment.Assignment_Status__c == 'Approved') {
                data.approvedAssignments++;
            } else if (assignment.Assignment_Status__c == 'Active') {
                data.activeAssignments++;
            } else if (assignment.Assignment_Status__c == 'Rejected') {
                data.rejectedAssignments++;
            } else if (assignment.Assignment_Status__c == 'Rolled Off') {
                data.rolledOffAssignments++;
            }
        }

        for (Client_Engagement__c project : [
            SELECT Status__c, Budget__c
            FROM Client_Engagement__c
        ]) {
            data.totalProjects++;

            if (project.Status__c == 'Active') {
                data.activeProjects++;
            }

            if (project.Budget__c != null) {
                data.totalProjectBudget += project.Budget__c;
            }
        }

        for (Skill_Badge__c badge : [
            SELECT Verified__c, Expiry_Date__c
            FROM Skill_Badge__c
        ]) {
            data.totalSkillBadges++;

            if (badge.Verified__c == true) {
                data.verifiedSkills++;
            }

            if (
                badge.Expiry_Date__c != null &&
                badge.Expiry_Date__c < Date.today()
            ) {
                data.expiredCertifications++;
            }
        }

        return data;
    }
}