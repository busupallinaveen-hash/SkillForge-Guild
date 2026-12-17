public with sharing class SmartTalentMatchingController {

    public class CandidateMatch {
        @AuraEnabled public Id consultantId;
        @AuraEnabled public String consultantName;
        @AuraEnabled public String designation;
        @AuraEnabled public Decimal availableBandwidth;
        @AuraEnabled public Integer matchScore;
        @AuraEnabled public Boolean primarySkillMatched;
        @AuraEnabled public Boolean secondarySkillMatched;
        @AuraEnabled public String matchedSkills;
    }

    public class RequisitionMatch {
        @AuraEnabled public Id requisitionId;
        @AuraEnabled public String requisitionName;
        @AuraEnabled public String roleTitle;
        @AuraEnabled public String primarySkill;
        @AuraEnabled public String secondarySkill;
        @AuraEnabled public Decimal requiredAllocation;
        @AuraEnabled public Decimal openSeats;
        @AuraEnabled public String priority;
        @AuraEnabled public List<CandidateMatch> candidates;
    }

    @AuraEnabled(cacheable=true)
    public static List<RequisitionMatch> getOpenRequisitionMatches() {

        List<Role_Requisition__c> requisitions = [
            SELECT Id,
                   Name,
                   Role_Title__c,
                   Primary_Skill__c,
                   Secondary_Skill__c,
                   Required_Allocation__c,
                   Open_Seats__c,
                   Priority__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            AND Open_Seats__c > 0
            ORDER BY CreatedDate DESC
        ];

        List<RequisitionMatch> results = new List<RequisitionMatch>();

        if (requisitions.isEmpty()) {
            return results;
        }

        List<Consultant_Profile__c> consultants = [
            SELECT Id,
                   Name,
                   Designation__c,
                   Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
        ];

        Set<Id> consultantIds = new Set<Id>();

        for (Consultant_Profile__c consultant : consultants) {
            consultantIds.add(consultant.Id);
        }

        Map<Id, List<String>> verifiedSkillsByConsultant =
            new Map<Id, List<String>>();

        if (!consultantIds.isEmpty()) {

            for (Skill_Badge__c badge : [
                SELECT Consultant_Profile__c, Skill_Name__c
                FROM Skill_Badge__c
                WHERE Consultant_Profile__c IN :consultantIds
                AND Verified__c = true
            ]) {

                if (!verifiedSkillsByConsultant.containsKey(
                    badge.Consultant_Profile__c
                )) {
                    verifiedSkillsByConsultant.put(
                        badge.Consultant_Profile__c,
                        new List<String>()
                    );
                }

                if (String.isNotBlank(badge.Skill_Name__c)) {
                    verifiedSkillsByConsultant
                        .get(badge.Consultant_Profile__c)
                        .add(badge.Skill_Name__c.trim());
                }
            }
        }

        for (Role_Requisition__c req : requisitions) {

            RequisitionMatch requisitionResult =
                new RequisitionMatch();

            requisitionResult.requisitionId = req.Id;
            requisitionResult.requisitionName = req.Name;
            requisitionResult.roleTitle = req.Role_Title__c;
            requisitionResult.primarySkill = req.Primary_Skill__c;
            requisitionResult.secondarySkill = req.Secondary_Skill__c;
            requisitionResult.requiredAllocation =
                req.Required_Allocation__c;
            requisitionResult.openSeats = req.Open_Seats__c;
            requisitionResult.priority = req.Priority__c;
            requisitionResult.candidates =
                new List<CandidateMatch>();

            for (Consultant_Profile__c consultant : consultants) {

                Decimal bandwidth =
                    consultant.Current_Bandwidth_Pct__c == null
                    ? 0
                    : consultant.Current_Bandwidth_Pct__c;

                Decimal requiredAllocation =
                    req.Required_Allocation__c == null
                    ? 0
                    : req.Required_Allocation__c;

                // Check whether the consultant has enough bandwidth.
                if (bandwidth < requiredAllocation) {
                    continue;
                }

                List<String> skills =
                    verifiedSkillsByConsultant.containsKey(consultant.Id)
                    ? verifiedSkillsByConsultant.get(consultant.Id)
                    : new List<String>();

                Boolean primaryMatched = false;
                Boolean secondaryMatched = false;

                for (String skill : skills) {

                    if (String.isNotBlank(req.Primary_Skill__c) &&
                        skill.equalsIgnoreCase(req.Primary_Skill__c)) {
                        primaryMatched = true;
                    }

                    if (String.isNotBlank(req.Secondary_Skill__c) &&
                        skill.equalsIgnoreCase(req.Secondary_Skill__c)) {
                        secondaryMatched = true;
                    }
                }

                Integer score = 0;

                if (primaryMatched) {
                    score += 70;
                }

                if (secondaryMatched) {
                    score += 30;
                }

                // Only recommend candidates with a verified skill match.
                if (score == 0) {
                    continue;
                }

                CandidateMatch candidate = new CandidateMatch();

                candidate.consultantId = consultant.Id;
                candidate.consultantName = consultant.Name;
                candidate.designation = consultant.Designation__c;
                candidate.availableBandwidth = bandwidth;
                candidate.matchScore = score;
                candidate.primarySkillMatched = primaryMatched;
                candidate.secondarySkillMatched = secondaryMatched;

                List<String> matched = new List<String>();

                if (primaryMatched) {
                    matched.add(req.Primary_Skill__c);
                }

                if (secondaryMatched) {
                    matched.add(req.Secondary_Skill__c);
                }

                candidate.matchedSkills = String.join(matched, ', ');

                requisitionResult.candidates.add(candidate);
            }

            // Sort candidates by highest match score.
            for (Integer i = 0;
                 i < requisitionResult.candidates.size();
                 i++) {

                for (Integer j = i + 1;
                     j < requisitionResult.candidates.size();
                     j++) {

                    if (requisitionResult.candidates[j].matchScore >
                        requisitionResult.candidates[i].matchScore) {

                        CandidateMatch temp =
                            requisitionResult.candidates[i];

                        requisitionResult.candidates[i] =
                            requisitionResult.candidates[j];

                        requisitionResult.candidates[j] = temp;
                    }
                }
            }

            results.add(requisitionResult);
        }

        return results;
    }
}