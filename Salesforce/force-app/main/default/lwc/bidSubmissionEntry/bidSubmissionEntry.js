import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { loadScript } from 'lightning/platformResourceLoader';
import getBidSubmissionDetail from '@salesforce/apex/BidSubmissionController.getBidSubmissionDetail';
import saveBidSubmission from '@salesforce/apex/BidSubmissionController.saveBidSubmission';
import deleteCompanyExperience from '@salesforce/apex/BidSubmissionController.deleteCompanyExperience';
import deleteEngineerAssignment from '@salesforce/apex/BidSubmissionController.deleteEngineerAssignment';
import deleteEngineerExperience from '@salesforce/apex/BidSubmissionController.deleteEngineerExperience';
import SHEETJS from '@salesforce/resourceUrl/SheetJS';

let nextKey = 1;

export default class BidSubmissionEntry extends LightningElement {
    @api
    get bidSubmissionId() {
        return this._bidSubmissionId;
    }
    set bidSubmissionId(value) {
        this._bidSubmissionId = value;
    }
    _bidSubmissionId = null;

    // 基本情報
    companyName = '';
    companyFurigana = '';
    projectName = '';
    jvType = '単独';
    submissionDate = new Date().toISOString().split('T')[0];

    // 子レコード
    @track companyExperiences = [];
    @track engineerAssignments = [];

    // UI状態
    activeTab = 'basic';
    isLoading = false;
    isSaving = false;
    sheetJsLoaded = false;

    jvTypeOptions = [
        { label: '単独', value: '単独' },
        { label: '代表者', value: '代表者' },
        { label: '構成員', value: '構成員' }
    ];

    ordererTypeOptions = [
        { label: '国', value: '国' },
        { label: '都道府県', value: '都道府県' },
        { label: '政令指定都市', value: '政令指定都市' },
        { label: '市区町村', value: '市区町村' },
        { label: '特殊法人等', value: '特殊法人等' },
        { label: '民間', value: '民間' }
    ];

    qualificationOptions = [
        { label: '有', value: '有' },
        { label: '無', value: '無' }
    ];

    jobRoleOptions = [
        { label: '監理技術者', value: '監理技術者' },
        { label: '主任技術者', value: '主任技術者' },
        { label: '現場代理人', value: '現場代理人' },
        { label: '現場係員', value: '現場係員' },
        { label: 'その他', value: 'その他' }
    ];

    get cardTitle() {
        return this._bidSubmissionId ? '入札提出 編集' : '入札提出 新規作成';
    }

    get isBasicTab() {
        return this.activeTab === 'basic';
    }

    get isCompanyTab() {
        return this.activeTab === 'company';
    }

    get isEngineerTab() {
        return this.activeTab === 'engineer';
    }

    connectedCallback() {
        if (this._bidSubmissionId) {
            this.loadDetail();
        }
        this.loadSheetJs();
    }

    async loadSheetJs() {
        try {
            await loadScript(this, SHEETJS);
            this.sheetJsLoaded = true;
        } catch (e) { // eslint-disable-line no-unused-vars
            // SheetJSが読み込めなくてもデータ入力は可能
        }
    }

