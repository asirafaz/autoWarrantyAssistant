// accountAssetList.js
import { LightningElement, api, wire, track } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getAssetsByAccount from '@salesforce/apex/AccountAssetController.getAssetsByAccount';

const STATUS_CLASS = {
    'Purchased'  : 'status-badge status-purchased',
    'Shipped'    : 'status-badge status-shipped',
    'Installed'  : 'status-badge status-installed',
    'Registered' : 'status-badge status-registered',
    'Obsolete'   : 'status-badge status-obsolete',
};

export default class AccountAssetList extends NavigationMixin(LightningElement) {
    @api recordId;

    @track assets         = [];
    @track filteredAssets = [];
    @track isLoading      = true;
    @track error;

    @wire(getAssetsByAccount, { accountId: '$recordId' })
    wiredAssets({ data, error }) {
        if (data) {
            const today = new Date();
            this.assets = data.map(a => {
                // Compute expiry highlight
                let expiryClass = 'af-value';
                if (a.UsageEndDate) {
                    const end      = new Date(a.UsageEndDate);
                    const daysLeft = Math.ceil((end - today) / 86400000);
                    if (daysLeft < 0)   expiryClass = 'af-value text-danger';
                    else if (daysLeft <= 90) expiryClass = 'af-value text-warning';
                }
                return {
                    ...a,
                    statusClass : STATUS_CLASS[a.Status] || 'status-badge status-default',
                    expiryClass,
                };
            });
            this.filteredAssets = [...this.assets];
            this.isLoading = false;
            this.error     = undefined;
        } else if (error) {
            this.error     = error.body?.message || 'Error loading assets.';
            this.isLoading = false;
        }
    }

    // ── Getters ───────────────────────────────────────────────────────────────

    get totalCount()     { return this.assets.length || null; }
    get hasAssets()      { return this.filteredAssets.length > 0; }

    get activeCount() {
        return this.assets.filter(a => a.Status === 'Installed' || a.Status === 'Registered').length;
    }
    get installedCount() {
        return this.assets.filter(a => a.Status === 'Installed').length;
    }
    get purchasedCount() {
        return this.assets.filter(a => a.Status === 'Purchased').length;
    }

    // ── Search ────────────────────────────────────────────────────────────────

    handleSearch(event) {
        const term = (event.target.value || '').toLowerCase();
        this.filteredAssets = term
            ? this.assets.filter(a =>
                [a.Name, a.SerialNumber, a.Product2?.Name, a.Status]
                    .some(f => f?.toLowerCase().includes(term))
            )
            : [...this.assets];
    }

    // ── Navigation ────────────────────────────────────────────────────────────

    handleAssetClick(event) {
        const id = event.currentTarget.dataset.id;
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: { recordId: id, actionName: 'view' },
        });
    }
}