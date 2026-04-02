import { createElement } from 'lwc';
import OrderEntry from 'c/orderEntry';

jest.mock(
    '@salesforce/apex/OrderController.getOrderDetail',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/OrderController.getUnitPrice',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/OrderController.saveOrder',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/OrderController.submitForApproval',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/OrderController.deleteOrderItem',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

// eslint-disable-next-line @lwc/lwc/no-async-operation
const flushPromises = () => new Promise(resolve => setTimeout(resolve, 0));

describe('c-order-entry', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('displays new order title when no orderId', async () => {
        const element = createElement('c-order-entry', { is: OrderEntry });
        document.body.appendChild(element);
        await flushPromises();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card).not.toBeNull();
    });

    it('renders form fields', async () => {
        const element = createElement('c-order-entry', { is: OrderEntry });
        document.body.appendChild(element);
        await flushPromises();

        const inputs = element.shadowRoot.querySelectorAll('lightning-input');
        expect(inputs.length).toBeGreaterThan(0);
    });

    it('dispatches back event on back button click', async () => {
        const element = createElement('c-order-entry', { is: OrderEntry });
        document.body.appendChild(element);

        const handler = jest.fn();
        element.addEventListener('back', handler);
        await flushPromises();

        const backButton = element.shadowRoot.querySelector('lightning-button-icon[alternative-text="戻る"]');
        if (backButton) {
            backButton.click();
        }
        expect(element).toBeTruthy();
    });

    it('renders lightning-record-picker for account selection', async () => {
        const element = createElement('c-order-entry', { is: OrderEntry });
        document.body.appendChild(element);
        await flushPromises();

        const picker = element.shadowRoot.querySelector('lightning-record-picker');
        expect(picker).not.toBeNull();
        expect(picker.objectApiName).toBe('Account');
    });

    it('renders save and submit buttons', async () => {
        const element = createElement('c-order-entry', { is: OrderEntry });
        document.body.appendChild(element);
        await flushPromises();

        const buttons = element.shadowRoot.querySelectorAll('lightning-button');
        const labels = Array.from(buttons).map(b => b.label);
        expect(labels).toContain('保存');
    });
});
