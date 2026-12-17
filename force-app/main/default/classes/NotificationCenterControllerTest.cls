@IsTest
private class NotificationCenterControllerTest {

    private static final String TEST_TYPE = 'Allocation Proposed';

    // Successful Gmail API response
    private class GmailSuccessMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            System.assertEquals('POST', request.getMethod());
            System.assert(request.getEndpoint().contains('Google_Gmail_API'));
            System.assert(request.getBody().contains('"raw"'));

            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setHeader('Content-Type', 'application/json');
            response.setBody(
                '{"id":"test-message-123","threadId":"test-thread-123","labelIds":["SENT"]}'
            );
            return response;
        }
    }

    // Successful response without Gmail message ID
    private class GmailSuccessWithoutIdMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(200);
            response.setHeader('Content-Type', 'application/json');
            response.setBody('{"threadId":"test-thread-123"}');
            return response;
        }
    }

    // Gmail API failure
    private class GmailFailureMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            HttpResponse response = new HttpResponse();
            response.setStatusCode(400);
            response.setHeader('Content-Type', 'application/json');
            response.setBody(
                '{"error":{"message":"Invalid request"}}'
            );
            return response;
        }
    }

    // Simulated callout exception
    private class GmailExceptionMock implements HttpCalloutMock {
        public HttpResponse respond(HttpRequest request) {
            throw new CalloutException(
                'Simulated Gmail connection failure'
            );
        }
    }

    // Create notification history record
    private static Notification_Log__c createNotificationLog() {
        Notification_Log__c record = new Notification_Log__c();

        record.Name = 'Test Notification';
        record.Recipient_Email__c = 'history@example.com';
        record.Notification_Type__c = TEST_TYPE;
        record.Message__c = 'Test notification message';
        record.Status__c = 'Pending';

        insert record;
        return record;
    }

    // 1. Test notification retrieval
    @IsTest
    static void testGetNotifications() {
        createNotificationLog();

        Test.startTest();
        List<Notification_Log__c> results =
            NotificationCenterController.getNotifications();
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals('Pending', results[0].Status__c);
    }

    // 2. Test successful Gmail API email
    @IsTest
    static void testSendNotificationSuccess() {
        Test.setMock(HttpCalloutMock.class, new GmailSuccessMock());

        Test.startTest();
        String result =
            NotificationCenterController.sendNotification(
                'test@example.com',
                TEST_TYPE,
                'Test notification message',
                null
            );
        Test.stopTest();

        System.assert(result.contains('test-message-123'));

        Notification_Log__c savedLog = [
            SELECT Status__c, Sent_Date__c, Recipient_Email__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'test@example.com'
            LIMIT 1
        ];

        System.assertEquals('Sent', savedLog.Status__c);
        System.assertNotEquals(null, savedLog.Sent_Date__c);
    }

    // 3. Test Gmail API failure
    @IsTest
    static void testGmailApiFailure() {
        Test.setMock(HttpCalloutMock.class, new GmailFailureMock());

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                'failure@example.com',
                TEST_TYPE,
                'Test failure notification',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);

        Notification_Log__c savedLog = [
            SELECT Status__c, Sent_Date__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'failure@example.com'
            LIMIT 1
        ];

        System.assertEquals('Failed', savedLog.Status__c);
        System.assertEquals(null, savedLog.Sent_Date__c);
    }

    // 4. Test callout exception
    @IsTest
    static void testEmailExceptionBranch() {
        Test.setMock(HttpCalloutMock.class, new GmailExceptionMock());

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                'exception@example.com',
                TEST_TYPE,
                'Test exception notification',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);

        Notification_Log__c savedLog = [
            SELECT Status__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'exception@example.com'
            LIMIT 1
        ];

        System.assertEquals('Failed', savedLog.Status__c);
    }

    // 5. Test empty recipient
    @IsTest
    static void testRequiredRecipientValidation() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                '',
                TEST_TYPE,
                'Test message',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    // 6. Test empty notification type
    @IsTest
    static void testRequiredNotificationTypeValidation() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                'test@example.com',
                '',
                'Test message',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    // 7. Test empty message
    @IsTest
    static void testRequiredMessageValidation() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                'test@example.com',
                TEST_TYPE,
                '',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);
    }

    // 8. Test invalid email
    @IsTest
    static void testInvalidEmailValidation() {
        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                'invalid-email',
                TEST_TYPE,
                'Test message',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);

        System.assertEquals(
            0,
            [
                SELECT COUNT()
                FROM Notification_Log__c
                WHERE Recipient_Email__c = 'invalid-email'
            ]
        );
    }

    // 9. Test notification log creation
    @IsTest
    static void testCreateNotificationLog() {
        Test.startTest();
        Notification_Log__c record = createNotificationLog();
        Test.stopTest();

        System.assertNotEquals(null, record.Id);

        Notification_Log__c savedRecord = [
            SELECT Recipient_Email__c,
                   Notification_Type__c,
                   Message__c,
                   Status__c
            FROM Notification_Log__c
            WHERE Id = :record.Id
        ];

        System.assertEquals(
            'history@example.com',
            savedRecord.Recipient_Email__c
        );
        System.assertEquals(TEST_TYPE, savedRecord.Notification_Type__c);
        System.assertEquals(
            'Test notification message',
            savedRecord.Message__c
        );
        System.assertEquals('Pending', savedRecord.Status__c);
    }

    // 10. Test successful response without message ID
    @IsTest
    static void testSuccessfulResponseWithoutMessageId() {
        Test.setMock(
            HttpCalloutMock.class,
            new GmailSuccessWithoutIdMock()
        );

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                'noid@example.com',
                TEST_TYPE,
                'Test message without Gmail ID',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);

        Notification_Log__c savedLog = [
            SELECT Status__c, Sent_Date__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'noid@example.com'
            LIMIT 1
        ];

        System.assertEquals('Failed', savedLog.Status__c);
        System.assertEquals(null, savedLog.Sent_Date__c);
    }

    // 11. Test related record ID assignment
    @IsTest
    static void testRelatedRecordIdAssignment() {
        Test.setMock(HttpCalloutMock.class, new GmailSuccessMock());

        String relatedId = UserInfo.getUserId();

        Test.startTest();
        String result =
            NotificationCenterController.sendNotification(
                'related@example.com',
                TEST_TYPE,
                'Test related record notification',
                relatedId
            );
        Test.stopTest();

        System.assert(result.contains('test-message-123'));

        Notification_Log__c savedLog = [
            SELECT Related_Record_ID__c, Status__c
            FROM Notification_Log__c
            WHERE Recipient_Email__c = 'related@example.com'
            LIMIT 1
        ];

        System.assertEquals(relatedId, savedLog.Related_Record_ID__c);
        System.assertEquals('Sent', savedLog.Status__c);
    }

    // 12. Test notification history DML exception
    @IsTest
    static void testNotificationHistoryDmlException() {
        Test.setMock(HttpCalloutMock.class, new GmailSuccessMock());

        Boolean exceptionThrown = false;

        Test.startTest();
        try {
            NotificationCenterController.sendNotification(
                'dmlfailure@example.com',
                'Definitely_Invalid_Picklist_Value',
                'Test DML exception',
                null
            );
        } catch (AuraHandledException ex) {
            exceptionThrown = true;
        }
        Test.stopTest();

        System.assertEquals(true, exceptionThrown);

        System.assertEquals(
            0,
            [
                SELECT COUNT()
                FROM Notification_Log__c
                WHERE Recipient_Email__c = 'dmlfailure@example.com'
            ]
        );
    }

    // 13. Test private email validation directly
}