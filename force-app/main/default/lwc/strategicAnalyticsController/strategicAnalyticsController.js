import { LightningElement, wire } from 'lwc';
import getAnalytics from '@salesforce/apex/StrategicAnalyticsController.getAnalytics';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
export default class StrategicAnalytics extends LightningElement {
    analytics = {};
    wiredAnalyticsResult;
    isLoading = false;

    @wire(getAnalytics)
    wiredAnalytics(result) {
        this.wiredAnalyticsResult = result;

        if (result.data) {
            this.analytics = result.data;
        } else if (result.error) {
            this.showToast(
                'Error',
                'Unable to load strategic analytics.',
                'error'
            );
        }
    }

    get averageUtilizationDisplay() {
        return Number(
            this.analytics.averageUtilization || 0
        ).toFixed(1);
    }

    get benchCostDisplay() {
        return new Intl.NumberFormat('en-IN', {
            style: 'currency',
            currency: 'INR',
            maximumFractionDigits: 0
        }).format(this.analytics.estimatedDailyBenchCost || 0);
    }

    get projectBudgetDisplay() {
        return new Intl.NumberFormat('en-IN', {
            style: 'currency',
            currency: 'USD',
            maximumFractionDigits: 0
        }).format(this.analytics.totalProjectBudget || 0);
    }

    async handleRefresh() {
        this.isLoading = true;

        try {
            await refreshApex(this.wiredAnalyticsResult);

            this.showToast(
                'Success',
                'Analytics dashboard refreshed.',
                'success'
            );
        } catch (error) {
            this.showToast(
                'Error',
                'Unable to refresh analytics.',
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