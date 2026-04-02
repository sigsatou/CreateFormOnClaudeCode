import { createElement } from 'lwc';
import OrderList from 'c/orderList';

jest.mock(
    '@salesforce/apex/OrderController.getOrders',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

// eslint-disable-next-line @lwc/lwc/no-async-operation
const flushPromises = () => new Promise(resolve => setTimeout(resolve, 0));

describe('c-order-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('renders component in list view by default', async () => {
        const element = createElement('c-order-list', { is: OrderList });
        document.body.appendChild(element);
        await flushPromises();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card).not.toBeNull();
    });

    it('renders combobox for status filter', async () => {
        const element = createElement('c-order-list', { is: OrderList });
        document.body.appendChild(element);
        await flushPromises();

        const combobox = element.shadowRoot.querySelector('lightning-combobox');
        expect(combobox).not.toBeNull();
    });

    it('shows empty state message when no data loaded', async () => {
        const element = createElement('c-order-list', { is: OrderList });
        document.body.appendChild(element);
        await flushPromises();

        const emptyDiv = element.shadowRoot.querySelector('.slds-illustration');
        expect(emptyDiv).not.toBeNull();
    });

    it('renders lightning-card with title', async () => {
        const element = createElement('c-order-list', { is: OrderList });
        document.body.appendChild(element);
        await flushPromises();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card.title).toBe('受注管理');
    });
});
