import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';
import getApprovedOrders from '@salesforce/apex/PurchaseController.getApprovedOrders';
import getOrderDetail from '@salesforce/apex/OrderController.getOrderDetail';
import updateOrderItems from '@salesforce/apex/PurchaseController.updateOrderItems';
import completeOrder from '@salesforce/apex/PurchaseController.completeOrder';
import notifyDeliveryDateChange from '@salesforce/apex/PurchaseController.notifyDeliveryDateChange';

export default class PurchaseManagement extends LightningElement {
    @track approvedOrders = [];
    selectedOrderId = null;
    selectedOrderName = '';
    selectedRequestedDeliveryDate = '';
    @track orderItems = [];
    isLoading = false;
    hasUnsavedChanges = false;
    wiredOrdersResult;

    @wire(getApprovedOrders)
    wiredOrders(result) {
        this.wiredOrdersResult = result;
        if (result.data) {
            this.approvedOrders = result.data.map(order => ({
                ...order,
                rowClass: order.id === this.selectedOrderId
                    ? 'slds-box slds-m-bottom_x-small slds-theme_shade'
                    : 'slds-box slds-m-bottom_x-small'
            }));
        } else if (result.error) {
            this.approvedOrders = [];
        }
    }

    get hasApprovedOrders() {
        return this.approvedOrders && this.approvedOrders.length > 0;
    }

    get hasOrderItems() {
        return this.orderItems && this.orderItems.length > 0;
    }

    get hasDeliveryChanges() {
        return this.orderItems.some(item => item.deliveryDateChanged);
    }

    get disableNotifyButton() {
        return !this.hasDeliveryChanges;
    }

    async handleOrderSelect(event) {
        const orderId = event.currentTarget.dataset.id;
        this.selectedOrderId = orderId;
        this.approvedOrders = this.approvedOrders.map(order => ({
            ...order,
            rowClass: order.id === orderId
                ? 'slds-box slds-m-bottom_x-small slds-theme_shade'
                : 'slds-box slds-m-bottom_x-small'
        }));
        this.isLoading = true;
        try {
            const detail = await getOrderDetail({ orderId });
            this.selectedOrderName = detail.header.name;
            this.selectedRequestedDeliveryDate = detail.header.requestedDeliveryDate;
            this.orderItems = detail.items.map(item => ({
                ...item,
                priceClass: item.priceDiscrepancy ? 'slds-text-color_error' : '',
                dateClass: item.deliveryDateChanged ? 'slds-text-color_error' : ''
            }));
        } catch (e) { // eslint-disable-line no-unused-vars
            this.showToast('エラー', '詳細の取得に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleOrderedCheck(event) {
        const itemId = event.currentTarget.dataset.id;
        this.orderItems = this.orderItems.map(item => {
            if (item.id === itemId) {
                return { ...item, isOrdered: event.target.checked };
            }
            return item;
        });
        this.hasUnsavedChanges = true;
    }

    handlePurchasePriceChange(event) {
        const itemId = event.currentTarget.dataset.id;
        const purchaseUnitPrice = parseFloat(event.target.value) || null;
        this.orderItems = this.orderItems.map(item => {
            if (item.id === itemId) {
                const priceDiscrepancy = purchaseUnitPrice != null && purchaseUnitPrice !== item.unitPrice;
                return {
                    ...item,
                    purchaseUnitPrice,
                    priceDiscrepancy,
                    priceClass: priceDiscrepancy ? 'slds-text-color_error' : ''
                };
            }
            return item;
        });
        this.hasUnsavedChanges = true;
    }

    handleDeliveryDateChange(event) {
        const itemId = event.currentTarget.dataset.id;
        const purchaseDeliveryDate = event.target.value;
        this.orderItems = this.orderItems.map(item => {
            if (item.id === itemId) {
                const deliveryDateChanged = purchaseDeliveryDate && purchaseDeliveryDate !== this.selectedRequestedDeliveryDate;
                return {
                    ...item,
                    purchaseDeliveryDate,
                    deliveryDateChanged,
                    dateClass: deliveryDateChanged ? 'slds-text-color_error' : ''
                };
            }
            return item;
        });
        this.hasUnsavedChanges = true;
    }

    async handleSaveItems() {
        this.isLoading = true;
        try {
            const items = this.orderItems.map(item => ({
                itemId: item.id,
                isOrdered: item.isOrdered,
                purchaseUnitPrice: item.purchaseUnitPrice,
                purchaseDeliveryDate: item.purchaseDeliveryDate
            }));
            await updateOrderItems({ itemsJson: JSON.stringify(items) });
            this.showToast('成功', '発注情報を保存しました', 'success');
            this.hasUnsavedChanges = false;
            await refreshApex(this.wiredOrdersResult);
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '保存に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleNotifyDeliveryChange() {
        this.isLoading = true;
        try {
            const changedItemIds = this.orderItems
                .filter(item => item.deliveryDateChanged)
                .map(item => item.id);
            await notifyDeliveryDateChange({
                orderId: this.selectedOrderId,
                itemIds: changedItemIds
            });
            this.showToast('成功', '納期変更通知を送信しました', 'success');
            await refreshApex(this.wiredOrdersResult);
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '通知送信に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleComplete() {
        this.isLoading = true;
        try {
            await completeOrder({ orderId: this.selectedOrderId });
            this.showToast('成功', '発注完了処理が完了しました', 'success');
            this.selectedOrderId = null;
            this.orderItems = [];
            await refreshApex(this.wiredOrdersResult);
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '完了処理に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
