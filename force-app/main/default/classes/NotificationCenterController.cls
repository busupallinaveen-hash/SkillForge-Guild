public with sharing class NotificationCenterController {

    private static final String GMAIL_ENDPOINT =
        'callout:Google_Gmail_API/gmail/v1/users/me/messages/send';

    private static final String SENDER_EMAIL =
        'busupallinaveen@gmail.com';

    // Retrieve notification history
    @AuraEnabled(cacheable=true)
    public static List<Notification_Log__c> getNotifications() {

        return [
            SELECT Id,
                   Name,
                   Recipient_Email__c,
                   Notification_Type__c,
                   Message__c,
                   Status__c,
                   Related_Record_ID__c,
                   Sent_Date__c,
                   CreatedDate
            FROM Notification_Log__c
            ORDER BY CreatedDate DESC
            LIMIT 500
        ];
    }

    // Validate email address
    @TestVisible
    private static Boolean isValidEmail(String email) {

        if (String.isBlank(email)) {
            return false;
        }

        return Pattern.matches(
            '^[^\\s@]+@[^\\s@]+\\.[^\\s@]+$',
            email
        );
    }

    // Send notification through Gmail API
    @AuraEnabled
    public static String sendNotification(
        String recipientEmail,
        String notificationType,
        String message,
        String relatedRecordId
    ) {

if (String.isBlank(notificationType)) {
    throw new AuraHandledException(
        'Notification type is required.'
    );
}

if (String.isBlank(message)) {
    throw new AuraHandledException(
        'Notification message is required.'
    );
}

// Safely trim recipient email
if (recipientEmail != null) {
    recipientEmail = recipientEmail.trim();
}

notificationType = notificationType.trim();

// Validate email, including blank and null values
if (!isValidEmail(recipientEmail)) {

    if (String.isBlank(recipientEmail)) {
        throw new AuraHandledException(
            'Recipient email is required.'
        );
    }

    throw new AuraHandledException(
        'Please enter a valid recipient email address.'
    );
}


        String statusValue = 'Failed';
        String responseMessage;

        try {

            String safeRecipient =
                recipientEmail.replace('\r', '').replace('\n', '');

            String safeSubject =
                notificationType.replace('\r', '').replace('\n', '');

            String subject =
                'SkillForge Guild - ' + safeSubject;

            // Create MIME message
            String mimeMessage =
                'To: ' + safeRecipient + '\r\n' +
                'From: SkillForge Guild <' + SENDER_EMAIL + '>\r\n' +
                'Subject: ' + subject + '\r\n' +
                'MIME-Version: 1.0\r\n' +
                'Content-Type: text/plain; charset=UTF-8\r\n' +
                'Content-Transfer-Encoding: base64\r\n' +
                '\r\n' +
                EncodingUtil.base64Encode(
                    Blob.valueOf(message)
                );

            // Gmail URL-safe Base64 encoding
            String encodedMessage =
                EncodingUtil.base64Encode(
                    Blob.valueOf(mimeMessage)
                );

            encodedMessage = encodedMessage
                .replace('+', '-')
                .replace('/', '_')
                .replace('=', '');

            Map<String, Object> payload =
                new Map<String, Object>{
                    'raw' => encodedMessage
                };

            HttpRequest request = new HttpRequest();

            request.setEndpoint(GMAIL_ENDPOINT);
            request.setMethod('POST');

            request.setHeader(
                'Content-Type',
                'application/json'
            );

            request.setTimeout(60000);
            request.setBody(JSON.serialize(payload));

            Http http = new Http();

            HttpResponse response =
                http.send(request);

            Integer statusCode =
                response.getStatusCode();

            if (statusCode == 200) {

                Map<String, Object> result =
                    (Map<String, Object>) JSON.deserializeUntyped(
                        response.getBody()
                    );

                if (result.containsKey('id')) {

                    statusValue = 'Sent';

                    responseMessage =
                        'Gmail accepted the email successfully. Message ID: ' +
                        String.valueOf(result.get('id'));

                } else {

                    responseMessage =
                        'Gmail API returned a successful response without a message ID.';
                }

            } else {

                responseMessage =
                    'Gmail API error (' +
                    statusCode +
                    '): ' +
                    response.getBody();
            }

        } catch (Exception ex) {

            statusValue = 'Failed';

            responseMessage =
                'Email sending failed: ' +
                ex.getMessage();
        }

        // Save notification history
        Notification_Log__c logRecord =
            new Notification_Log__c();

        logRecord.Name =
            notificationType + ' - ' +
            Datetime.now().format('dd-MM-yyyy HH:mm');

        logRecord.Recipient_Email__c = recipientEmail;
        logRecord.Notification_Type__c = notificationType;
        logRecord.Message__c = message;
        logRecord.Status__c = statusValue;

        logRecord.Sent_Date__c =
            statusValue == 'Sent' ? System.now() : null;

        if (!String.isBlank(relatedRecordId)) {
            logRecord.Related_Record_ID__c = relatedRecordId;
        }

        try {

            insert logRecord;

        } catch (DmlException ex) {

            throw new AuraHandledException(
                'Email result: ' + statusValue +
                '. However, notification history could not be saved: ' +
                ex.getDmlMessage(0)
            );
        }

        if (statusValue == 'Failed') {
            throw new AuraHandledException(responseMessage);
        }

        return responseMessage;
    }
}