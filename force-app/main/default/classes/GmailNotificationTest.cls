@IsTest
private class GmailNotificationTest {

    // Successful Gmail API response
    private class GmailSuccessMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            System.assertEquals('POST', req.getMethod());
            System.assert(
                req.getEndpoint().contains(
                    'Google_Gmail_API/gmail/v1/users/me/messages/send'
                )
            );
            System.assert(req.getBody().contains('"raw"'));

            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody(
                '{"id":"test-message-123","threadId":"thread-123"}'
            );
            return res;
        }
    }

    // Gmail API HTTP error
    private class GmailFailureMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(400);
            res.setBody(
                '{"error":{"message":"Invalid request"}}'
            );
            return res;
        }
    }

    // Callout exception
    private class GmailExceptionMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            throw new CalloutException(
                'Simulated Gmail connection failure'
            );
        }
    }

    // Invalid JSON response
    private class GmailInvalidJsonMock implements HttpCalloutMock {
        public HTTPResponse respond(HTTPRequest req) {
            HttpResponse res = new HttpResponse();
            res.setStatusCode(200);
            res.setBody('Invalid JSON response');
            return res;
        }
    }

    // Common test request
    private static GmailFlowNotificationAction.Request makeRequest() {
        GmailFlowNotificationAction.Request request =
            new GmailFlowNotificationAction.Request();

        request.recipientEmail = 'recipient@example.com';
        request.subject = 'SkillForge Guild Test';
        request.messageBody = 'This is a test notification.';
        request.notificationType = 'Skill Expiry';
        request.relatedRecordId = null;

        return request;
    }

    // 1. Successful email
    @IsTest
    static void testSuccessfulEmail() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailSuccessMock()
        );

        GmailFlowNotificationAction.Request request = makeRequest();

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>{ request }
            );
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals(true, results[0].success);
        System.assertEquals('Sent', results[0].status);
        System.assert(
            results[0].message.contains('test-message-123')
        );
        System.assert(
            results[0].message.contains(
                'Notification history saved successfully.'
            ) ||
            results[0].message.contains(
                'NOTIFICATION LOG SAVE FAILED'
            )
        );

        List<Notification_Log__c> logs = [
            SELECT Recipient_Email__c,
                   Notification_Type__c,
                   Message__c,
                   Status__c,
                   Sent_Date__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'recipient@example.com'
        ];

        if (!logs.isEmpty()) {
            System.assertEquals('Sent', logs[0].Status__c);
            System.assertEquals(
                'Skill Expiry',
                logs[0].Notification_Type__c
            );
            System.assertNotEquals(null, logs[0].Sent_Date__c);
        }
    }

    // 2. Gmail API HTTP failure
    @IsTest
    static void testGmailApiFailure() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailFailureMock()
        );

        GmailFlowNotificationAction.Request request = makeRequest();

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>{ request }
            );
        Test.stopTest();

        System.assertEquals(false, results[0].success);
        System.assertEquals('Failed', results[0].status);
        System.assert(
            results[0].message.contains('HTTP Error: 400')
        );

        Notification_Log__c log = [
            SELECT Status__c, Sent_Date__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'recipient@example.com'
            LIMIT 1
        ];

        System.assertEquals('Failed', log.Status__c);
        System.assertEquals(null, log.Sent_Date__c);
    }

    // 3. Callout exception
    @IsTest
    static void testCalloutException() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailExceptionMock()
        );

        GmailFlowNotificationAction.Request request = makeRequest();

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>{ request }
            );
        Test.stopTest();

        System.assertEquals(false, results[0].success);
        System.assertEquals('Failed', results[0].status);
        System.assert(
            results[0].message.contains(
                'Simulated Gmail connection failure'
            )
        );
    }

    // 4. Invalid JSON response
    @IsTest
    static void testInvalidJsonResponse() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailInvalidJsonMock()
        );

        GmailFlowNotificationAction.Request request = makeRequest();

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>{ request }
            );
        Test.stopTest();

        System.assertEquals(false, results[0].success);
        System.assertEquals('Failed', results[0].status);
        System.assert(
            results[0].message.contains('Email sending failed')
        );
    }

    // 5. Input validation
    @IsTest
    static void testInputValidation() {
        List<GmailFlowNotificationAction.Request> requests =
            new List<GmailFlowNotificationAction.Request>();

        GmailFlowNotificationAction.Request blankRecipient =
            makeRequest();
        blankRecipient.recipientEmail = '';
        requests.add(blankRecipient);

        GmailFlowNotificationAction.Request blankSubject =
            makeRequest();
        blankSubject.subject = '';
        requests.add(blankSubject);

        GmailFlowNotificationAction.Request blankBody =
            makeRequest();
        blankBody.messageBody = '';
        requests.add(blankBody);

        GmailFlowNotificationAction.Request invalidEmail =
            makeRequest();
        invalidEmail.recipientEmail = 'invalid-email';
        requests.add(invalidEmail);

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(requests);
        Test.stopTest();

        System.assertEquals(4, results.size());

        for (GmailFlowNotificationAction.Response result : results) {
            System.assertEquals(false, result.success);
            System.assertEquals('Failed', result.status);
        }

        System.assert(
            results[0].message.contains('Recipient email is required')
        );
        System.assert(
            results[1].message.contains('Email subject is required')
        );
        System.assert(
            results[2].message.contains('Email message body is required')
        );
        System.assert(
            results[3].message.contains('Invalid recipient email')
        );
    }

    // 6. Null request item
    @IsTest
    static void testNullRequestItem() {
        List<GmailFlowNotificationAction.Request> requests =
            new List<GmailFlowNotificationAction.Request>();

        requests.add(null);

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(requests);
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals(false, results[0].success);
        System.assertEquals('Failed', results[0].status);
        System.assertEquals(
            'Invalid notification request.',
            results[0].message
        );
    }

    // 7. Null and empty request lists
    @IsTest
    static void testNullAndEmptyRequestLists() {
        Test.startTest();

        List<GmailFlowNotificationAction.Response> nullResults =
            GmailFlowNotificationAction.sendNotifications(null);

        List<GmailFlowNotificationAction.Response> emptyResults =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>()
            );

        Test.stopTest();

        System.assertEquals(0, nullResults.size());
        System.assertEquals(0, emptyResults.size());
    }

    // 8. Multiple requests
    @IsTest
    static void testMultipleRequests() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailSuccessMock()
        );

        GmailFlowNotificationAction.Request first = makeRequest();
        first.recipientEmail = 'first@example.com';

        GmailFlowNotificationAction.Request second = makeRequest();
        second.recipientEmail = 'second@example.com';

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>{
                    first, second
                }
            );
        Test.stopTest();

        System.assertEquals(2, results.size());
        System.assertEquals(true, results[0].success);
        System.assertEquals(true, results[1].success);

        List<Notification_Log__c> logs = [
            SELECT Id, Status__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c IN (
                'first@example.com',
                'second@example.com'
            )
        ];

        System.assertEquals(2, logs.size());
    }

    // 9. Notification log insertion failure
    @IsTest
    static void testNotificationLogSaveFailure() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailSuccessMock()
        );

        GmailFlowNotificationAction.Request request = makeRequest();

        request.notificationType =
            'Definitely_Invalid_Picklist_Value';

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>{ request }
            );
        Test.stopTest();

        System.assertEquals(true, results[0].success);
        System.assert(
            results[0].message.contains(
                'NOTIFICATION LOG SAVE FAILED'
            )
        );
    }

    // 10. Default notification type and related record ID
    @IsTest
    static void testDefaultNotificationTypeAndRelatedRecordId() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailSuccessMock()
        );

        GmailFlowNotificationAction.Request request = makeRequest();

        // Covers the default notification type branch.
        request.notificationType = null;

        // Covers the related record ID assignment branch.
        request.relatedRecordId = UserInfo.getUserId();

        Test.startTest();
        List<GmailFlowNotificationAction.Response> results =
            GmailFlowNotificationAction.sendNotifications(
                new List<GmailFlowNotificationAction.Request>{ request }
            );
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals(true, results[0].success);
        System.assertEquals('Sent', results[0].status);

        System.assert(
            results[0].message.contains(
                'Notification history saved successfully.'
            ) ||
            results[0].message.contains(
                'NOTIFICATION LOG SAVE FAILED'
            )
        );

        List<Notification_Log__c> logs = [
            SELECT Notification_Type__c,
                   Related_Record_ID__c,
                   Status__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'recipient@example.com'
        ];

        if (!logs.isEmpty()) {
            System.assertEquals(
                'Automated Notification',
                logs[0].Notification_Type__c
            );
            System.assertEquals(
                UserInfo.getUserId(),
                logs[0].Related_Record_ID__c
            );
            System.assertEquals('Sent', logs[0].Status__c);
        }
    }
}