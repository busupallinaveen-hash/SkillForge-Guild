import { LightningElement, wire } from 'lwc';

import getOpenRequisitionMatches from '@salesforce/apex/SmartTalentMatchingController.getOpenRequisitionMatches';

import { refreshApex } from '@salesforce/apex';

export default class SmartTalentMatching extends LightningElement {

    requisitions = [];
    errorMessage;
    isLoading = true;
    wiredResult;

    @wire(getOpenRequisitionMatches)
    wiredMatches(result) {

        this.wiredResult = result;

        const { data, error } = result;

        if (data) {
            this.requisitions = data.map(req => ({
                ...req,
                hasCandidates: req.candidates &&
                    req.candidates.length > 0
            }));

            this.errorMessage = undefined;
            this.isLoading = false;

            console.log('Talent matches:', data);

        } else if (error) {

            this.errorMessage =
                error.body?.message || 'Unable to load talent matches.';

            this.isLoading = false;

            console.error('Talent matching error:', error);
        }
    }

    get hasRequisitions() {
        return this.requisitions.length > 0;
    }

    async handleRefresh() {

        this.isLoading = true;

        try {
            await refreshApex(this.wiredResult);
        } catch (error) {
            this.errorMessage =
                error.body?.message || 'Refresh failed.';
            console.error(error);
        } finally {
            this.isLoading = false;
        }
    }
}