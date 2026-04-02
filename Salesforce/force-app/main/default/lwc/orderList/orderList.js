import { LightningElement, wire, track } from 'lwc';
import getOrders from '@salesforce/apex/OrderController.getOrders';
import { refreshApex } from '@salesforce/apex';

const COLUMNS = [
    { label: '受注番号', fieldName: 'name', type: 'text' },
    { label: '顧客名', fieldName: 'accountName', type: 'text' },
    { label: '受注日', fieldName: 'orderDate', type: 'date' },
    {
        label: '合計金額',
        fieldName: 'totalAmount',
        type: 'currency',
        typeAttributes: { currencyCode: 'JPY', minimumFractionDigits: 0 }
    },
    { label: 'ステータス', fieldName: 'status', type: 'text' },
    {
        type: 'action',
        typeAttributes: {
            rowActions: [
                { label: '詳細', name: 'detail' },
                { label: '編集', name: 'edit' }
            ]
        }
    }
];

const STATUS_OPTIONS = [
    { label: '全て', value: '' },
    { label: '下書き', value: '下書き' },
    { label: '申請中', value: '申請中' },
    { label: '承認済み', value: '承認済み' },
    { label: '却下', value: '却下' },
    { label: '発注処理中', value: '発注処理中' },
    { label: '発注済み', value: '発注済み' },
    { label: '納期確認中', value: '納期確認中' },
    { label: '完了', value: '完了' },
    { label: 'キャンセル', value: 'キャンセル' }
];

export default class OrderList extends LightningElement {
    @track orders = [];
    statusFilter = '';
    currentView = 'list';
    selectedOrderId = null;
    isLoading = false;
    columns = COLUMNS;
    statusOptions = STATUS_OPTIONS;
    wiredOrdersResult;

    @wire(getOrders, { statusFilter: '$statusFilter' })
    wiredOrders(result) {
        this.wiredOrdersResult = result;
        this.isLoading = false;
        if (result.data) {
            this.orders = result.data;
        } else if (result.error) {
            this.orders = [];
        }
    }

    get isListView() {
        return this.currentView === 'list';
    }

    get isEntryView() {
        return this.currentView === 'entry';
    }

    get isDetailView() {
        return this.currentView === 'detail';
    }

    get hasOrders() {
        return this.orders && this.orders.length > 0;
    }

    get orderCount() {
        return this.orders ? this.orders.length : 0;
    }

    handleStatusFilterChange(event) {
        this.isLoading = true;
        this.statusFilter = event.detail.value;
    }

    handleNewOrder() {
        this.selectedOrderId = null;
        this.currentView = 'entry';
    }

    handleRowAction(event) {
        const action = event.detail.action;
        const row = event.detail.row;
        switch (action.name) {
            case 'detail':
                this.selectedOrderId = row.id;
                this.currentView = 'detail';
                break;
            case 'edit':
                this.selectedOrderId = row.id;
                this.currentView = 'entry';
                break;
            default:
                break;
        }
    }

    handleBackToList() {
        this.currentView = 'list';
        this.selectedOrderId = null;
        return refreshApex(this.wiredOrdersResult);
    }

    handleEditOrder(event) {
        this.selectedOrderId = event.detail.orderId;
        this.currentView = 'entry';
    }
}
