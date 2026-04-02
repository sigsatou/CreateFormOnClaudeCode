import { createElement } from 'lwc';
import OrderDetail from 'c/orderDetail';
import getOrderDetail from '@salesforce/apex/OrderController.getOrderDetail';

jest.mock(
    '@salesforce/apex/OrderController.getOrderDetail',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/OrderController.createChangeRequest',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/PurchaseController.respondDeliveryApproval',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

const MOCK_DETAIL_DRAFT = {
    header: {
        id: '001', name: 'ORD-00001', accountName: '取引先A',
        orderDate: '2026-01-01', requestedDeliveryDate: '2026-02-01',
        status: '下書き', totalAmount: 50000, remarks: 'テスト',
        changeType: null, originalOrderName: null, changeReason: null
    },
    items: [{
        id: 'i001', productName: '商品A', quantity: 10, unitPrice: 5000,
        amount: 50000, purchaseUnitPrice: null, purchaseDeliveryDate: null,
        priceDiscrepancy: false, deliveryDateChanged: false, deliveryApproval: '未確認'
    }]
};

const MOCK_DETAIL_APPROVED = {
    header: { ...MOCK_DETAIL_DRAFT.header, status: '承認済み' },
    items: MOCK_DETAIL_DRAFT.items
};

// eslint-disable-next-line @lwc/lwc/no-async-operation
const flushPromises = () => new Promise(resolve => setTimeout(resolve, 0));

async function flushAll() {
    await Promise.resolve();
    await Promise.resolve();
    await flushPromises();
}

describe('c-order-detail', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('calls getOrderDetail on connected', async () => {
        getOrderDetail.mockResolvedValue(MOCK_DETAIL_DRAFT);
        const element = createElement('c-order-detail', { is: OrderDetail });
        element.orderId = '001';
        document.body.appendChild(element);
        await flushAll();

        expect(getOrderDetail).toHaveBeenCalledWith({ orderId: '001' });
    });

    it('renders card component', async () => {
        getOrderDetail.mockResolvedValue(MOCK_DETAIL_DRAFT);
        const element = createElement('c-order-detail', { is: OrderDetail });
        element.orderId = '001';
        document.body.appendChild(element);
        await flushAll();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card).not.toBeNull();
    });

    it('shows edit button for draft order', async () => {
        getOrderDetail.mockResolvedValue(MOCK_DETAIL_DRAFT);
        const element = createElement('c-order-detail', { is: OrderDetail });
        element.orderId = '001';
        document.body.appendChild(element);
        await flushAll();

        const buttons = element.shadowRoot.querySelectorAll('lightning-button');
        const labels = Array.from(buttons).map(b => b.label);
        expect(labels).toContain('編集');
    });

    it('shows change request button for approved order', async () => {
        getOrderDetail.mockResolvedValue(MOCK_DETAIL_APPROVED);
        const element = createElement('c-order-detail', { is: OrderDetail });
        element.orderId = '001';
        document.body.appendChild(element);
        await flushAll();

        const buttons = element.shadowRoot.querySelectorAll('lightning-button');
        const labels = Array.from(buttons).map(b => b.label);
        expect(labels).toContain('変更申請');
    });

    it('does not call getOrderDetail without orderId', async () => {
        const element = createElement('c-order-detail', { is: OrderDetail });
        document.body.appendChild(element);
        await flushAll();

        expect(getOrderDetail).not.toHaveBeenCalled();
    });

    it('displays order items table', async () => {
        getOrderDetail.mockResolvedValue(MOCK_DETAIL_DRAFT);
        const element = createElement('c-order-detail', { is: OrderDetail });
        element.orderId = '001';
        document.body.appendChild(element);
        await flushAll();

        const table = element.shadowRoot.querySelector('table');
        expect(table).not.toBeNull();
    });
});
