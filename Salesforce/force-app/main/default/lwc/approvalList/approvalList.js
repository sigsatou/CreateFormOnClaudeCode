import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getPendingApprovals from '@salesforce/apex/ApprovalController.getPendingApprovals';
import getOrderDetail from '@salesforce/apex/OrderController.getOrderDetail';
import approveOrder from '@salesforce/apex/ApprovalController.approveOrder';
import rejectOrder from '@salesforce/apex/ApprovalController.rejectOrder';

export default class ApprovalList extends LightningElement {
    @track pendingOrders = [];
    selectedOrderId = null;
    @track selectedOrderDetail = null;
    isLoading = false;
    wiredApprovalsResult;

    @wire(getPendingApprovals)
    wiredApprovals(result) {
        this.wiredApprovalsResult = result;
        if (result.data) {
            this.pendingOrders = result.data.map(order => ({
                ...order,
                rowClass: order.id === this.selectedOrderId
                    ? 'slds-box slds-m-bottom_x-small slds-theme_shade'
                    : 'slds-box slds-m-bottom_x-small'
            }));
        } else if (result.error) {
            this.pendingOrders = [];
        }
    }

    get hasPendingOrders() {
        return this.pendingOrders && this.pendingOrders.length > 0;
    }

    async handleRowSelect(event) {
        const orderId = event.currentTarget.dataset.id;
        this.selectedOrderId = orderId;
        this.pendingOrders = this.pendingOrders.map(order => ({
            ...order,
            rowClass: order.id === orderId
                ? 'slds-box slds-m-bottom_x-small slds-theme_shade'
                : 'slds-box slds-m-bottom_x-small'
        }));
        this.isLoading = true;
        try {
            this.selectedOrderDetail = await getOrderDetail({ orderId });
        } catch (e) { // eslint-disable-line no-unused-vars
            this.showToast('エラー', '詳細の取得に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleApprove() {
        this.isLoading = true;
        try {
            await approveOrder({ orderId: this.selectedOrderId });
            this.showToast('成功', '受注を承認しました', 'success');
            this.selectedOrderId = null;
            this.selectedOrderDetail = null;
            await refreshApex(this.wiredApprovalsResult);
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '承認に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleReject() {
        this.isLoading = true;
        try {
            await rejectOrder({ orderId: this.selectedOrderId });
            this.showToast('成功', '受注を却下しました', 'success');
            this.selectedOrderId = null;
            this.selectedOrderDetail = null;
            await refreshApex(this.wiredApprovalsResult);
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '却下に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
