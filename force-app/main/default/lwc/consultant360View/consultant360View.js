import { LightningElement, api, wire } from 'lwc';
import { refreshApex } from '@salesforce/apex';
import { NavigationMixin } from 'lightning/navigation';

import getConsultantDetails from '@salesforce/apex/Consultant360Controller.getConsultantDetails';
import getConsultantSkills from '@salesforce/apex/Consultant360Controller.getConsultantSkills';
import getConsultantAssignments from '@salesforce/apex/Consultant360Controller.getConsultantAssignments';

export default class Consultant360View extends NavigationMixin(LightningElement) {

    @api recordId;

    consultant;
    skills = [];
    assignments = [];

    consultantResult;
    skillsResult;
    assignmentsResult;

    consultantError;
    skillsError;
    assignmentsError;

    consultantLoaded = false;
    skillsLoaded = false;
    assignmentsLoaded = false;

    connectedCallback() {
        console.log('Consultant 360 Record ID:', this.recordId);
    }

    // Load consultant profile
    @wire(getConsultantDetails, { recordId: '$recordId' })
    wiredConsultant(result) {
        this.consultantResult = result;

        const { data, error } = result;

        if (data) {
            console.log('CONSULTANT DATA:', JSON.stringify(data));

            this.consultant = {
                ...data,
                consultantName: data.Name,
                employeeId: data.Employee_ID__c,
                designation: data.Designation__c,
                email: data.Email__c,
                benchStatus: data.Field_Label_Data_Type_API_Name_Employee__c,
                currentBandwidth: data.Current_Bandwidth_Pct__c,
                utilization: 100 - Number(data.Current_Bandwidth_Pct__c || 0),
                rollOffDate: data.Roll_Off_Date__c,
                dailyCostRate: data.Daily_Cost_Rate__c,
                verifiedSkillCount: data.Verified_Skill_Count__c
            };

            this.consultantError = undefined;
            this.consultantLoaded = true;

        } else if (error) {
            this.logApexError('CONSULTANT', error);
            this.consultantError = error;
            this.consultantLoaded = true;
        }
    }

    // Load consultant skills
    @wire(getConsultantSkills, { recordId: '$recordId' })
    wiredSkills(result) {
        this.skillsResult = result;

        const { data, error } = result;

        if (data) {
            console.log('SKILLS WIRE DATA:', JSON.stringify(data));

            // Show verified skills only
            this.skills = data
                .filter(skill => skill.Verified__c === true)
                .map(skill => ({
                    ...skill,
                    skillName: skill.Skill_Name__c,
                    proficiencyLevel: skill.Proficiency_Level__c,
                    verified: skill.Verified__c,
                    verificationLabel: skill.Verified__c
                        ? 'Verified'
                        : 'Not Verified',
                    verificationClass: skill.Verified__c
                        ? 'verification-badge verified'
                        : 'verification-badge unverified',
                    expiryDate: skill.Expiry_Date__c,
                    expiryDisplay: this.formatDate(skill.Expiry_Date__c)
                }));

            console.log('VERIFIED SKILLS DISPLAY:', JSON.stringify(this.skills));

            this.skillsError = undefined;
            this.skillsLoaded = true;

        } else if (error) {
            this.logApexError('SKILLS', error);
            this.skillsError = error;
            this.skillsLoaded = true;
        }
    }

    // Load consultant assignments
    @wire(getConsultantAssignments, { recordId: '$recordId' })
    wiredAssignments(result) {
        this.assignmentsResult = result;

        const { data, error } = result;

        if (data) {
            console.log('ASSIGNMENTS WIRE DATA:', JSON.stringify(data));

            this.assignments = data.map(item => ({
                ...item,
                assignmentName: item.Name,
                allocationPercentage: item.Allocation_Percentage__c,
                startDate: item.Start_Date__c,
                endDate: item.End_Date__c,
                billableRate: item.Billable_Rate__c,
                assignmentStatus: item.Assignment_Status__c,

                roleTitle: item.Role_Requisition__r
                    ? item.Role_Requisition__r.Role_Title__c
                    : 'Not specified',

                projectName: item.Role_Requisition__r?.Client_Engagement__r
                    ? item.Role_Requisition__r.Client_Engagement__r.Name
                    : 'Not specified',

                startDateDisplay: this.formatDate(item.Start_Date__c),
                endDateDisplay: this.formatDate(item.End_Date__c),

                statusClass: this.getAssignmentStatusClass(
                    item.Assignment_Status__c
                )
            }));

            this.assignmentsError = undefined;
            this.assignmentsLoaded = true;

        } else if (error) {
            this.logApexError('ASSIGNMENTS', error);
            this.assignmentsError = error;
            this.assignmentsLoaded = true;
        }
    }

