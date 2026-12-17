import { LightningElement, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';

import getDashboardMetrics from '@salesforce/apex/RMGCommandCenterController.getDashboardMetrics';
import getConsultants from '@salesforce/apex/RMGCommandCenterController.getConsultants';
import getAllocationDistribution from '@salesforce/apex/RMGCommandCenterController.getAllocationDistribution';
import getRequisitionPriority from '@salesforce/apex/RMGCommandCenterController.getRequisitionPriority';

export default class RmgCommandCenter extends NavigationMixin(LightningElement) {

    metrics;
    consultants = [];
    allocationData = [];
    priorityData = [];

    metricsResult;
    consultantsResult;
    allocationResult;
    priorityResult;

    metricsError;
    consultantsError;
    allocationError;
    priorityError;

    searchKey = '';
    statusFilter = '';
    isLoading = true;

    statusOptions = [
        { label: 'All Statuses', value: '' },
        { label: 'Available', value: 'Available' },
        { label: 'Partially Allocated', value: 'Partially Allocated' },
        { label: 'Allocated', value: 'Allocated' },
        { label: 'Notice Period', value: 'Notice Period' }
    ];

    // Dashboard metrics
    @wire(getDashboardMetrics)
    wiredMetrics(result) {
        this.metricsResult = result;

        const { data, error } = result;

        if (data) {
            this.metrics = data;
            this.metricsError = undefined;
        } else if (error) {
            this.metricsError = error;
            this.metrics = undefined;
        }

        this.updateLoading();
    }

    // Consultant directory
    @wire(getConsultants)
    wiredConsultants(result) {
        this.consultantsResult = result;

        const { data, error } = result;

        if (data) {
            this.consultants = data.map(item => ({
                ...item,
                statusClass: this.getStatusClass(item.benchStatus),
                recordUrl: `/lightning/r/Consultant_Profile__c/${item.recordId}/view`,
                barStyle: `width: ${this.toPercent(item.utilization)}%`
            }));

            this.consultantsError = undefined;
        } else if (error) {
            this.consultants = [];
            this.consultantsError = error;
        }

        this.updateLoading();
    }

    // Allocation chart
    @wire(getAllocationDistribution)
    wiredAllocation(result) {
        this.allocationResult = result;

        const { data, error } = result;

        if (data) {
            this.allocationData = data;
            this.allocationError = undefined;
        } else if (error) {
            this.allocationData = [];
            this.allocationError = error;
        }

        this.updateLoading();
    }

    // Requisition priority chart
    @wire(getRequisitionPriority)
    wiredPriority(result) {
        this.priorityResult = result;

        const { data, error } = result;

        if (data) {
            const maxValue = Math.max(
                1,
                ...data.map(item => Number(item.value || 0))
            );

            this.priorityData = data.map(item => ({
                ...item,
                barStyle: `width: ${(Number(item.value || 0) / maxValue) * 100}%`
            }));

            this.priorityError = undefined;
        } else if (error) {
            this.priorityData = [];
            this.priorityError = error;
        }

        this.updateLoading();
    }

    // Loading state
    updateLoading() {
        this.isLoading = !(
            this.metricsResult &&
            this.consultantsResult &&
            this.allocationResult &&
            this.priorityResult
        );
    }

    // Safe percentage conversion
    toPercent(value) {
        const number = Number(value || 0);
        return Math.max(0, Math.min(100, number));
    }

    // Status badge styling
    getStatusClass(status) {
        const classes = {
            'Available': 'status-badge available',
            'Partially Allocated': 'status-badge partial',
            'Allocated': 'status-badge allocated',
            'Notice Period': 'status-badge notice'
        };

        return classes[status] || 'status-badge';
    }

    // Error handling
    get hasError() {
        return !!(
            this.metricsError ||
            this.consultantsError ||
            this.allocationError ||
            this.priorityError
        );
    }

    get errorMessage() {
        const error =
            this.metricsError ||
            this.consultantsError ||
            this.allocationError ||
            this.priorityError;

        return error?.body?.message ||
            'Unable to load dashboard. Check Apex access and field permissions.';
    }

    // Average utilization
    get formattedUtilization() {
        const value = this.metrics?.averageUtilization;

        if (value === null || value === undefined) {
            return '0.00';
        }

        return Number(value).toFixed(2);
    }

    // Search and status filter
    handleSearch(event) {
        this.searchKey = event.target.value || '';
    }

    handleStatusFilter(event) {
        this.statusFilter = event.detail.value;
    }

    get filteredConsultants() {
        const search = this.searchKey.trim().toLowerCase();

        return this.consultants.filter(item => {

            const matchesSearch =
                !search ||
                (item.consultantName || '').toLowerCase().includes(search) ||
                (item.employeeId || '').toLowerCase().includes(search) ||
                (item.designation || '').toLowerCase().includes(search);

            const matchesStatus =
                !this.statusFilter ||
                item.benchStatus === this.statusFilter;

            return matchesSearch && matchesStatus;
        });
    }

    get consultantCount() {
        return this.filteredConsultants.length;
    }

    get hasNoConsultants() {
        return this.consultants.length > 0 &&
            this.filteredConsultants.length === 0;
    }

    // Allocation donut chart
    get donutStyle() {
        const colors = {
            'Available': '#22b573',
            'Partially Allocated': '#f5a623',
            'Allocated': '#2684ff',
            'Notice Period': '#9564e8'
        };

        const total = this.allocationData.reduce(
            (sum, item) => sum + Number(item.value || 0),
            0
        );

        if (total === 0) {
            return 'background: #e9eef5;';
        }

        let current = 0;

        const sections = this.allocationData.map(item => {
            const start = current;
            current += (Number(item.value || 0) / total) * 100;

            const color = colors[item.label] || '#94a3b8';

            return `${color} ${start}% ${current}%`;
        });

        return `background: conic-gradient(${sections.join(', ')});`;
    }

    // Donut legend
    get allocationLegend() {
        const colors = {
            'Available': '#22b573',
            'Partially Allocated': '#f5a623',
            'Allocated': '#2684ff',
            'Notice Period': '#9564e8'
        };

        const total = this.allocationData.reduce(
            (sum, item) => sum + Number(item.value || 0),
            0
        );

        return this.allocationData.map(item => ({
            ...item,
            colorStyle: `background-color: ${colors[item.label] || '#94a3b8'}`,
            percentage: total > 0
                ? ((Number(item.value || 0) / total) * 100).toFixed(2)
                : '0.00'
        }));
    }

    // Current utilization by consultant
    get utilizationBars() {
        return this.consultants.slice(0, 7).map(item => ({
            ...item,
            barStyle: `width: ${this.toPercent(item.utilization)}%`
        }));
    }

    // Navigate to consultant
    openConsultant(event) {
        const recordId = event.currentTarget.dataset.id;

        if (!recordId) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: recordId,
                objectApiName: 'Consultant_Profile__c',
                actionName: 'view'
            }
        });
    }

    // View all consultants
    openAllConsultants() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Consultant_Profile__c',
                actionName: 'list'
            }
        });
    }

    // Refresh all dashboard data
    async refreshDashboard() {
        this.isLoading = true;

        try {
            await Promise.all([
                refreshApex(this.metricsResult),
                refreshApex(this.consultantsResult),
                refreshApex(this.allocationResult),
                refreshApex(this.priorityResult)
            ]);
        } catch (error) {
            this.metricsError = error;
        } finally {
            this.isLoading = false;
        }
    }
}