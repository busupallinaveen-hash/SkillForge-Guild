public with sharing class GmailFlowNotificationAction {

    private static final String GMAIL_ENDPOINT =
        'callout:Google_Gmail_API/gmail/v1/users/me/messages/send';

    // Flow input
    public class Request {

        @InvocableVariable(required=true)
        public String recipientEmail;

        @InvocableVariable(required=true)
        public String subject;

        @InvocableVariable(required=true)
        public String messageBody;

        @InvocableVariable
        public String notificationType;

        @InvocableVariable
        public String relatedRecordId;
    }

    // Flow output
    public class Response {

        @InvocableVariable
        public Boolean success;

        @InvocableVariable
        public String status;

        @InvocableVariable
        public String message;
    }

    @InvocableMethod(
        label='Send Gmail Notification'
        description='Send automated notifications using Gmail API'
        callout=true
    )
    public static List<Response> sendNotifications(
        List<Request> requests
    ) {

        List<Response> responses = new List<Response>();

        List<Notification_Log__c> logs =
            new List<Notification_Log__c>();

        List<Integer> logResponseIndexes =
            new List<Integer>();

        if (requests == null || requests.isEmpty()) {
            return responses;
        }

        // Process requests and perform callouts before DML.
        for (Request item : requests) {

            Response output = new Response();

            output.success = false;
            output.status = 'Failed';
            output.message = '';

            responses.add(output);

            if (item == null) {
                output.message = 'Invalid notification request.';
                continue;
            }

            try {

                // Validate inputs
                if (String.isBlank(item.recipientEmail)) {
                    throw new CalloutException(
                        'Recipient email is required.'
                    );
                }

                if (String.isBlank(item.subject)) {
                    throw new CalloutException(
                        'Email subject is required.'
                    );
                }

                if (String.isBlank(item.messageBody)) {
                    throw new CalloutException(
                        'Email message body is required.'
                    );
                }

                String recipient =
                    item.recipientEmail.trim();

                if (!Pattern.matches(
                    '^[A-Za-z0-9._%+\\-]+@[A-Za-z0-9.\\-]+\\.[A-Za-z]{2,}$',
                    recipient
                )) {
                    throw new CalloutException(
                        'Invalid recipient email address.'
                    );
                }

                // Prevent email header injection
                String safeRecipient = recipient
                    .replace('\r', '')
                    .replace('\n', '');

                String safeSubject = item.subject
                    .replace('\r', ' ')
                    .replace('\n', ' ');

                // Encode email body
                String encodedBody =
                    EncodingUtil.base64Encode(
                        Blob.valueOf(item.messageBody)
                    );

                // Build MIME message
                String mimeMessage =
                    'To: ' + safeRecipient + '\r\n' +
                    'Subject: ' + safeSubject + '\r\n' +
                    'MIME-Version: 1.0\r\n' +
                    'Content-Type: text/plain; charset=UTF-8\r\n' +
                    'Content-Transfer-Encoding: base64\r\n' +
                    '\r\n' +
                    encodedBody;

                // Gmail requires Base64 URL-safe encoding
                String rawMessage =
                    EncodingUtil.base64Encode(
                        Blob.valueOf(mimeMessage)
                    );

                rawMessage = rawMessage
                    .replace('+', '-')
                    .replace('/', '_')
                    .replace('=', '');

                Map<String, Object> payload =
                    new Map<String, Object>{
                        'raw' => rawMessage
                    };

                // Gmail API request
                HttpRequest req = new HttpRequest();

                req.setEndpoint(GMAIL_ENDPOINT);
                req.setMethod('POST');

                req.setHeader(
                    'Content-Type',
                    'application/json'
                );

                req.setTimeout(60000);

                req.setBody(
                    JSON.serialize(payload)
                );

                Http http = new Http();

                HttpResponse res = http.send(req);

                Integer statusCode =
                    res.getStatusCode();

                if (statusCode == 200) {

                    output.success = true;
                    output.status = 'Sent';

                    String gmailMessageId = '';

                    Map<String, Object> gmailResult =
                        (Map<String, Object>)
                        JSON.deserializeUntyped(
                            res.getBody()
                        );

                    if (gmailResult.containsKey('id')) {
                        gmailMessageId =
                            String.valueOf(
                                gmailResult.get('id')
                            );
                    }

                    output.message =
                        'Gmail accepted the email successfully. ' +
                        'Message ID: ' + gmailMessageId;

                } else {

                    output.success = false;
                    output.status = 'Failed';

                    output.message =
                        'Gmail API HTTP Error: ' +
                        statusCode + '. Response: ' +
                        res.getBody();
                }

            } catch (Exception ex) {

                output.success = false;
                output.status = 'Failed';

                output.message =
                    'Email sending failed: ' +
                    ex.getMessage();
            }

            // Prepare history record after callout.
            Notification_Log__c log =
                new Notification_Log__c();

            log.Recipient_Email__c =
                item.recipientEmail;

            log.Notification_Type__c =
                String.isBlank(item.notificationType)
                ? 'Automated Notification'
                : item.notificationType;

            log.Message__c = item.messageBody;

            log.Status__c = output.status;

            if (output.success) {
                log.Sent_Date__c = System.now();
            }

            if (!String.isBlank(item.relatedRecordId)) {
                log.Related_Record_ID__c =
                    item.relatedRecordId;
            }

            logs.add(log);
            logResponseIndexes.add(responses.size() - 1);
        }

        // Insert logs only after all callouts.
        if (!logs.isEmpty()) {

            Database.SaveResult[] saveResults =
                Database.insert(logs, false);

            for (Integer i = 0;
                 i < saveResults.size();
                 i++) {

                Integer responseIndex =
                    logResponseIndexes[i];

                if (!saveResults[i].isSuccess()) {

                    List<String> errorMessages =
                        new List<String>();

                    for (
                        Database.Error err :
                        saveResults[i].getErrors()
                    ) {

                        String errorDetails =
                            String.valueOf(
                                err.getStatusCode()
                            ) + ': ' + err.getMessage();

                        if (err.getFields() != null &&
                            !err.getFields().isEmpty()) {

                            errorDetails +=
                                ' | Fields: ' +
                                String.join(
                                    err.getFields(),
                                    ', '
                                );
                        }

                        errorMessages.add(errorDetails);
                    }

                    responses[responseIndex].message +=
                        ' | NOTIFICATION LOG SAVE FAILED: ' +
                        String.join(errorMessages, ' || ');

                } else {

                    responses[responseIndex].message +=
                        ' | Notification history saved successfully.';
                }
            }
        }

        return responses;
    }
}