import { LightningElement, wire } from 'lwc';

import getNotifications
    from '@salesforce/apex/NotificationCenterController.getNotifications';

import sendNotification
    from '@salesforce/apex/NotificationCenterController.sendNotification';

import { refreshApex } from '@salesforce/apex';

import { ShowToastEvent }
    from 'lightning/platformShowToastEvent';

const COLUMNS = [
    {
        label: 'Notification',
        fieldName: 'Name',
        type: 'text'
    },
    {
        label: 'Recipient',
        fieldName: 'Recipient_Email__c',
        type: 'email'
    },
    {
        label: 'Type',
        fieldName: 'Notification_Type__c',
        type: 'text'
    },
    {
        label: 'Status',
        fieldName: 'Status__c',
        type: 'text'
    },
    {
        label: 'Sent Date',
        fieldName: 'Sent_Date__c',
        type: 'date',
        typeAttributes: {
            year: 'numeric',
            month: 'short',
            day: '2-digit',
            hour: '2-digit',
            minute: '2-digit'
        }
    },
    {
        label: 'Related Record ID',
        fieldName: 'Related_Record_ID__c',
        type: 'text'
    }
];

export default class NotificationCenter extends LightningElement {

    columns = COLUMNS;

    notifications = [];
    wiredNotificationsResult;

    recipientEmail = '';
    notificationType = '';
    message = '';
    relatedRecordId = '';

    isSending = false;
    isRefreshing = false;

    notificationOptions = [
        { label: 'Allocation Proposed', value: 'Allocation Proposed' },
        { label: 'Allocation Approved', value: 'Allocation Approved' },
        { label: 'Allocation Rejected', value: 'Allocation Rejected' },
        { label: 'Certification Expiry', value: 'Certification Expiry' },
        { label: 'Project Roll-Off', value: 'Project Roll-Off' },
        { label: 'Skill Gap Alert', value: 'Skill Gap Alert' }
    ];

    // Load notification history
    @wire(getNotifications)
    wiredNotifications(result) {

        this.wiredNotificationsResult = result;

        if (result.data) {

            this.notifications = result.data;

        } else if (result.error) {

            console.error(
                'Notification history error:',
                result.error
            );

            this.showToast(
                'Error',
                this.getErrorMessage(result.error),
                'error'
            );
        }
    }

    // Dashboard statistics
    get totalNotifications() {
        return this.notifications.length;
    }

    get sentCount() {
        return this.notifications.filter(
            item => item.Status__c === 'Sent'
        ).length;
    }

    get pendingCount() {
        return this.notifications.filter(
            item => item.Status__c === 'Pending'
        ).length;
    }

    get failedCount() {
        return this.notifications.filter(
            item => item.Status__c === 'Failed'
        ).length;
    }

    get showEmpty() {
        return this.notifications.length === 0;
    }

    get sendButtonLabel() {
        return this.isSending
            ? 'Sending...'
            : 'Send Notification';
    }

    // Form input handlers
    handleEmailChange(event) {
        this.recipientEmail = event.target.value;
    }

    handleTypeChange(event) {
        this.notificationType = event.detail.value;
    }

    handleMessageChange(event) {
        this.message = event.target.value;
    }

    handleRecordIdChange(event) {
        this.relatedRecordId = event.target.value;
    }

    // Send notification using Gmail API through Apex
    async handleSend() {

        if (this.isSending) {
            return;
        }

        const inputs = [
            ...this.template.querySelectorAll(
                'lightning-input, lightning-combobox, lightning-textarea'
            )
        ];

        const isValid = inputs.reduce((valid, input) => {

            input.reportValidity();

            return input.checkValidity() && valid;

        }, true);

        if (!isValid) {
            return;
        }

        this.isSending = true;

        try {

            const result = await sendNotification({

                recipientEmail: this.recipientEmail.trim(),

                notificationType: this.notificationType,

                message: this.message.trim(),

                relatedRecordId: this.relatedRecordId.trim()

            });

            this.showToast(
                'Email Sent',
                result || 'Gmail API accepted the notification.',
                'success'
            );

            this.handleClear();

            await refreshApex(
                this.wiredNotificationsResult
            );

        } catch (error) {

            console.error(
                'Gmail API notification error:',
                error
            );

            const errorMessage =
                this.getErrorMessage(error);

            this.showToast(
                'Notification Failed',
                errorMessage,
                'error'
            );

            // Refresh history because Apex may have logged
            // a failed notification before returning the error.
            try {

                await refreshApex(
                    this.wiredNotificationsResult
                );

            } catch (refreshError) {

                console.error(
                    'Notification history refresh error:',
                    refreshError
                );
            }

        } finally {

            this.isSending = false;
        }
    }

    // Clear form
    handleClear() {

        this.recipientEmail = '';
        this.notificationType = '';
        this.message = '';
        this.relatedRecordId = '';

        const inputs = [
            ...this.template.querySelectorAll(
                'lightning-input, lightning-combobox, lightning-textarea'
            )
        ];

        inputs.forEach(input => {
            input.value = null;
        });
    }

    // Refresh notification history
    async handleRefresh() {

        if (this.isRefreshing) {
            return;
        }

        this.isRefreshing = true;

        try {

            await refreshApex(
                this.wiredNotificationsResult
            );

            this.showToast(
                'Success',
                'Notification history refreshed.',
                'success'
            );

        } catch (error) {

            console.error(
                'Refresh error:',
                error
            );

            this.showToast(
                'Refresh Failed',
                this.getErrorMessage(error),
                'error'
            );

        } finally {

            this.isRefreshing = false;
        }
    }

    // Extract Salesforce/Apex error messages
    getErrorMessage(error) {

        if (!error) {
            return 'Unknown error occurred.';
        }

        if (error.body) {

            if (error.body.message) {
                return error.body.message;
            }

            if (error.body.pageErrors?.length) {

                return error.body.pageErrors
                    .map(item => item.message)
                    .join(', ');
            }

            if (error.body.fieldErrors) {

                return Object.values(error.body.fieldErrors)
                    .flat()
                    .map(item => item.message)
                    .join(', ');
            }

            if (Array.isArray(error.body)) {

                return error.body
                    .map(item => item.message)
                    .join(', ');
            }
        }

        return error.message ||
            'An unexpected error occurred.';
    }

    // Toast notification
    showToast(title, message, variant) {

        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant,
                mode: 'dismissible'
            })
        );
    }
}