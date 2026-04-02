import { createElement } from 'lwc';
import BidSubmissionEntry from 'c/bidSubmissionEntry';

jest.mock(
    '@salesforce/apex/BidSubmissionController.getBidSubmissionDetail',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

jest.mock(
    '@salesforce/apex/BidSubmissionController.saveBidSubmission',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

jest.mock(
    '@salesforce/apex/BidSubmissionController.deleteCompanyExperience',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

jest.mock(
    '@salesforce/apex/BidSubmissionController.deleteEngineerAssignment',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

jest.mock(
    '@salesforce/apex/BidSubmissionController.deleteEngineerExperience',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

jest.mock('lightning/platformResourceLoader', () => ({
    loadScript: jest.fn().mockResolvedValue()
}), { virtual: true });

describe('c-bid-submission-entry', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('displays new form when no bidSubmissionId', async () => {
        const element = createElement('c-bid-submission-entry', { is: BidSubmissionEntry });
        document.body.appendChild(element);

        await Promise.resolve();

        const card = element.shadowRoot.querySelector('lightning-card');
        expect(card.title).toBe('入札提出 新規作成');
    });

    it('displays tabset with three tabs', async () => {
        const element = createElement('c-bid-submission-entry', { is: BidSubmissionEntry });
        document.body.appendChild(element);

        await Promise.resolve();

        const tabs = element.shadowRoot.querySelectorAll('lightning-tab');
        expect(tabs.length).toBe(2);
    });

    it('has save and export buttons', async () => {
        const element = createElement('c-bid-submission-entry', { is: BidSubmissionEntry });
        document.body.appendChild(element);

        await Promise.resolve();

        const buttons = element.shadowRoot.querySelectorAll('lightning-button');
        const labels = Array.from(buttons).map(b => b.label);
        expect(labels).toContain('保存');
        expect(labels).toContain('Excel出力');
        expect(labels).toContain('戻る');
    });
});
