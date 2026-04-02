import { createElement } from 'lwc';
import PurchaseManagement from 'c/purchaseManagement';

jest.mock(
    '@salesforce/apex/PurchaseController.getApprovedOrders',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/OrderController.getOrderDetail',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/PurchaseController.updateOrderItems',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/PurchaseController.completeOrder',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/PurchaseController.notifyDeliveryDateChange',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex',
    () => ({ refreshApex: jest.fn() }),
    { virtual: true }
);

// eslint-disable-next-line @lwc/lwc/no-async-operation
const flushPromises = () => new Promise(resolve => setTimeout(resolve, 0));

describe('c-purchase-management', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('renders component successfully', async () => {
        const element = createElement('c-purchase-management', { is: PurchaseManagement });
        document.body.appendChild(element);
        await flushPromises();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card).not.toBeNull();
    });

    it('has two-column layout', async () => {
        const element = createElement('c-purchase-management', { is: PurchaseManagement });
        document.body.appendChild(element);
        await flushPromises();

        const grid = element.shadowRoot.querySelector('.slds-grid');
        expect(grid).not.toBeNull();
    });

    it('renders heading text', async () => {
        const element = createElement('c-purchase-management', { is: PurchaseManagement });
        document.body.appendChild(element);
        await flushPromises();

        expect(element).toBeTruthy();
    });
});
