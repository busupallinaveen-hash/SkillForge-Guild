import { LightningElement, wire } from 'lwc';
import getBandwidthSummary from '@salesforce/apex/BandwidthManagementController.getBandwidthSummary';
import refreshBandwidth
    from '@salesforce/apex/BandwidthManagementController.refreshBandwidth';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

const COLUMNS = [
    {
        label: 'Consultant Name',
        fieldName: 'consultantName',
        type: 'text'
    },
    {
        label: 'Employee ID',
        fieldName: 'employeeId',
        type: 'text'
    },
    {
        label: 'Designation',
        fieldName: 'designation',
        type: 'text'
    },
    {
        label: 'Bench Status',
        fieldName: 'benchStatus',
        type: 'text'
    },
    {
        label: 'Allocated %',
        fieldName: 'allocatedBandwidth',
        type: 'percent',
        typeAttributes: {
            maximumFractionDigits: 0
        }
    },
    {
        label: 'Available %',
        fieldName: 'availableBandwidth',
        type: 'percent',
        typeAttributes: {
            maximumFractionDigits: 0
        }
    },
    {
        label: 'Active Assignments',
        fieldName: 'activeAssignments',
        type: 'number'
    }
];

export default class BandwidthManagement extends LightningElement {

    columns = COLUMNS;
    consultants = [];
    wiredResult;
    isLoading = false;
    error;

    @wire(getBandwidthSummary)
    wiredBandwidth(result) {
        this.wiredResult = result;

        if (result.data) {
            this.consultants = result.data.map(row => ({
                ...row,
                allocatedBandwidth: row.allocatedBandwidth / 100,
                availableBandwidth: row.availableBandwidth / 100
            }));
            this.error = undefined;
        } else if (result.error) {
            this.error = result.error;
            this.consultants = [];
        }
    }

    get totalConsultants() {
        return this.consultants.length;
    }

    get availableCount() {
        return this.consultants.filter(
            row => row.benchStatus === 'Available'
        ).length;
    }

    get partialCount() {
        return this.consultants.filter(
            row => row.benchStatus === 'Partially Allocated'
        ).length;
    }

    get allocatedCount() {
        return this.consultants.filter(
            row => row.benchStatus === 'Allocated'
        ).length;
    }

    get noticeCount() {
        return this.consultants.filter(
            row => row.benchStatus === 'Notice Period'
        ).length;
    }

    async handleRefresh() {
        this.isLoading = true;

        try {
            await refreshBandwidth();
            await refreshApex(this.wiredResult);

            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 'Consultant bandwidth updated successfully.',
                    variant: 'success'
                })
            );
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body?.message ||
                        'Unable to refresh consultant bandwidth.',
                    variant: 'error'
                })
            );
        } finally {
            this.isLoading = false;
        }
    }
}