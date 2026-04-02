import { createElement } from 'lwc';
import BidSubmissionList from 'c/bidSubmissionList';
import getBidSubmissions from '@salesforce/apex/BidSubmissionController.getBidSubmissions';

jest.mock(
    '@salesforce/apex/BidSubmissionController.getBidSubmissions',
    () => {
        const { createApexTestWireAdapter } = require('@salesforce/sfdx-lwc-jest');
        return { default: createApexTestWireAdapter(jest.fn()) };
    },
    { virtual: true }
);

jest.mock(
    '@salesforce/apex/BidSubmissionController.deleteBidSubmission',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

const MOCK_DATA = [
    {
        id: '001000000000001',
        name: 'BID-00001',
        companyName: 'テスト建設株式会社',
        projectName: '○○庁舎新営工事',
        jvType: '単独',
        submissionDate: '2026-03-25',
        status: '作成中'
    },
    {
        id: '001000000000002',
        name: 'BID-00002',
        companyName: '○○設備工業株式会社',
        projectName: '□□庁舎改修工事',
        jvType: '代表者',
        submissionDate: '2026-03-20',
        status: '提出済'
    }
];

describe('c-bid-submission-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('displays list when data is returned', async () => {
        const element = createElement('c-bid-submission-list', { is: BidSubmissionList });
        document.body.appendChild(element);

        getBidSubmissions.emit(MOCK_DATA);

        await Promise.resolve();

        const rows = element.shadowRoot.querySelectorAll('tbody tr');
        expect(rows.length).toBe(2);
    });

    it('displays empty message when no data', async () => {
        const element = createElement('c-bid-submission-list', { is: BidSubmissionList });
        document.body.appendChild(element);

        getBidSubmissions.emit([]);

        await Promise.resolve();

        const emptyMsg = element.shadowRoot.querySelector('.slds-text-color_weak');
        expect(emptyMsg).not.toBeNull();
        expect(emptyMsg.textContent).toContain('入札提出データがありません');
    });

    it('switches to entry view on new button click', async () => {
        const element = createElement('c-bid-submission-list', { is: BidSubmissionList });
        document.body.appendChild(element);

        getBidSubmissions.emit([]);

        await Promise.resolve();

        const buttons = element.shadowRoot.querySelectorAll('lightning-button');
        const newButton = Array.from(buttons).find(b => b.label === '新規作成');
        expect(newButton).not.toBeNull();
        newButton.click();

        await Promise.resolve();

        const entryComponent = element.shadowRoot.querySelector('c-bid-submission-entry');
        expect(entryComponent).not.toBeNull();
    });
});
