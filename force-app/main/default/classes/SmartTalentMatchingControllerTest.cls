@IsTest
private class SmartTalentMatchingControllerTest {

    private static String getActivePicklistValue(
        Schema.SObjectField fieldToken
    ) {
        for (Schema.PicklistEntry entry :
             fieldToken.getDescribe().getPicklistValues()) {

            if (entry.isActive()) {
                return entry.getValue();
            }
        }

        return null;
    }

    @TestSetup
    static void createTestData() {

        Account accountRecord = new Account(
            Name = 'Test Client',
            Industry_Vertical__c = 'Technology'
        );
        insert accountRecord;

        Client_Engagement__c engagement =
            new Client_Engagement__c(
                Name = 'Test Engagement',
                Project_Code__c = 'TEST-001',
                Start_Date__c = Date.today(),
                End_Date__c = Date.today().addDays(90),
                Budget__c = 100000,
                Status__c = getActivePicklistValue(
                    Client_Engagement__c.Status__c
                ),
                Account__c = accountRecord.Id
            );
        insert engagement;

        Consultant_Profile__c bothSkills =
            new Consultant_Profile__c(
                Name = 'Both Skills Consultant',
                Employee_ID__c = 'TEST001',
                Email__c = 'bothskills@test.com',
                Designation__c = 'Developer',
                Current_Bandwidth_Pct__c = 100,
                Bench_Status__c = 'Available'
            );

        Consultant_Profile__c primaryOnly =
            new Consultant_Profile__c(
                Name = 'Primary Skill Consultant',
                Employee_ID__c = 'TEST002',
                Email__c = 'primary@test.com',
                Designation__c = 'Java Developer',
                Current_Bandwidth_Pct__c = 100,
                Bench_Status__c = 'Available'
            );

        Consultant_Profile__c secondaryOnly =
            new Consultant_Profile__c(
                Name = 'Secondary Skill Consultant',
                Employee_ID__c = 'TEST003',
                Email__c = 'secondary@test.com',
                Designation__c = 'Frontend Developer',
                Current_Bandwidth_Pct__c = 100,
                Bench_Status__c = 'Available'
            );

        Consultant_Profile__c unverifiedConsultant =
            new Consultant_Profile__c(
                Name = 'Unverified Consultant',
                Employee_ID__c = 'TEST004',
                Email__c = 'unverified@test.com',
                Designation__c = 'Developer',
                Current_Bandwidth_Pct__c = 100,
                Bench_Status__c = 'Available'
            );

        Consultant_Profile__c lowBandwidth =
            new Consultant_Profile__c(
                Name = 'Low Bandwidth Consultant',
                Employee_ID__c = 'TEST005',
                Email__c = 'lowbandwidth@test.com',
                Designation__c = 'Developer',
                Current_Bandwidth_Pct__c = 10,
                Bench_Status__c = 'Partially Allocated'
            );

        insert new List<Consultant_Profile__c>{
            bothSkills,
            primaryOnly,
            secondaryOnly,
            unverifiedConsultant,
            lowBandwidth
        };

        insert new List<Skill_Badge__c>{

            new Skill_Badge__c(
                Consultant_Profile__c = bothSkills.Id,
                Skill_Name__c = 'Java',
                Verified__c = true
            ),

            new Skill_Badge__c(
                Consultant_Profile__c = bothSkills.Id,
                Skill_Name__c = 'LWC',
                Verified__c = true
            ),

            new Skill_Badge__c(
                Consultant_Profile__c = primaryOnly.Id,
                Skill_Name__c = 'Java',
                Verified__c = true
            ),

            new Skill_Badge__c(
                Consultant_Profile__c = secondaryOnly.Id,
                Skill_Name__c = 'LWC',
                Verified__c = true
            ),

            new Skill_Badge__c(
                Consultant_Profile__c = unverifiedConsultant.Id,
                Skill_Name__c = 'Java',
                Verified__c = false
            ),

            new Skill_Badge__c(
                Consultant_Profile__c = lowBandwidth.Id,
                Skill_Name__c = 'Java',
                Verified__c = true
            )
        };

        Role_Requisition__c openReq =
            new Role_Requisition__c(
                Role_Title__c = 'Salesforce Developer',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'LWC',
                Required_Allocation__c = 25,
                Open_Seats__c = 2,
                Status__c = 'Open',
                Client_Engagement__c = engagement.Id
            );

        Role_Requisition__c closedReq =
            new Role_Requisition__c(
                Role_Title__c = 'Closed Developer Role',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'LWC',
                Required_Allocation__c = 25,
                Open_Seats__c = 2,
                Status__c = 'Closed',
                Client_Engagement__c = engagement.Id
            );

        Role_Requisition__c noSeatsReq =
            new Role_Requisition__c(
                Role_Title__c = 'No Seats Developer Role',
                Primary_Skill__c = 'Java',
                Secondary_Skill__c = 'LWC',
                Required_Allocation__c = 25,
                Open_Seats__c = 0,
                Status__c = 'Open',
                Client_Engagement__c = engagement.Id
            );

        insert new List<Role_Requisition__c>{
            openReq,
            closedReq,
            noSeatsReq
        };
    }

