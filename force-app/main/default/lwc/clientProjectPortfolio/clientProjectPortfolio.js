import { LightningElement, wire } from 'lwc';
import getProjects from '@salesforce/apex/ClientProjectPortfolioController.getProjects';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';

export default class ClientProjectPortfolio
    extends NavigationMixin(LightningElement) {

    projects = [];
    searchTerm = '';
    selectedStatus = 'All';

    isLoading = true;
    errorMessage;

    wiredProjectsResult;

    @wire(getProjects)
    wiredProjects(result) {

        this.wiredProjectsResult = result;

        const { data, error } = result;

        if (data) {

            this.projects = data.map(project => ({
                ...project,

                clientName: project.Account__r?.Name || 'Not Assigned',

                formattedBudget:
                    this.formatCurrency(project.Budget_USD__c),

                statusClass:
                    this.getStatusClass(project.Status__c)
            }));

            this.errorMessage = undefined;
            this.isLoading = false;

        } else if (error) {

            this.errorMessage =
                error.body?.message || 'Unable to load projects.';

            this.isLoading = false;

            console.error('PROJECT PORTFOLIO ERROR:', error);
        }
    }

    formatCurrency(value) {

        if (value === null || value === undefined) {
            return '$0';
        }

        return new Intl.NumberFormat('en-US', {
            style: 'currency',
            currency: 'USD',
            maximumFractionDigits: 0
        }).format(value);
    }

    get totalProjects() {
        return this.projects.length;
    }

    get activeProjects() {
        return this.projects.filter(
            project => project.Status__c === 'Active'
        ).length;
    }

    get totalClients() {

        return new Set(
            this.projects
                .map(project => project.Account__c)
                .filter(Boolean)
        ).size;
    }

    get totalBudget() {

        return this.projects.reduce(
            (total, project) =>
                total + (Number(project.Budget_USD__c) || 0),
            0
        );
    }

    get formattedBudget() {
        return this.formatCurrency(this.totalBudget);
    }

    get statusOptions() {

        const statuses = [
            ...new Set(
                this.projects
                    .map(project => project.Status__c)
                    .filter(Boolean)
            )
        ];

        return [
            { label: 'All Statuses', value: 'All' },
            ...statuses.map(status => ({
                label: status,
                value: status
            }))
        ];
    }

    get filteredProjects() {

        let result = [...this.projects];

        if (this.searchTerm) {

            const search = this.searchTerm.toLowerCase();

            result = result.filter(project =>
                (project.Name || '').toLowerCase().includes(search) ||
                (project.Project_Code__c || '').toLowerCase().includes(search) ||
                (project.clientName || '').toLowerCase().includes(search)
            );
        }

        if (this.selectedStatus !== 'All') {
            result = result.filter(
                project => project.Status__c === this.selectedStatus
            );
        }

        return result;
    }

    get hasProjects() {
        return this.filteredProjects.length > 0;
    }

    getStatusClass(status) {

        const classes = {
            Active: 'status active',
            Completed: 'status completed',
            Planned: 'status planned',
            'On Hold': 'status on-hold'
        };

        return classes[status] || 'status';
    }

    handleSearch(event) {
        this.searchTerm = event.target.value || '';
    }

    handleStatusChange(event) {
        this.selectedStatus = event.detail.value;
    }

    handleViewProject(event) {

        const recordId = event.currentTarget.dataset.id;

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId,
                objectApiName: 'Client_Engagement__c',
                actionName: 'view'
            }
        });
    }

    async handleRefresh() {

        this.isLoading = true;

        try {
            await refreshApex(this.wiredProjectsResult);
        } catch (error) {
            this.errorMessage =
                error.body?.message || 'Refresh failed.';
        } finally {
            this.isLoading = false;
        }
    }
}