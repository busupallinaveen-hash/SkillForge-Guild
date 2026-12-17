public with sharing class SkillGapAnalysisController {

    public class SkillGapRow {
        @AuraEnabled public Id consultantId;
        @AuraEnabled public String consultantName;
        @AuraEnabled public String employeeId;
        @AuraEnabled public String designation;

        @AuraEnabled public Id requisitionId;
        @AuraEnabled public String roleTitle;

        @AuraEnabled public String requiredSkills;
        @AuraEnabled public String verifiedSkills;
        @AuraEnabled public String missingSkills;
        @AuraEnabled public String recommendedTraining;

        @AuraEnabled public Integer requiredSkillCount;
        @AuraEnabled public Integer verifiedSkillCount;
        @AuraEnabled public Integer missingSkillCount;

        @AuraEnabled public Decimal bandwidth;
        @AuraEnabled public Integer expiredBadgeCount;
        @AuraEnabled public Integer unverifiedBadgeCount;
    }

    public class DashboardData {
        @AuraEnabled public Integer consultantsAnalyzed;
        @AuraEnabled public Integer totalSkillGaps;
        @AuraEnabled public Integer verifiedSkillCount;
        @AuraEnabled public Integer expiredCertificationCount;
        @AuraEnabled public List<SkillGapRow> rows;
    }

    @AuraEnabled(cacheable=true)
    public static DashboardData getSkillGapAnalysis() {

        DashboardData result = new DashboardData();

        result.rows = new List<SkillGapRow>();
        result.consultantsAnalyzed = 0;
        result.totalSkillGaps = 0;
        result.verifiedSkillCount = 0;
        result.expiredCertificationCount = 0;

        List<Consultant_Profile__c> consultants = [
            SELECT Id,
                   Name,
                   Employee_ID__c,
                   Designation__c,
                   Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            ORDER BY Name
        ];

        List<Role_Requisition__c> requisitions = [
            SELECT Id,
                   Name,
                   Role_Title__c,
                   Primary_Skill__c,
                   Secondary_Skill__c,
                   Status__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            AND Open_Seats__c > 0
            ORDER BY CreatedDate DESC
        ];

        Set<Id> consultantIds = new Set<Id>();

        for (Consultant_Profile__c consultant : consultants) {
            consultantIds.add(consultant.Id);
        }

        Map<Id, Set<String>> verifiedSkillsByConsultant =
            new Map<Id, Set<String>>();

        Map<Id, Integer> expiredByConsultant =
            new Map<Id, Integer>();

        Map<Id, Integer> unverifiedByConsultant =
            new Map<Id, Integer>();

        if (!consultantIds.isEmpty()) {

            List<Skill_Badge__c> badges = [
                SELECT Id,
                       Consultant_Profile__c,
                       Skill_Name__c,
                       Verified__c,
                       Expiry_Date__c
                FROM Skill_Badge__c
                WHERE Consultant_Profile__c IN :consultantIds
            ];

            for (Skill_Badge__c badge : badges) {

                Id consultantId = badge.Consultant_Profile__c;

                if (!verifiedSkillsByConsultant.containsKey(consultantId)) {
                    verifiedSkillsByConsultant.put(
                        consultantId,
                        new Set<String>()
                    );
                }

                if (!expiredByConsultant.containsKey(consultantId)) {
                    expiredByConsultant.put(consultantId, 0);
                    unverifiedByConsultant.put(consultantId, 0);
                }

                Boolean isExpired =
                    badge.Expiry_Date__c != null &&
                    badge.Expiry_Date__c < Date.today();

                if (isExpired) {
                    expiredByConsultant.put(
                        consultantId,
                        expiredByConsultant.get(consultantId) + 1
                    );
                }

                if (badge.Verified__c != true) {
                    unverifiedByConsultant.put(
                        consultantId,
                        unverifiedByConsultant.get(consultantId) + 1
                    );
                }

                Boolean isCurrent =
                    badge.Verified__c == true &&
                    !isExpired;

                if (isCurrent &&
                    String.isNotBlank(badge.Skill_Name__c)) {

                    verifiedSkillsByConsultant
                        .get(consultantId)
                        .add(badge.Skill_Name__c.trim().toLowerCase());

                    result.verifiedSkillCount++;
                }
            }
        }

        Set<Id> analyzedConsultants = new Set<Id>();

        for (Consultant_Profile__c consultant : consultants) {

            Set<String> verifiedSkills =
                verifiedSkillsByConsultant.containsKey(consultant.Id)
                ? verifiedSkillsByConsultant.get(consultant.Id)
                : new Set<String>();

            for (Role_Requisition__c req : requisitions) {

                List<String> requiredSkills = new List<String>();

                if (String.isNotBlank(req.Primary_Skill__c)) {
                    requiredSkills.add(req.Primary_Skill__c.trim());
                }

                if (String.isNotBlank(req.Secondary_Skill__c) &&
                    !requiredSkills.contains(req.Secondary_Skill__c.trim())) {

                    requiredSkills.add(req.Secondary_Skill__c.trim());
                }


                List<String> matchedSkills = new List<String>();
                List<String> missingSkills = new List<String>();

                for (String requiredSkill : requiredSkills) {

                    if (verifiedSkills.contains(
                        requiredSkill.toLowerCase()
                    )) {
                        matchedSkills.add(requiredSkill);
                    } else {
                        missingSkills.add(requiredSkill);
                    }
                }

                SkillGapRow row = new SkillGapRow();

                row.consultantId = consultant.Id;
                row.consultantName = consultant.Name;
                row.employeeId = consultant.Employee_ID__c;
                row.designation = consultant.Designation__c;

                row.requisitionId = req.Id;
                row.roleTitle = req.Role_Title__c;

                row.requiredSkills = String.join(requiredSkills, ', ');

                row.verifiedSkills = matchedSkills.isEmpty()
                    ? 'None'
                    : String.join(matchedSkills, ', ');

                row.missingSkills = missingSkills.isEmpty()
                    ? 'None'
                    : String.join(missingSkills, ', ');

                row.recommendedTraining = missingSkills.isEmpty()
                    ? 'No additional training identified'
                    : 'Recommended training: ' +
                        String.join(missingSkills, ', ');

                row.requiredSkillCount = requiredSkills.size();
                row.verifiedSkillCount = matchedSkills.size();
                row.missingSkillCount = missingSkills.size();

                row.bandwidth = consultant.Current_Bandwidth_Pct__c;

                row.expiredBadgeCount =
                    expiredByConsultant.containsKey(consultant.Id)
                    ? expiredByConsultant.get(consultant.Id)
                    : 0;

                row.unverifiedBadgeCount =
                    unverifiedByConsultant.containsKey(consultant.Id)
                    ? unverifiedByConsultant.get(consultant.Id)
                    : 0;

                result.rows.add(row);

                if (missingSkills.size() > 0) {
                    result.totalSkillGaps += missingSkills.size();
                }

                if (!analyzedConsultants.contains(consultant.Id)) {
                    analyzedConsultants.add(consultant.Id);
                }
            }
        }

        result.consultantsAnalyzed = analyzedConsultants.size();
        result.expiredCertificationCount = 0;

        for (Id consultantId : consultantIds) {
            if (expiredByConsultant.containsKey(consultantId)) {
                result.expiredCertificationCount +=
                    expiredByConsultant.get(consultantId);
            }
        }

        return result;
    }
}