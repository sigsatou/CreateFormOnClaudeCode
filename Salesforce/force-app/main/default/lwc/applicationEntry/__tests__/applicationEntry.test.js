import { createElement } from 'lwc';
import ApplicationEntry from 'c/applicationEntry';

jest.mock(
    '@salesforce/apex/ApplicationController.getApplicationDetail',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

jest.mock(
    '@salesforce/apex/ApplicationController.saveApplication',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

describe('c-application-entry', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('displays new form title when no applicationId', async () => {
        const element = createElement('c-application-entry', { is: ApplicationEntry });
        document.body.appendChild(element);

        await Promise.resolve();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card.title).toBe('申請書 新規作成');
    });

    it('renders the tab container', async () => {
        const element = createElement('c-application-entry', { is: ApplicationEntry });
        document.body.appendChild(element);

        await Promise.resolve();

        const tabContainer = element.shadowRoot.querySelector('c-form-tab-container');
        expect(tabContainer).not.toBeNull();
    });
});
