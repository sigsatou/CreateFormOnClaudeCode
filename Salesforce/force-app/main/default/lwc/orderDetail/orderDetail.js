import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getOrderDetail from '@salesforce/apex/OrderController.getOrderDetail';
import createChangeRequest from '@salesforce/apex/OrderController.createChangeRequest';
import respondDeliveryApproval from '@salesforce/apex/PurchaseController.respondDeliveryApproval';

export default class OrderDetail extends LightningElement {
    @api orderId;
    @track orderDetail = null;
    isLoading = false;
    showCancelModal = false;
    cancelReason = '';

    connectedCallback() {
        this.loadOrderDetail();
    }

    async loadOrderDetail() {
        if (!this.orderId) return;
        this.isLoading = true;
        try {
            this.orderDetail = await getOrderDetail({ orderId: this.orderId });
        } catch (e) { // eslint-disable-line no-unused-vars
            this.showToast('エラー', '受注詳細の取得に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    get hasDetail() {
        return this.orderDetail != null;
    }

    get header() {
        return this.orderDetail ? this.orderDetail.header : {};
    }

    get items() {
        if (!this.orderDetail || !this.orderDetail.items) return [];
        return this.orderDetail.items.map(item => ({
            ...item,
            showApprovalButtons: item.deliveryApproval === '承認待ち',
            priceClass: item.priceDiscrepancy ? 'slds-text-color_error' : '',
            dateClass: item.deliveryDateChanged ? 'slds-text-color_error' : ''
        }));
    }

    get hasItems() {
        return this.items && this.items.length > 0;
    }

    get isEditable() {
        const status = this.header.status;
        return status === '下書き' || status === '却下';
    }

    get canChange() {
        const status = this.header.status;
        return status === '承認済み' || status === '発注処理中' || status === '発注済み';
    }

    get canCancel() {
        const status = this.header.status;
        return status !== '完了' && status !== 'キャンセル';
    }

    get hasDeliveryApprovalItems() {
        return this.items.some(item => item.deliveryApproval === '承認待ち');
    }

    get formattedTotalAmount() {
        return this.header.totalAmount;
    }

    get isChangeOrder() {
        return this.header.changeType != null;
    }

    handleBack() {
        this.dispatchEvent(new CustomEvent('back'));
    }

    handleEdit() {
        this.dispatchEvent(new CustomEvent('edit', {
            detail: { orderId: this.orderId }
        }));
    }

    async handleChangeRequest() {
        this.isLoading = true;
        try {
            const newOrderId = await createChangeRequest({
                originalOrderId: this.orderId,
                changeType: '変更',
                changeReason: ''
            });
            this.showToast('成功', '変更申請を作成しました', 'success');
            this.dispatchEvent(new CustomEvent('edit', {
                detail: { orderId: newOrderId }
            }));
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '変更申請の作成に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleOpenCancelModal() {
        this.showCancelModal = true;
        this.cancelReason = '';
    }

    handleCloseCancelModal() {
        this.showCancelModal = false;
    }

    handleCancelReasonChange(event) {
        this.cancelReason = event.target.value;
    }

    async handleCancelRequest() {
        if (!this.cancelReason) {
            this.showToast('エラー', 'キャンセル理由を入力してください', 'error');
            return;
        }
        this.isLoading = true;
        this.showCancelModal = false;
        try {
            await createChangeRequest({
                originalOrderId: this.orderId,
                changeType: 'キャンセル',
                changeReason: this.cancelReason
            });
            this.showToast('成功', 'キャンセル申請を作成しました', 'success');
            this.dispatchEvent(new CustomEvent('back'));
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : 'キャンセル申請に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleDeliveryResponse(event) {
        const itemId = event.currentTarget.dataset.id;
        const response = event.currentTarget.dataset.response;
        this.isLoading = true;
        try {
            await respondDeliveryApproval({
                orderItemId: itemId,
                response: response
            });
            this.showToast('成功', `納期を${response}しました`, 'success');
            await this.loadOrderDetail();
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '回答の送信に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
