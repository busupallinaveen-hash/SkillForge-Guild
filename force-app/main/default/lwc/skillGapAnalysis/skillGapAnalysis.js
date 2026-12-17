import { LightningElement, wire } from 'lwc';
import getSkillGapAnalysis from '@salesforce/apex/SkillGapAnalysisController.getSkillGapAnalysis';
import { refreshApex } from '@salesforce/apex';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class SkillGapAnalysis extends LightningElement {

    rows = [];

    consultantsAnalyzed = 0;
    totalSkillGaps = 0;
    verifiedSkillCount = 0;
    expiredCertificationCount = 0;

    searchTerm = '';
    gapFilter = 'All';

    isLoading = true;
    errorMessage;

    wiredAnalysisResult;

    @wire(getSkillGapAnalysis)
    wiredAnalysis(result) {

        this.wiredAnalysisResult = result;

        const { data, error } = result;

        if (data) {

            this.consultantsAnalyzed = data.consultantsAnalyzed || 0;
            this.totalSkillGaps = data.totalSkillGaps || 0;
            this.verifiedSkillCount = data.verifiedSkillCount || 0;
            this.expiredCertificationCount =
                data.expiredCertificationCount || 0;

            this.rows = (data.rows || []).map((row, index) => ({
                ...row,
                rowId: `${row.consultantId}-${row.requisitionId}-${index}`
            }));

            this.errorMessage = undefined;
            this.isLoading = false;

        } else if (error) {

            this.errorMessage =
                error.body?.message ||
                'Unable to load skill gap analysis.';

            this.isLoading = false;

            console.error('SKILL GAP ANALYSIS ERROR:', error);
        }
    }

    get gapOptions() {
        return [
            { label: 'All Records', value: 'All' },
            { label: 'With Skill Gaps', value: 'Gaps' },
            { label: 'Fully Matched', value: 'Matched' },
            { label: 'Expired Certifications', value: 'Expired' },
            { label: 'Unverified Certifications', value: 'Unverified' }
        ];
    }

    get filteredRows() {

        let result = [...this.rows];

        if (this.searchTerm) {

            const search = this.searchTerm.toLowerCase();

            result = result.filter(row =>
                (row.consultantName || '').toLowerCase().includes(search) ||
                (row.employeeId || '').toLowerCase().includes(search) ||
                (row.roleTitle || '').toLowerCase().includes(search)
            );
        }

        switch (this.gapFilter) {

            case 'Gaps':
                result = result.filter(row =>
                    row.missingSkillCount > 0
                );
                break;

            case 'Matched':
                result = result.filter(row =>
                    row.missingSkillCount === 0
                );
                break;

            case 'Expired':
                result = result.filter(row =>
                    row.expiredBadgeCount > 0
                );
                break;

            case 'Unverified':
                result = result.filter(row =>
                    row.unverifiedBadgeCount > 0
                );
                break;

            default:
                break;
        }

        return result;
    }

    get hasRows() {
        return this.filteredRows.length > 0;
    }

    handleSearch(event) {
        this.searchTerm = event.target.value || '';
    }

    handleGapFilter(event) {
        this.gapFilter = event.detail.value;
    }

    async handleRefresh() {

        this.isLoading = true;

        try {

            await refreshApex(this.wiredAnalysisResult);

            this.showToast(
                'Success',
                'Skill analysis refreshed successfully.',
                'success'
            );

        } catch (error) {

            this.errorMessage =
                error.body?.message || 'Refresh failed.';

            this.showToast(
                'Refresh Failed',
                this.errorMessage,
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