    // Detailed Apex error logging
    logApexError(section, error) {
        console.error(`${section} ERROR DETAILS:`, JSON.stringify(error, null, 2));

        console.error(
            `${section} ERROR MESSAGE:`,
            error?.body?.message || error?.message || 'Unknown error'
        );

        console.error(
            `${section} PAGE ERRORS:`,
            error?.body?.pageErrors
        );

        console.error(
            `${section} FIELD ERRORS:`,
            error?.body?.fieldErrors
        );

        console.error(
            `${section} STATUS:`,
            error?.status
        );
    }

    get isLoading() {
        return !(
            this.consultantLoaded &&
            this.skillsLoaded &&
            this.assignmentsLoaded
        );
    }

    get hasError() {
        return !!(
            this.consultantError ||
            this.skillsError ||
            this.assignmentsError
        );
    }

    get errorMessage() {
        const error =
            this.consultantError ||
            this.skillsError ||
            this.assignmentsError;

        return error?.body?.message ||
            'Unable to load consultant information. Check record access and field permissions.';
    }

    get initials() {
        if (!this.consultant?.consultantName) {
            return 'C';
        }

        return this.consultant.consultantName
            .split(' ')
            .filter(Boolean)
            .slice(0, 2)
            .map(part => part.charAt(0).toUpperCase())
            .join('');
    }

    get statusClass() {
        const classes = {
            'Available': 'status-badge available',
            'Partially Allocated': 'status-badge partial',
            'Allocated': 'status-badge allocated',
            'Notice Period': 'status-badge notice'
        };

        return classes[this.consultant?.benchStatus] || 'status-badge';
    }

    get bandwidthStyle() {
        return `width: ${this.toPercent(this.consultant?.currentBandwidth)}%`;
    }

    get utilizationStyle() {
        return `width: ${this.toPercent(this.consultant?.utilization)}%`;
    }

    get hasSkills() {
        return this.skills.length > 0;
    }

    get hasAssignments() {
        return this.assignments.length > 0;
    }

    get rollOffDisplay() {
        return this.formatDate(this.consultant?.rollOffDate);
    }

    toPercent(value) {
        return Math.max(0, Math.min(100, Number(value || 0)));
    }

    formatDate(value) {
        if (!value) {
            return 'Not specified';
        }

        const date = new Date(`${value}T00:00:00`);

        if (Number.isNaN(date.getTime())) {
            return 'Not specified';
        }

        return new Intl.DateTimeFormat('en-IN', {
            day: '2-digit',
            month: 'short',
            year: 'numeric'
        }).format(date);
    }

    getAssignmentStatusClass(status) {
        const classes = {
            'Proposed': 'assignment-status proposed',
            'Approved': 'assignment-status approved',
            'Active': 'assignment-status active',
            'Rolled Off': 'assignment-status rolled-off',
            'Rejected': 'assignment-status rejected'
        };

        return classes[status] || 'assignment-status';
    }

    openFullRecord() {
        if (!this.recordId) {
            return;
        }

        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                objectApiName: 'Consultant_Profile__c',
                actionName: 'view'
            }
        });
    }

    @api
    async refreshData() {
        const refreshes = [
            this.consultantResult,
            this.skillsResult,
            this.assignmentsResult
        ].filter(Boolean);

        await Promise.all(
            refreshes.map(item => refreshApex(item))
        );
    }
}