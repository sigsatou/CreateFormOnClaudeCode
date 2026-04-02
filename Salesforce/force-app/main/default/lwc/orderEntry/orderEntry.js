import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getOrderDetail from '@salesforce/apex/OrderController.getOrderDetail';
import getUnitPrice from '@salesforce/apex/OrderController.getUnitPrice';
import saveOrder from '@salesforce/apex/OrderController.saveOrder';
import submitForApproval from '@salesforce/apex/OrderController.submitForApproval';
import deleteOrderItem from '@salesforce/apex/OrderController.deleteOrderItem';

let nextKey = 1;

export default class OrderEntry extends LightningElement {
    @api
    get orderId() {
        return this._orderId;
    }
    set orderId(value) {
        this._orderId = value;
    }
    _orderId = null;
    accountId = null;
    orderDate = new Date().toISOString().split('T')[0];
    requestedDeliveryDate = null;
    remarks = '';
    @track orderItems = [];
    totalAmount = 0;
    isLoading = false;
    isSaving = false;

    productFilter = {
        criteria: [
            {
                fieldPath: 'IsActive__c',
                operator: 'eq',
                value: true
            }
        ]
    };

    get cardTitle() {
        return this.orderId ? '受注編集' : '新規受注';
    }

    connectedCallback() {
        if (this.orderId) {
            this.loadOrderDetail();
        }
    }

    async loadOrderDetail() {
        this.isLoading = true;
        try {
            const detail = await getOrderDetail({ orderId: this.orderId });
            this.accountId = detail.header.accountId;
            this.orderDate = detail.header.orderDate;
            this.requestedDeliveryDate = detail.header.requestedDeliveryDate;
            this.remarks = detail.header.remarks || '';
            this.orderItems = detail.items.map(item => ({
                key: nextKey++,
                id: item.id,
                productId: item.productId,
                quantity: item.quantity,
                unitPrice: item.unitPrice,
                amount: item.amount
            }));
            this.calculateTotalAmount();
        } catch (e) { // eslint-disable-line no-unused-vars
            this.showToast('エラー', 'データの読み込みに失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleAccountChange(event) {
        this.accountId = event.detail.recordId;
    }

    handleOrderDateChange(event) {
        this.orderDate = event.target.value;
    }

    handleDeliveryDateChange(event) {
        this.requestedDeliveryDate = event.target.value;
    }

    handleRemarksChange(event) {
        this.remarks = event.target.value;
    }

    handleAddItem() {
        this.orderItems = [
            ...this.orderItems,
            { key: nextKey++, id: null, productId: null, quantity: null, unitPrice: 0, amount: 0 }
        ];
    }

    async handleRemoveItem(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const item = this.orderItems.find(i => i.key === key);
        if (item && item.id) {
            try {
                await deleteOrderItem({ orderItemId: item.id });
            } catch (e) { // eslint-disable-line no-unused-vars
                this.showToast('エラー', '明細の削除に失敗しました', 'error');
                return;
            }
        }
        this.orderItems = this.orderItems.filter(i => i.key !== key);
        this.calculateTotalAmount();
    }

    async handleProductChange(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const productId = event.detail.recordId;
        this.orderItems = this.orderItems.map(item => {
            if (item.key === key) {
                return { ...item, productId };
            }
            return item;
        });
        const item = this.orderItems.find(i => i.key === key);
        if (item && item.quantity && item.quantity > 0) {
            await this.fetchUnitPrice(key, productId, item.quantity);
        }
    }

    async handleQuantityChange(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const quantity = parseInt(event.target.value, 10);
        this.orderItems = this.orderItems.map(item => {
            if (item.key === key) {
                return { ...item, quantity, amount: quantity * (item.unitPrice || 0) };
            }
            return item;
        });
        this.calculateTotalAmount();

        const item = this.orderItems.find(i => i.key === key);
        if (item && item.productId && quantity > 0) {
            await this.fetchUnitPrice(key, item.productId, quantity);
        }
    }

    async fetchUnitPrice(key, productId, quantity) {
        try {
            const price = await getUnitPrice({ productId, quantity });
            this.orderItems = this.orderItems.map(item => {
                if (item.key === key) {
                    return { ...item, unitPrice: price, amount: (item.quantity || 0) * price };
                }
                return item;
            });
            this.calculateTotalAmount();
        } catch (e) { // eslint-disable-line no-unused-vars
            // 単価が見つからない場合は0のまま
        }
    }

    handleUnitPriceChange(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const unitPrice = parseFloat(event.target.value) || 0;
        this.orderItems = this.orderItems.map(item => {
            if (item.key === key) {
                return { ...item, unitPrice, amount: (item.quantity || 0) * unitPrice };
            }
            return item;
        });
        this.calculateTotalAmount();
    }

    calculateTotalAmount() {
        this.totalAmount = this.orderItems.reduce((sum, item) => sum + (item.amount || 0), 0);
    }

    async handleSave() {
        if (!this.validateForm()) return;
        this.isSaving = true;
        try {
            const request = this.buildSaveRequest();
            const orderId = await saveOrder({ requestJson: JSON.stringify(request) });
            this._orderId = orderId;
            this.showToast('成功', '受注を保存しました', 'success');
            await this.loadOrderDetail();
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '保存に失敗しました', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    async handleSubmit() {
        if (!this.validateForm()) return;
        this.isSaving = true;
        try {
            const request = this.buildSaveRequest();
            const orderId = await saveOrder({ requestJson: JSON.stringify(request) });
            this._orderId = orderId;
            await submitForApproval({ orderId });
            this.showToast('成功', '承認申請を送信しました', 'success');
            this.handleBack();
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '承認申請に失敗しました', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    validateForm() {
        if (!this.requestedDeliveryDate) {
            this.showToast('エラー', '納期希望日を入力してください', 'error');
            return false;
        }
        if (this.orderItems.length === 0) {
            this.showToast('エラー', '受注明細を1行以上入力してください', 'error');
            return false;
        }
        return true;
    }

    buildSaveRequest() {
        return {
            orderId: this.orderId,
            accountId: this.accountId,
            orderDate: this.orderDate,
            requestedDeliveryDate: this.requestedDeliveryDate,
            remarks: this.remarks,
            items: this.orderItems.map(item => ({
                itemId: item.id,
                productId: item.productId,
                quantity: item.quantity,
                unitPrice: item.unitPrice
            }))
        };
    }

    handleBack() {
        this.dispatchEvent(new CustomEvent('back'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