    // Test 1: Skill matching and scoring.
    @IsTest
    static void testSkillMatchingAndScoring() {

        Test.startTest();

        List<SmartTalentMatchingController.RequisitionMatch> results =
            SmartTalentMatchingController.getOpenRequisitionMatches();

        Test.stopTest();

        System.assertEquals(1, results.size());

        SmartTalentMatchingController.RequisitionMatch result =
            results[0];

        System.assertEquals('Java', result.primarySkill);
        System.assertEquals('LWC', result.secondarySkill);
        System.assertEquals(3, result.candidates.size());

        System.assertEquals(100, result.candidates[0].matchScore);
        System.assertEquals(70, result.candidates[1].matchScore);
        System.assertEquals(30, result.candidates[2].matchScore);

        System.assertEquals(
            true,
            result.candidates[0].primarySkillMatched
        );

        System.assertEquals(
            true,
            result.candidates[0].secondarySkillMatched
        );

        for (SmartTalentMatchingController.CandidateMatch candidate :
             result.candidates) {

            System.assertNotEquals(
                'Unverified Consultant',
                candidate.consultantName
            );

            System.assertNotEquals(
                'Low Bandwidth Consultant',
                candidate.consultantName
            );
        }
    }

    // Test 2: No open requisitions.
    @IsTest
    static void testNoOpenRequisitions() {

        Role_Requisition__c req = [
            SELECT Id, Status__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            AND Open_Seats__c > 0
            LIMIT 1
        ];

        req.Status__c = 'Closed';
        update req;

        Test.startTest();

        List<SmartTalentMatchingController.RequisitionMatch> results =
            SmartTalentMatchingController.getOpenRequisitionMatches();

        Test.stopTest();

        System.assertEquals(0, results.size());
    }

    // Test 3: No consultants.
    @IsTest
    static void testNoConsultants() {

        delete [
            SELECT Id
            FROM Consultant_Profile__c
        ];

        Test.startTest();

        List<SmartTalentMatchingController.RequisitionMatch> results =
            SmartTalentMatchingController.getOpenRequisitionMatches();

        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals(0, results[0].candidates.size());
    }

    // Test 4: Null consultant bandwidth.
    @IsTest
    static void testNullBandwidth() {

        Consultant_Profile__c consultant = [
            SELECT Id, Current_Bandwidth_Pct__c
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'TEST001'
            LIMIT 1
        ];

        consultant.Current_Bandwidth_Pct__c = null;
        update consultant;

        Test.startTest();

        List<SmartTalentMatchingController.RequisitionMatch> results =
            SmartTalentMatchingController.getOpenRequisitionMatches();

        Test.stopTest();

        System.assertEquals(1, results.size());

        for (SmartTalentMatchingController.CandidateMatch candidate :
             results[0].candidates) {

            System.assertNotEquals(
                consultant.Id,
                candidate.consultantId
            );
        }
    }

    // Test 5: Null required allocation.
    @IsTest
    static void testNullRequiredAllocation() {

        Role_Requisition__c req = [
            SELECT Id, Required_Allocation__c
            FROM Role_Requisition__c
            WHERE Status__c = 'Open'
            AND Open_Seats__c > 0
            LIMIT 1
        ];

        req.Required_Allocation__c = null;
        update req;

        Test.startTest();

        List<SmartTalentMatchingController.RequisitionMatch> results =
            SmartTalentMatchingController.getOpenRequisitionMatches();

        Test.stopTest();

        System.assertEquals(1, results.size());

        Boolean lowBandwidthIncluded = false;

        for (SmartTalentMatchingController.CandidateMatch candidate :
             results[0].candidates) {

            if (candidate.consultantName ==
                'Low Bandwidth Consultant') {

                lowBandwidthIncluded = true;
            }
        }

        System.assertEquals(
            true,
            lowBandwidthIncluded,
            'Null required allocation should be treated as zero.'
        );
    }

    // Test 6: Candidate sorting swap.
    @IsTest
    static void testCandidateSortingSwap() {

        Consultant_Profile__c bothSkills = [
            SELECT Id
            FROM Consultant_Profile__c
            WHERE Employee_ID__c = 'TEST001'
            LIMIT 1
        ];

        Skill_Badge__c javaBadge = [
            SELECT Id, Verified__c
            FROM Skill_Badge__c
            WHERE Consultant_Profile__c = :bothSkills.Id
            AND Skill_Name__c = 'Java'
            LIMIT 1
        ];

        javaBadge.Verified__c = false;
        update javaBadge;

        Test.startTest();

        List<SmartTalentMatchingController.RequisitionMatch> results =
            SmartTalentMatchingController.getOpenRequisitionMatches();

        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals(3, results[0].candidates.size());

        System.assertEquals(
            70,
            results[0].candidates[0].matchScore,
            'Highest scoring candidate should appear first.'
        );

        System.assertEquals(
            30,
            results[0].candidates[1].matchScore
        );

        System.assertEquals(
            30,
            results[0].candidates[2].matchScore
        );
    }
}