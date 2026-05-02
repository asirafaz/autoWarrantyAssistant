// personAccountCard.js
import { LightningElement, api, wire, track } from 'lwc';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import { NavigationMixin } from 'lightning/navigation';

import NAME_FIELD          from '@salesforce/schema/Account.Name';
import TITLE_FIELD         from '@salesforce/schema/Account.PersonTitle';
import PHONE_FIELD         from '@salesforce/schema/Account.Phone';
import MOBILE_FIELD        from '@salesforce/schema/Account.PersonMobilePhone';
import EMAIL_FIELD         from '@salesforce/schema/Account.PersonEmail';
import BIRTHDATE_FIELD     from '@salesforce/schema/Account.PersonBirthdate';
import OWNER_NAME_FIELD    from '@salesforce/schema/Account.Owner.Name';
import TYPE_FIELD          from '@salesforce/schema/Account.Type';
import ACCT_NUM_FIELD      from '@salesforce/schema/Account.AccountNumber';
import INDUSTRY_FIELD      from '@salesforce/schema/Account.Industry';
import RATING_FIELD        from '@salesforce/schema/Account.Rating';
import DESCRIPTION_FIELD   from '@salesforce/schema/Account.Description';
import CREATED_DATE_FIELD  from '@salesforce/schema/Account.CreatedDate';
import LAST_MOD_FIELD      from '@salesforce/schema/Account.LastModifiedDate';

import MAIL_STREET_FIELD   from '@salesforce/schema/Account.PersonMailingStreet';
import MAIL_CITY_FIELD     from '@salesforce/schema/Account.PersonMailingCity';
import MAIL_STATE_FIELD    from '@salesforce/schema/Account.PersonMailingState';
import MAIL_POSTAL_FIELD   from '@salesforce/schema/Account.PersonMailingPostalCode';
import MAIL_COUNTRY_FIELD  from '@salesforce/schema/Account.PersonMailingCountry';
import OTHER_CITY_FIELD    from '@salesforce/schema/Account.PersonOtherCity';
import OTHER_STATE_FIELD   from '@salesforce/schema/Account.PersonOtherState';

const FIELDS = [
    NAME_FIELD, TITLE_FIELD, PHONE_FIELD, MOBILE_FIELD, EMAIL_FIELD,
    BIRTHDATE_FIELD, OWNER_NAME_FIELD, TYPE_FIELD, ACCT_NUM_FIELD,
    INDUSTRY_FIELD, RATING_FIELD, DESCRIPTION_FIELD, CREATED_DATE_FIELD,
    LAST_MOD_FIELD, MAIL_STREET_FIELD, MAIL_CITY_FIELD, MAIL_STATE_FIELD,
    MAIL_POSTAL_FIELD, MAIL_COUNTRY_FIELD, OTHER_CITY_FIELD, OTHER_STATE_FIELD
];

export default class PersonAccountCard extends NavigationMixin(LightningElement) {
    @api recordId;
    @track account = {};
    @track isLoading = true;
    @track error;

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredAccount({ error, data }) {
        if (data) {
            this.account = {
                Name:                    getFieldValue(data, NAME_FIELD),
                PersonTitle:             getFieldValue(data, TITLE_FIELD),
                Phone:                   getFieldValue(data, PHONE_FIELD),
                PersonMobilePhone:       getFieldValue(data, MOBILE_FIELD),
                PersonEmail:             getFieldValue(data, EMAIL_FIELD),
                PersonBirthdate:         getFieldValue(data, BIRTHDATE_FIELD),
                Owner:                 { Name: getFieldValue(data, OWNER_NAME_FIELD) },
                Type:                    getFieldValue(data, TYPE_FIELD),
                AccountNumber:           getFieldValue(data, ACCT_NUM_FIELD),
                Industry:                getFieldValue(data, INDUSTRY_FIELD),
                Rating:                  getFieldValue(data, RATING_FIELD),
                Description:             getFieldValue(data, DESCRIPTION_FIELD),
                CreatedDate:             getFieldValue(data, CREATED_DATE_FIELD),
                LastModifiedDate:        getFieldValue(data, LAST_MOD_FIELD),
                PersonMailingStreet:     getFieldValue(data, MAIL_STREET_FIELD),
                PersonMailingCity:       getFieldValue(data, MAIL_CITY_FIELD),
                PersonMailingState:      getFieldValue(data, MAIL_STATE_FIELD),
                PersonMailingPostalCode: getFieldValue(data, MAIL_POSTAL_FIELD),
                PersonMailingCountry:    getFieldValue(data, MAIL_COUNTRY_FIELD),
                PersonOtherCity:         getFieldValue(data, OTHER_CITY_FIELD),
                PersonOtherState:        getFieldValue(data, OTHER_STATE_FIELD),
            };
            this.isLoading = false;
            this.error = undefined;
        } else if (error) {
            this.error = error.body?.message || 'Error loading account.';
            this.isLoading = false;
        }
    }

    // ── Computed getters ──────────────────────────────────────────────────────

    get initials() {
        if (!this.account?.Name) return '??';
        return this.account.Name
            .split(' ')
            .slice(0, 2)
            .map(w => w[0])
            .join('')
            .toUpperCase();
    }

    get ownerInitials() {
        if (!this.account?.Owner?.Name) return '--';
        return this.account.Owner.Name
            .split(' ')
            .slice(0, 2)
            .map(w => w[0])
            .join('')
            .toUpperCase();
    }

    get mailingStreet() {
        return this.account?.PersonMailingStreet || null;
    }

    get mailingCityState() {
        const parts = [
            this.account?.PersonMailingCity,
            this.account?.PersonMailingState,
            this.account?.PersonMailingPostalCode,
        ].filter(Boolean);
        return parts.join(', ');
    }

    get otherCityState() {
        const parts = [
            this.account?.PersonOtherCity,
            this.account?.PersonOtherState,
        ].filter(Boolean);
        return parts.join(', ');
    }

    get lastModified() {
        if (!this.account?.LastModifiedDate) return '—';
        return new Date(this.account.LastModifiedDate).toLocaleDateString('en-IN', {
            day: '2-digit', month: 'short', year: 'numeric'
        });
    }

    // ── Navigation ─────────────────────────────────────────────────────────────

    handleEdit() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                actionName: 'edit',
            },
        });
    }

    handleNewClaim() {
        this[NavigationMixin.Navigate]({
            type: 'standard__objectPage',
            attributes: {
                objectApiName: 'Claim',
                actionName: 'new',
            },
            state: {
                defaultFieldValues: `AccountId=${this.recordId}`,
            },
        });
    }
}