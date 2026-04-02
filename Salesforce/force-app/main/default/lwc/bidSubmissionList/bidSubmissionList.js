import { LightningElement, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getBidSubmissions from '@salesforce/apex/BidSubmissionController.getBidSubmissions';
import deleteBidSubmission from '@salesforce/apex/BidSubmissionController.deleteBidSubmission';

export default class BidSubmissionList extends LightningElement {
    currentView = 'list';
    selectedBidSubmissionId = null;
    statusFilter = '';
    bidSubmissions = [];
    wiredResult;

    statusOptions = [
        { label: 'すべて', value: '' },
        { label: '作成中', value: '作成中' },
        { label: 'チェック済', value: 'チェック済' },
        { label: '提出済', value: '提出済' }
    ];

    get isListView() {
        return this.currentView === 'list';
    }

    get isEntryView() {
        return this.currentView === 'entry';
    }

    get hasBidSubmissions() {
        return this.bidSubmissions && this.bidSubmissions.length > 0;
    }

    @wire(getBidSubmissions, { statusFilter: '$statusFilter' })
    wiredBidSubmissions(result) {
        this.wiredResult = result;
        if (result.data) {
            this.bidSubmissions = result.data;
        } else if (result.error) {
            this.bidSubmissions = [];
        }
    }

    handleStatusFilterChange(event) {
        this.statusFilter = event.detail.value;
    }

    handleNewBidSubmission() {
        this.selectedBidSubmissionId = null;
        this.currentView = 'entry';
    }

    handleRowClick(event) {
        this.selectedBidSubmissionId = event.currentTarget.dataset.id;
        this.currentView = 'entry';
    }

    async handleDelete(event) {
        event.stopPropagation();
        const bidId = event.currentTarget.dataset.id;
        try {
            await deleteBidSubmission({ bidSubmissionId: bidId });
            this.showToast('成功', '入札提出を削除しました', 'success');
            await refreshApex(this.wiredResult);
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '削除に失敗しました', 'error');
        }
    }

    handleBack() {
        this.currentView = 'list';
        this.selectedBidSubmissionId = null;
        refreshApex(this.wiredResult);
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
