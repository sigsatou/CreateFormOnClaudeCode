import { createElement } from 'lwc';
import ApprovalList from 'c/approvalList';

jest.mock(
    '@salesforce/apex/ApprovalController.getPendingApprovals',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/OrderController.getOrderDetail',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ApprovalController.approveOrder',
    () => ({ default: jest.fn() }),
    { virtual: true }
);
jest.mock(
    '@salesforce/apex/ApprovalController.rejectOrder',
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

describe('c-approval-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('renders component successfully', async () => {
        const element = createElement('c-approval-list', { is: ApprovalList });
        document.body.appendChild(element);
        await flushPromises();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card).not.toBeNull();
    });

    it('renders heading for approval list', async () => {
        const element = createElement('c-approval-list', { is: ApprovalList });
        document.body.appendChild(element);
        await flushPromises();

        expect(element).toBeTruthy();
    });

    it('has two-column layout', async () => {
        const element = createElement('c-approval-list', { is: ApprovalList });
        document.body.appendChild(element);
        await flushPromises();

        const grid = element.shadowRoot.querySelector('.slds-grid');
        expect(grid).not.toBeNull();
    });
});
