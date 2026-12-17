import { LightningElement, wire } from 'lwc';
import getAllocations from '@salesforce/apex/AllocationApprovalController.getAllocations';
import updateAllocationStatus from '@salesforce/apex/AllocationApprovalController.updateAllocationStatus';

import { refreshApex } from '@salesforce/apex';

import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class AllocationApproval extends LightningElement {

    allocations = [];
    selectedStatus = 'All';

    isLoading = true;
    isSubmitting = false;
    errorMessage;

    wiredAllocationsResult;

    @wire(getAllocations)
    wiredAllocations(result) {

        this.wiredAllocationsResult = result;

        const { data, error } = result;

        if (data) {

            this.allocations = data.map(item => {

                const isProposed =
                    item.Assignment_Status__c === 'Proposed';

                return {
                    ...item,
                    consultantName:
                        item.Consultant_Profile__r?.Name || 'Unknown',
                    roleTitle:
                        item.Role_Requisition__r?.Role_Title__c ||
                        item.Role_Requisition__r?.Name ||
                        'Unknown',
                    isProposed,
                    statusClass: this.getStatusClass(
                        item.Assignment_Status__c
                    )
                };
            });

            this.errorMessage = undefined;
            this.isLoading = false;

        } else if (error) {

            this.errorMessage =
                error.body?.message ||
                'Unable to load allocation requests.';

            this.isLoading = false;

            console.error('ALLOCATION APPROVAL ERROR:', error);
        }
    }

    get statusOptions() {
        return [
            { label: 'All Requests', value: 'All' },
            { label: 'Proposed', value: 'Proposed' },
            { label: 'Approved', value: 'Approved' },
            { label: 'Active', value: 'Active' },
            { label: 'Rejected', value: 'Rejected' },
            { label: 'Rolled Off', value: 'Rolled Off' }
        ];
    }

    get filteredAllocations() {

        if (this.selectedStatus === 'All') {
            return this.allocations;
        }

        return this.allocations.filter(
            item => item.Assignment_Status__c === this.selectedStatus
        );
    }

    get totalCount() {
        return this.allocations.length;
    }

    get proposedCount() {
        return this.countByStatus('Proposed');
    }

    get approvedCount() {
        return this.countByStatus('Approved');
    }

    get rejectedCount() {
        return this.countByStatus('Rejected');
    }

    get hasAllocations() {
        return this.filteredAllocations.length > 0;
    }

    countByStatus(status) {
        return this.allocations.filter(
            item => item.Assignment_Status__c === status
        ).length;
    }

    getStatusClass(status) {

        const classes = {
            Proposed: 'status proposed-status',
            Approved: 'status approved-status',
            Active: 'status active-status',
            Rejected: 'status rejected-status',
            'Rolled Off': 'status rolledoff-status'
        };

        return classes[status] || 'status';
    }

    handleStatusChange(event) {
        this.selectedStatus = event.detail.value;
    }

    async handleDecision(event) {

        const allocationId = event.currentTarget.dataset.id;
        const newStatus = event.currentTarget.dataset.status;

        if (!allocationId || !newStatus) {
            return;
        }

        this.isSubmitting = true;

        try {

            const message = await updateAllocationStatus({
                allocationId,
                newStatus
            });

            this.showToast(
                'Success',
                message,
                'success'
            );

            await refreshApex(this.wiredAllocationsResult);

        } catch (error) {

            const message =
                error.body?.message ||
                error.message ||
                'Unable to update allocation status.';

            this.showToast(
                'Update Failed',
                message,
                'error'
            );

            console.error('STATUS UPDATE ERROR:', error);

        } finally {
            this.isSubmitting = false;
        }
    }

    async handleRefresh() {

        this.isLoading = true;

        try {
            await refreshApex(this.wiredAllocationsResult);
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