public with sharing class ClientProjectPortfolioController {

    @AuraEnabled(cacheable=true)
    public static List<Client_Engagement__c> getProjects() {
        return [
            SELECT Id,
                   Name,
                   Project_Code__c,
                   Start_Date__c,
                   End_Date__c,
                   Budget__c,
                   Status__c,
                   Account__c,
                   Account__r.Name
            FROM Client_Engagement__c
            ORDER BY CreatedDate DESC
            LIMIT 500
        ];
    }
}