import { createElement } from 'lwc';
import ApplicationList from 'c/applicationList';
import getApplications from '@salesforce/apex/ApplicationController.getApplications';

jest.mock(
    '@salesforce/apex/ApplicationController.getApplications',
    () => ({ default: jest.fn().mockResolvedValue([]) }),
    { virtual: true }
);

describe('c-application-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('renders with the title 申請書一覧', async () => {
        const element = createElement('c-application-list', { is: ApplicationList });
        document.body.appendChild(element);

        await Promise.resolve();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card.title).toBe('申請書一覧');
    });

    it('displays empty message when no records', async () => {
        getApplications.mockResolvedValue([]);

        const element = createElement('c-application-list', { is: ApplicationList });
        document.body.appendChild(element);

        // Wait for connectedCallback + async loadApplications
        await Promise.resolve();
        await Promise.resolve();

        const emptyMsg = element.shadowRoot.querySelector('.slds-text-color_weak');
        expect(emptyMsg).not.toBeNull();
        expect(emptyMsg.textContent).toContain('申請書がありません');
    });
});
