public with sharing class RMGCommandCenterController {

    public class DashboardMetrics {
        @AuraEnabled public Integer totalConsultants { get; set; }
        @AuraEnabled public Integer availableConsultants { get; set; }
        @AuraEnabled public Integer partiallyAllocated { get; set; }
        @AuraEnabled public Integer fullyAllocated { get; set; }
        @AuraEnabled public Integer noticePeriod { get; set; }
        @AuraEnabled public Integer openRequisitions { get; set; }
        @AuraEnabled public Decimal averageUtilization { get; set; }
    }

    public class ConsultantRow {
        @AuraEnabled public Id recordId { get; set; }
        @AuraEnabled public String consultantName { get; set; }
        @AuraEnabled public String employeeId { get; set; }
        @AuraEnabled public String designation { get; set; }
        @AuraEnabled public String benchStatus { get; set; }
        @AuraEnabled public Decimal currentBandwidth { get; set; }
        @AuraEnabled public Decimal utilization { get; set; }
    }

    public class ChartItem {
        @AuraEnabled public String label { get; set; }
        @AuraEnabled public Integer value { get; set; }

        public ChartItem(String itemLabel, Integer itemValue) {
            label = itemLabel;
            value = itemValue;
        }
    }

    @AuraEnabled(cacheable=true)
    public static DashboardMetrics getDashboardMetrics() {

        DashboardMetrics result = new DashboardMetrics();

        result.totalConsultants = 0;
        result.availableConsultants = 0;
        result.partiallyAllocated = 0;
        result.fullyAllocated = 0;
        result.noticePeriod = 0;
        result.openRequisitions = 0;
        result.averageUtilization = 0;

        List<Consultant_Profile__c> consultants = [
            SELECT Id,
                   Bench_status__c,
                   Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
        ];

        Decimal utilizationTotal = 0;
        Integer utilizationCount = 0;

        result.totalConsultants = consultants.size();

        for (Consultant_Profile__c consultant : consultants) {

            String status =
                consultant.Bench_status__c;

            if (status == 'Available') {
                result.availableConsultants++;
            } else if (status == 'Partially Allocated') {
                result.partiallyAllocated++;
            } else if (status == 'Allocated') {
                result.fullyAllocated++;
            } else if (status == 'Notice Period') {
                result.noticePeriod++;
            }

            if (consultant.Current_Bandwidth_Pct__c != null) {
                utilizationTotal +=
                    100 - consultant.Current_Bandwidth_Pct__c;
                utilizationCount++;
            }
        }

        if (utilizationCount > 0) {
            result.averageUtilization =
                utilizationTotal / utilizationCount;
        }

        result.openRequisitions = [
            SELECT COUNT()
            FROM Role_Requisition__c
            WHERE Open_Seats__c > 0
        ];

        return result;
    }

    @AuraEnabled(cacheable=true)
    public static List<ConsultantRow> getConsultants() {

        List<ConsultantRow> results = new List<ConsultantRow>();

        for (Consultant_Profile__c consultant : [
            SELECT Id,
                   Name,
                   Employee_ID__c,
                   Designation__c,
                   Bench_status__c,
                   Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            ORDER BY Name
            LIMIT 200
        ]) {

            ConsultantRow row = new ConsultantRow();

            row.recordId = consultant.Id;
            row.consultantName = consultant.Name;
            row.employeeId = consultant.Employee_ID__c;
            row.designation = consultant.Designation__c;
            row.benchStatus =
                consultant.Bench_status__c;

            row.currentBandwidth =
                consultant.Current_Bandwidth_Pct__c == null
                ? 0
                : consultant.Current_Bandwidth_Pct__c;

            row.utilization = 100 - row.currentBandwidth;

            results.add(row);
        }

        return results;
    }

    @AuraEnabled(cacheable=true)
    public static List<ChartItem> getAllocationDistribution() {

        Map<String, Integer> counts = new Map<String, Integer>{
            'Available' => 0,
            'Partially Allocated' => 0,
            'Allocated' => 0,
            'Notice Period' => 0
        };

        for (Consultant_Profile__c consultant : [
            SELECT Bench_status__C
            FROM Consultant_Profile__c
        ]) {
            String status =
                consultant.Bench_status__C;

            if (counts.containsKey(status)) {
                counts.put(status, counts.get(status) + 1);
            }
        }

        List<ChartItem> results = new List<ChartItem>();

        for (String status : counts.keySet()) {
            results.add(new ChartItem(status, counts.get(status)));
        }

        return results;
    }

    @AuraEnabled(cacheable=true)
    public static List<ChartItem> getRequisitionPriority() {

        Map<String, Integer> counts = new Map<String, Integer>{
            'Critical' => 0,
            'High' => 0,
            'Medium' => 0,
            'Low' => 0
        };

        for (Role_Requisition__c requisition : [
            SELECT Priority__c
            FROM Role_Requisition__c
            WHERE Open_Seats__c > 0
        ]) {
            String priority = requisition.Priority__c;

            if (counts.containsKey(priority)) {
                counts.put(priority, counts.get(priority) + 1);
            }
        }

        List<ChartItem> results = new List<ChartItem>();

        for (String priority : new List<String>{
            'Critical', 'High', 'Medium', 'Low'
        }) {
            results.add(new ChartItem(priority, counts.get(priority)));
        }

        return results;
    }
}