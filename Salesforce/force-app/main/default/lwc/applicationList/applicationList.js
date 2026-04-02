import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getApplications from '@salesforce/apex/ApplicationController.getApplications';

export default class ApplicationList extends LightningElement {
    currentView = 'list';
    selectedApplicationId = null;
    statusFilter = '';
    applications = [];
    wiredResult;

    statusOptions = [
        { label: '全て', value: '' },
        { label: '作成中', value: '作成中' },
        { label: '申請中', value: '申請中' },
        { label: '承認済み', value: '承認済み' }
    ];

    get isListView() {
        return this.currentView === 'list';
    }

    get isEntryView() {
        return this.currentView === 'entry';
    }

    get hasRecords() {
        return this.applications && this.applications.length > 0;
    }

    get effectiveFilter() {
        return this.statusFilter || null;
    }

    @wire(getApplications, { statusFilter: '$effectiveFilter' })
    wiredApplications(result) {
        this.wiredResult = result;
        if (result.data) {
            this.applications = result.data;
        } else if (result.error) {
            this.applications = [];
            this.dispatchEvent(new ShowToastEvent({
                title: 'エラー',
                message: result.error.body ? result.error.body.message : 'データの取得に失敗しました',
                variant: 'error'
            }));
        }
    }

    handleFilterChange(event) {
        this.statusFilter = event.detail.value;
    }

    handleNewClick() {
        this.selectedApplicationId = null;
        this.currentView = 'entry';
    }

    handleRowClick(event) {
        this.selectedApplicationId = event.currentTarget.dataset.id;
        this.currentView = 'entry';
    }

    handleBack() {
        this.currentView = 'list';
        this.selectedApplicationId = null;
        refreshApex(this.wiredResult);
    }
}