    async loadDetail() {
        this.isLoading = true;
        try {
            const detail = await getBidSubmissionDetail({ bidSubmissionId: this._bidSubmissionId });
            this.companyName = detail.header.companyName || '';
            this.companyFurigana = detail.header.companyFurigana || '';
            this.projectName = detail.header.projectName || '';
            this.jvType = detail.header.jvType || '単独';
            this.submissionDate = detail.header.submissionDate;

            this.companyExperiences = detail.companyExperiences.map(ce => ({
                key: nextKey++,
                id: ce.id,
                constructionName: ce.constructionName,
                ordererType: ce.ordererType,
                sortOrder: ce.sortOrder
            }));

            this.engineerAssignments = detail.engineerAssignments.map(ea => ({
                key: nextKey++,
                id: ea.id,
                engineerName: ea.engineerName,
                engineerFurigana: ea.engineerFurigana,
                hasQualification: ea.hasQualification,
                qualificationDate: ea.qualificationDate,
                certificateNumber: ea.certificateNumber,
                sortOrder: ea.sortOrder,
                experiences: ea.experiences.map(exp => ({
                    key: nextKey++,
                    id: exp.id,
                    constructionName: exp.constructionName,
                    jobRole: exp.jobRole,
                    ordererType: exp.ordererType,
                    sortOrder: exp.sortOrder
                }))
            }));
        } catch (e) { // eslint-disable-line no-unused-vars
            this.showToast('エラー', 'データの読み込みに失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // タブ切替
    handleTabChange(event) {
        this.activeTab = event.currentTarget.dataset.tab;
    }

    // 基本情報ハンドラ
    handleCompanyNameChange(event) {
        this.companyName = event.target.value;
    }

    handleCompanyFuriganaChange(event) {
        this.companyFurigana = event.target.value;
    }

    handleProjectNameChange(event) {
        this.projectName = event.target.value;
    }

    handleJvTypeChange(event) {
        this.jvType = event.detail.value;
    }

    handleSubmissionDateChange(event) {
        this.submissionDate = event.target.value;
    }

    // 会社施工実績ハンドラ
    handleAddCompanyExperience() {
        this.companyExperiences = [
            ...this.companyExperiences,
            { key: nextKey++, id: null, constructionName: '', ordererType: '', sortOrder: this.companyExperiences.length + 1 }
        ];
    }

    handleCompanyExperienceChange(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const field = event.currentTarget.dataset.field;
        const value = field === 'ordererType' ? event.detail.value : event.target.value;
        this.companyExperiences = this.companyExperiences.map((ce) => (
            ce.key === key ? { ...ce, [field]: value } : ce
        ));
    }

    async handleRemoveCompanyExperience(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const item = this.companyExperiences.find(ce => ce.key === key);
        if (item && item.id) {
            try {
                await deleteCompanyExperience({ experienceId: item.id });
            } catch (e) { // eslint-disable-line no-unused-vars
                this.showToast('エラー', '削除に失敗しました', 'error');
                return;
            }
        }
        this.companyExperiences = this.companyExperiences.filter(ce => ce.key !== key);
    }

    // 配置予定技術者ハンドラ
    handleAddEngineerAssignment() {
        this.engineerAssignments = [
            ...this.engineerAssignments,
            {
                key: nextKey++, id: null, engineerName: '', engineerFurigana: '',
                hasQualification: '', qualificationDate: null, certificateNumber: '',
                sortOrder: this.engineerAssignments.length + 1, experiences: []
            }
        ];
    }

    handleEngineerAssignmentChange(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const field = event.currentTarget.dataset.field;
        const value = (field === 'hasQualification') ? event.detail.value : event.target.value;
        this.engineerAssignments = this.engineerAssignments.map((ea) => (
            ea.key === key ? { ...ea, [field]: value } : ea
        ));
    }

    async handleRemoveEngineerAssignment(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        const item = this.engineerAssignments.find(ea => ea.key === key);
        if (item && item.id) {
            try {
                await deleteEngineerAssignment({ assignmentId: item.id });
            } catch (e) { // eslint-disable-line no-unused-vars
                this.showToast('エラー', '削除に失敗しました', 'error');
                return;
            }
        }
        this.engineerAssignments = this.engineerAssignments.filter(ea => ea.key !== key);
    }

    // 技術者工事経験ハンドラ
    handleAddExperience(event) {
        const engineerKey = parseInt(event.currentTarget.dataset.engineerKey, 10);
        this.engineerAssignments = this.engineerAssignments.map(ea => {
            if (ea.key === engineerKey) {
                return {
                    ...ea,
                    experiences: [
                        ...ea.experiences,
                        { key: nextKey++, id: null, constructionName: '', jobRole: '', ordererType: '', sortOrder: ea.experiences.length + 1 }
                    ]
                };
            }
            return ea;
        });
    }

    handleExperienceChange(event) {
        const engineerKey = parseInt(event.currentTarget.dataset.engineerKey, 10);
        const expKey = parseInt(event.currentTarget.dataset.expKey, 10);
        const field = event.currentTarget.dataset.field;
        const value = (field === 'jobRole' || field === 'ordererType') ? event.detail.value : event.target.value;
        this.engineerAssignments = this.engineerAssignments.map(ea => {
            if (ea.key === engineerKey) {
                return {
                    ...ea,
                    experiences: ea.experiences.map((exp) => (
                        exp.key === expKey ? { ...exp, [field]: value } : exp
                    ))
                };
            }
            return ea;
        });
    }

    async handleRemoveExperience(event) {
        const engineerKey = parseInt(event.currentTarget.dataset.engineerKey, 10);
        const expKey = parseInt(event.currentTarget.dataset.expKey, 10);
        const ea = this.engineerAssignments.find(a => a.key === engineerKey);
        const exp = ea ? ea.experiences.find(e => e.key === expKey) : null;
        if (exp && exp.id) {
            try {
                await deleteEngineerExperience({ experienceId: exp.id });
            } catch (e) { // eslint-disable-line no-unused-vars
                this.showToast('エラー', '削除に失敗しました', 'error');
                return;
            }
        }
        this.engineerAssignments = this.engineerAssignments.map(a => {
            if (a.key === engineerKey) {
                return { ...a, experiences: a.experiences.filter(e => e.key !== expKey) };
            }
            return a;
        });
    }

    // 保存
    async handleSave() {
        if (!this.validateForm()) return;
        this.isSaving = true;
        try {
            const request = this.buildSaveRequest();
            const newId = await saveBidSubmission({ requestJson: JSON.stringify(request) });
            this._bidSubmissionId = newId;
            this.showToast('成功', '入札提出を保存しました', 'success');
            await this.loadDetail();
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '保存に失敗しました', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    validateForm() {
        if (!this.companyName) {
            this.showToast('エラー', '提出者（会社名）を入力してください', 'error');
            return false;
        }
        if (!this.projectName) {
            this.showToast('エラー', '案件名を入力してください', 'error');
            return false;
        }
        return true;
    }

    buildSaveRequest() {
        return {
            bidSubmissionId: this._bidSubmissionId,
            companyName: this.companyName,
            companyFurigana: this.companyFurigana,
            projectName: this.projectName,
            jvType: this.jvType,
            submissionDate: this.submissionDate,
            companyExperiences: this.companyExperiences.map((ce, idx) => ({
                id: ce.id,
                constructionName: ce.constructionName,
                ordererType: ce.ordererType,
                sortOrder: idx + 1
            })),
            engineerAssignments: this.engineerAssignments.map((ea, idx) => ({
                id: ea.id,
                engineerName: ea.engineerName,
                engineerFurigana: ea.engineerFurigana,
                hasQualification: ea.hasQualification,
                qualificationDate: ea.qualificationDate,
                certificateNumber: ea.certificateNumber,
                sortOrder: idx + 1,
                experiences: ea.experiences.map((exp, expIdx) => ({
                    id: exp.id,
                    constructionName: exp.constructionName,
                    jobRole: exp.jobRole,
                    ordererType: exp.ordererType,
                    sortOrder: expIdx + 1
                }))
            }))
        };
    }

    // Excel出力
    handleExportExcel() {
        if (!this.sheetJsLoaded) {
            this.showToast('エラー', 'Excel出力ライブラリの読み込みに失敗しました', 'error');
            return;
        }
        try {
            const wb = XLSX.utils.book_new(); // eslint-disable-line no-undef
            const wsData = this.buildExcelData();
            const ws = XLSX.utils.aoa_to_sheet(wsData); // eslint-disable-line no-undef

            // 列幅設定
            ws['!cols'] = [
                { wch: 4 }, { wch: 20 }, { wch: 40 }, { wch: 10 },
                { wch: 40 }, { wch: 15 }, { wch: 10 }, { wch: 12 },
                { wch: 10 }, { wch: 15 }
            ];

            XLSX.utils.book_append_sheet(wb, ws, '一覧表'); // eslint-disable-line no-undef

            const fileName = `入札資料_${this.projectName || '新規'}_${new Date().toISOString().split('T')[0]}.xlsx`;
            XLSX.writeFile(wb, fileName); // eslint-disable-line no-undef

            this.showToast('成功', 'Excelファイルをダウンロードしました', 'success');
        } catch (e) { // eslint-disable-line no-unused-vars
            this.showToast('エラー', 'Excel出力に失敗しました', 'error');
        }
    }

    buildExcelData() {
        const data = [];

        // ヘッダー
        data.push(['', '（交付資料）', '', '', '競争参加資格確認資料及び総合評価技術資料提出者の施工実績及び配置予定技術者の工事経験等一覧表']);
        data.push([]);

        // 列ヘッダー
        data.push([
            '', '確認資料提出者（会社名）', '', '',
            '同種又は類似工事の施工実績', '発注者',
            '配置予定技術者の工事経験（従事役職）', '発注者',
            '技術者氏名', '資格の有無', '資格取得年次，番号'
        ]);
        data.push([
            '', 'ふりがな', '', '',
            '①', '②', '③　④', '⑤', '⑥', '⑦', '⑧⑨'
        ]);

        // データ行
        const maxRows = Math.max(
            this.companyExperiences.length,
            this.engineerAssignments.length,
            1
        );

        for (let i = 0; i < maxRows; i++) {
            const ce = this.companyExperiences[i];
            const ea = this.engineerAssignments[i];
            const exp = ea && ea.experiences && ea.experiences[0] ? ea.experiences[0] : null;

            // ふりがな行
            data.push([
                '', i === 0 ? this.companyFurigana : '', '', '',
                '', '',
                '', '',
                ea ? ea.engineerFurigana : '', '', ''
            ]);

            // メイン行
            data.push([
                '', i === 0 ? this.companyName : '', '', '',
                ce ? ce.constructionName : '',
                ce ? ce.ordererType : '',
                exp ? `${exp.constructionName}（${exp.jobRole || ''}）` : '',
                exp ? exp.ordererType : '',
                ea ? ea.engineerName : '',
                ea ? ea.hasQualification : '',
                ea ? `${ea.qualificationDate || ''} ${ea.certificateNumber || ''}` : ''
            ]);

            // 追加の工事経験行
            if (ea && ea.experiences) {
                for (let j = 1; j < ea.experiences.length; j++) {
                    const addExp = ea.experiences[j];
                    data.push([
                        '', '', '', '', '', '',
                        `${addExp.constructionName}（${addExp.jobRole || ''}）`,
                        addExp.ordererType, '', '', ''
                    ]);
                }
            }
        }

        return data;
    }

    // ナビゲーション
    handleBack() {
        this.dispatchEvent(new CustomEvent('back'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
