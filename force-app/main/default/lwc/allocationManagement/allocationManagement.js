import { LightningElement, wire } from 'lwc';
import getInitialData from '@salesforce/apex/AllocationManagementController.getInitialData';

import createAllocation from '@salesforce/apex/AllocationManagementController.createAllocation';

import { refreshApex } from '@salesforce/apex';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class AllocationManagement extends LightningElement {

    consultants = [];
    requisitions = [];

    consultantId = '';
    requisitionId = '';

    allocationPercentage = '';
    billableRate = '';
    startDate = '';
    endDate = '';

    isLoading = true;
    isSubmitting = false;
    errorMessage;

    wiredDataResult;

    @wire(getInitialData)
    wiredInitialData(result) {

        this.wiredDataResult = result;

        const { data, error } = result;

        if (data) {
            this.consultants = data.consultants || [];
            this.requisitions = data.requisitions || [];
            this.errorMessage = undefined;
            this.isLoading = false;

        } else if (error) {
            this.errorMessage =
                error.body?.message || 'Unable to load allocation data.';

            this.isLoading = false;
            console.error('ALLOCATION DATA ERROR:', error);
        }
    }

    get consultantOptions() {
        return this.consultants.map(item => ({
            label: `${item.Name} - ${item.Designation__c || 'Consultant'}`,
            value: item.Id
        }));
    }

    get requisitionOptions() {
        return this.requisitions.map(item => ({
            label: `${item.Role_Title__c || item.Name} - ${item.Primary_Skill__c || 'No skill specified'}`,
            value: item.Id
        }));
    }

    get selectedConsultant() {
        return this.consultants.find(
            item => item.Id === this.consultantId
        );
    }

    get selectedRequisition() {
        return this.requisitions.find(
            item => item.Id === this.requisitionId
        );
    }

    get hasConsultants() {
        return this.consultants.length > 0;
    }

    get consultantCount() {
        return this.consultants.length;
    }

    get requisitionCount() {
        return this.requisitions.length;
    }

    handleConsultantChange(event) {
        this.consultantId = event.detail.value;
    }

    handleRequisitionChange(event) {
        this.requisitionId = event.detail.value;
    }

    handlePercentageChange(event) {
        this.allocationPercentage = event.detail.value;
    }

    handleRateChange(event) {
        this.billableRate = event.detail.value;
    }

    handleStartDateChange(event) {
        this.startDate = event.detail.value;
    }

    handleEndDateChange(event) {
        this.endDate = event.detail.value;
    }

    async handleSubmit() {

        const fields = [
            ...this.template.querySelectorAll(
                'lightning-input, lightning-combobox'
            )
        ];

        const valid = fields.reduce(
            (result, field) => {
                field.reportValidity();
                return result && field.checkValidity();
            },
            true
        );

        if (!valid) {
            return;
        }

        if (this.endDate < this.startDate) {
            this.showToast(
                'Invalid Dates',
                'End date must be on or after start date.',
                'error'
            );
            return;
        }

        this.isSubmitting = true;
        this.errorMessage = undefined;

        try {

            const message = await createAllocation({
                consultantId: this.consultantId,
                requisitionId: this.requisitionId,
                allocationPercentage:
                    Number(this.allocationPercentage),
                startDate: this.startDate,
                endDate: this.endDate,
                billableRate: this.billableRate === ''
                    ? null
                    : Number(this.billableRate)
            });

            this.showToast(
                'Success',
                message,
                'success'
            );

            this.handleReset();

            await refreshApex(this.wiredDataResult);

        } catch (error) {

            this.errorMessage =
                error.body?.message ||
                error.message ||
                'Unable to create allocation.';

            this.showToast(
                'Allocation Failed',
                this.errorMessage,
                'error'
            );

            console.error('ALLOCATION SUBMISSION ERROR:', error);

        } finally {
            this.isSubmitting = false;
        }
    }

    handleReset() {
        this.consultantId = '';
        this.requisitionId = '';
        this.allocationPercentage = '';
        this.billableRate = '';
        this.startDate = '';
        this.endDate = '';
    }

    async handleRefresh() {
        this.isLoading = true;

        try {
            await refreshApex(this.wiredDataResult);
        } catch (error) {
            this.showToast(
                'Refresh Failed',
                error.body?.message || error.message,
                'error'
            );
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}