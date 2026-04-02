import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getApplicationDetail from '@salesforce/apex/ApplicationController.getApplicationDetail';
import saveApplication from '@salesforce/apex/ApplicationController.saveApplication';

let nextKey = 1;

export default class ApplicationEntry extends LightningElement {
    @api
    get applicationId() {
        return this._applicationId;
    }
    set applicationId(value) {
        this._applicationId = value;
    }
    _applicationId = null;

    // 親レコード項目
    applicationDate = new Date().toISOString().split('T')[0];
    transportBureau = '';
    applicantPostalCode = '';
    applicantAddress = '';
    applicantName = '';
    applicantFurigana = '';
    representativeName = '';
    representativeFurigana = '';
    contactName = '';
    contactFurigana = '';
    contactDepartment = '';
    contactPhone = '';
    contactFax = '';
    contactEmail = '';
    mainOfficeName = '';
    mainOfficeAddress = '';
    mainOfficePhone = '';
    mainOfficeOwnership = '所有';
    mainOfficeSameAsApplicant = false;
    personalLiabilityType = '無制限';
    personalLiabilityAmount = null;
    propertyLiabilityType = '無制限';
    propertyLiabilityAmount = null;
    transportTermsType = '標準適用';

    // 子レコード
    @track routes = [];
    @track offices = [];
    @track vehicles = [];

    // 削除ID管理
    deletedRouteIds = [];
    deletedOfficeIds = [];
    deletedVehicleIds = [];
    deletedGarageIds = [];

    // UI状態
    activeTab = 'applicant';
    isLoading = false;
    isSaving = false;

    // モーダル状態
    isRouteModalOpen = false;
    isOfficeModalOpen = false;
    isGarageModalOpen = false;
    isVehicleModalOpen = false;
    @track editingRecord = {};
    editingOfficeKey = null;

    // タブ定義
    get tabs() {
        return [
            { label: '申請者情報', name: 'applicant', status: 'incomplete' },
            { label: '路線情報', name: 'route', status: 'incomplete' },
            { label: '事務所・営業所', name: 'office', status: 'incomplete' },
            { label: '車両', name: 'vehicle', status: 'incomplete' },
            { label: '賠償', name: 'liability', status: 'incomplete' },
            { label: 'その他', name: 'other', status: 'incomplete' }
        ];
    }

    // タブ表示制御（slds-show/slds-hideで切り替え。DOM再構築を防ぎ入力値を保持）
    get applicantTabClass() { return this.activeTab === 'applicant' ? 'slds-show' : 'slds-hide'; }
    get routeTabClass() { return this.activeTab === 'route' ? 'slds-show' : 'slds-hide'; }
    get officeTabClass() { return this.activeTab === 'office' ? 'slds-show' : 'slds-hide'; }
    get vehicleTabClass() { return this.activeTab === 'vehicle' ? 'slds-show' : 'slds-hide'; }
    get liabilityTabClass() { return this.activeTab === 'liability' ? 'slds-show' : 'slds-hide'; }
    get otherTabClass() { return this.activeTab === 'other' ? 'slds-show' : 'slds-hide'; }

    get cardTitle() {
        return this._applicationId ? '申請書 編集' : '申請書 新規作成';
    }

    // 選択肢
    ownershipOptions = [
        { label: '所有', value: '所有' },
        { label: '借入', value: '借入' }
    ];

    liabilityTypeOptions = [
        { label: '無制限', value: '無制限' },
        { label: '金額指定', value: '金額指定' }
    ];

    transportTermsOptions = [
        { label: '標準運送約款を適用', value: '標準適用' },
        { label: '別途約款の認可を申請', value: '別途申請' }
    ];

    vehicleOwnershipOptions = [
        { label: '所有', value: '所有' },
        { label: '購入', value: '購入' },
        { label: 'リース', value: 'リース' }
    ];

    coverTypeOptions = [
        { label: '有蓋', value: '有蓋' },
        { label: '無蓋', value: '無蓋' }
    ];

    get showPersonalLiabilityAmount() {
        return this.personalLiabilityType === '金額指定';
    }

    get showPropertyLiabilityAmount() {
        return this.propertyLiabilityType === '金額指定';
    }

    // 子レコードテーブルカラム定義
    routeColumns = [
        { label: '路線番号', fieldName: 'routeNumber', style: 'width:12%;' },
        { label: '起点', fieldName: 'origin', style: 'width:22%;' },
        { label: '終点', fieldName: 'destination', style: 'width:22%;' },
        { label: 'キロ程', fieldName: 'distance', style: 'width:12%;' },
        { label: '道路管理者', fieldName: 'roadManager', style: 'width:20%;' }
    ];

    officeColumns = [
        { label: '名称', fieldName: 'name', style: 'width:25%;' },
        { label: '位置', fieldName: 'address', style: 'width:30%;' },
        { label: 'TEL', fieldName: 'phone', style: 'width:20%;' },
        { label: '所有区分', fieldName: 'ownership', style: 'width:15%;' }
    ];

    vehicleColumns = [
        { label: '登録番号', fieldName: 'registrationNumber', style: 'width:18%;' },
        { label: '車名型式', fieldName: 'carModel', style: 'width:18%;' },
        { label: '年式', fieldName: 'modelYear', style: 'width:10%;' },
        { label: '乗車定員', fieldName: 'passengerCapacity', style: 'width:10%;' },
        { label: '所有区分', fieldName: 'ownershipType', style: 'width:12%;' }
    ];

    // ライフサイクル
    connectedCallback() {
        if (this._applicationId) {
            this.loadDetail();
        }
    }

    async loadDetail() {
        this.isLoading = true;
        try {
            const detail = await getApplicationDetail({ applicationId: this._applicationId });

            // 親項目の展開
            this.applicationDate = detail.header.applicationDate;
            this.transportBureau = detail.header.transportBureau;
            this.applicantPostalCode = detail.applicantPostalCode;
            this.applicantAddress = detail.applicantAddress;
            this.applicantName = detail.header.applicantName;
            this.applicantFurigana = detail.applicantFurigana;
            this.representativeName = detail.representativeName;
            this.representativeFurigana = detail.representativeFurigana;
            this.contactName = detail.contactName;
            this.contactFurigana = detail.contactFurigana;
            this.contactDepartment = detail.contactDepartment;
            this.contactPhone = detail.contactPhone;
            this.contactFax = detail.contactFax;
            this.contactEmail = detail.contactEmail;
            this.mainOfficeName = detail.mainOfficeName;
            this.mainOfficeAddress = detail.mainOfficeAddress;
            this.mainOfficePhone = detail.mainOfficePhone;
            this.mainOfficeOwnership = detail.mainOfficeOwnership || '所有';
            this.mainOfficeSameAsApplicant = detail.mainOfficeSameAsApplicant || false;
            this.personalLiabilityType = detail.personalLiabilityType || '無制限';
            this.personalLiabilityAmount = detail.personalLiabilityAmount;
            this.propertyLiabilityType = detail.propertyLiabilityType || '無制限';
            this.propertyLiabilityAmount = detail.propertyLiabilityAmount;
            this.transportTermsType = detail.transportTermsType || '標準適用';

            // 子レコードの展開（key付与）
            this.routes = (detail.routes || []).map(r => ({ ...r, key: nextKey++ }));
            this.offices = (detail.offices || []).map(o => ({
                ...o,
                key: nextKey++,
                garagesExpanded: false,
                garages: (o.garages || []).map(g => ({ ...g, key: nextKey++ }))
            }));
            this.vehicles = (detail.vehicles || []).map(v => ({ ...v, key: nextKey++ }));
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : 'データの取得に失敗しました', 'error');
        } finally {
            this.isLoading = false;
        }
    }

    // タブ切り替え
    handleTabChange(event) {
        this.activeTab = event.detail.tabName;
    }

    // 親項目変更ハンドラ
    handleFieldChange(event) {
        const field = event.target.dataset.field;
        if (field) {
            const value = event.target.type === 'checkbox'
                ? event.target.checked
                : event.target.value;
            this[field] = value;
        }
    }

    // 主たる事務所の「申請者住所と同じ」チェックボックス
    handleSameAsApplicantChange(event) {
        this.mainOfficeSameAsApplicant = event.target.checked;
        if (this.mainOfficeSameAsApplicant) {
            this.mainOfficeAddress = this.applicantAddress;
        }
    }

    // ===== 路線操作 =====
    handleAddRoute() {
        this.editingRecord = {
            routeNumber: this.routes.length + 1,
            origin: '',
            destination: '',
            distance: null,
            roadManager: '',
            sortOrder: this.routes.length + 1
        };
        this.isRouteModalOpen = true;
    }

    handleEditRoute(event) {
        const key = event.detail.key;
        const route = this.routes.find(r => r.key === key);
        if (route) {
            this.editingRecord = { ...route };
            this.isRouteModalOpen = true;
        }
    }

    handleRemoveRoute(event) {
        const key = event.detail.key;
        const route = this.routes.find(r => r.key === key);
        if (route && route.id) {
            this.deletedRouteIds.push(route.id);
        }
        this.routes = this.routes.filter(r => r.key !== key);
    }

    handleRouteModalClose() {
        this.isRouteModalOpen = false;
        this.editingRecord = {};
    }

    handleRouteModalSave() {
        const fields = this.template.querySelectorAll('[data-modal="route"]');
        const record = { ...this.editingRecord };
        fields.forEach(f => {
            if (f.dataset.field) {
                record[f.dataset.field] = f.value;
            }
        });

        if (record.key) {
            this.routes = this.routes.map(r => (r.key === record.key ? record : r));
        } else {
            record.key = nextKey++;
            this.routes = [...this.routes, record];
        }
        this.isRouteModalOpen = false;
        this.editingRecord = {};
    }

    // ===== 営業所操作 =====
    handleAddOffice() {
        this.editingRecord = {
            name: '',
            address: '',
            phone: '',
            fax: '',
            ownership: '所有',
            sameAsMainOffice: false,
            sortOrder: this.offices.length + 1
        };
        this.isOfficeModalOpen = true;
    }

    handleEditOffice(event) {
        const key = event.detail.key;
        const office = this.offices.find(o => o.key === key);
        if (office) {
            this.editingRecord = { ...office };
            this.isOfficeModalOpen = true;
        }
    }

    handleRemoveOffice(event) {
        const key = event.detail.key;
        const office = this.offices.find(o => o.key === key);
        if (office) {
            if (office.id) {
                this.deletedOfficeIds.push(office.id);
            }
            // 車庫のIDも削除リストに追加
            if (office.garages) {
                office.garages.forEach(g => {
                    if (g.id) {
                        this.deletedGarageIds.push(g.id);
                    }
                });
            }
        }
        this.offices = this.offices.filter(o => o.key !== key);
    }

    handleOfficeModalClose() {
        this.isOfficeModalOpen = false;
        this.editingRecord = {};
    }

    handleOfficeModalSave() {
        const fields = this.template.querySelectorAll('[data-modal="office"]');
        const record = { ...this.editingRecord };
        fields.forEach(f => {
            if (f.dataset.field) {
                record[f.dataset.field] = f.type === 'checkbox' ? f.checked : f.value;
            }
        });

        if (record.key) {
            this.offices = this.offices.map(o => (o.key === record.key
                ? { ...record, garages: o.garages || [], garagesExpanded: o.garagesExpanded }
                : o
            ));
        } else {
            record.key = nextKey++;
            record.garages = [];
            record.garagesExpanded = false;
            this.offices = [...this.offices, record];
        }
        this.isOfficeModalOpen = false;
        this.editingRecord = {};
    }

    // 車庫アコーディオン
    handleToggleGarages(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        this.offices = this.offices.map(o => (
            o.key === key ? { ...o, garagesExpanded: !o.garagesExpanded } : o
        ));
    }

    // ===== 車庫操作 =====
    handleAddGarage(event) {
        this.editingOfficeKey = parseInt(event.currentTarget.dataset.officeKey, 10);
        this.editingRecord = {
            name: '',
            address: '',
            sameAsOffice: false,
            capacity: null,
            distanceFromOffice: null,
            adjacentToOffice: false,
            ownership: '所有',
            coverType: '有蓋',
            sortOrder: 1
        };
        const office = this.offices.find(o => o.key === this.editingOfficeKey);
        if (office) {
            this.editingRecord.sortOrder = (office.garages || []).length + 1;
        }
        this.isGarageModalOpen = true;
    }

    handleEditGarage(event) {
        this.editingOfficeKey = parseInt(event.currentTarget.dataset.officeKey, 10);
        const garageKey = parseInt(event.currentTarget.dataset.garageKey, 10);
        const office = this.offices.find(o => o.key === this.editingOfficeKey);
        if (office) {
            const garage = office.garages.find(g => g.key === garageKey);
            if (garage) {
                this.editingRecord = { ...garage };
                this.isGarageModalOpen = true;
            }
        }
    }

    handleRemoveGarage(event) {
        const officeKey = parseInt(event.currentTarget.dataset.officeKey, 10);
        const garageKey = parseInt(event.currentTarget.dataset.garageKey, 10);
        this.offices = this.offices.map(o => {
            if (o.key === officeKey) {
                const garage = o.garages.find(g => g.key === garageKey);
                if (garage && garage.id) {
                    this.deletedGarageIds.push(garage.id);
                }
                return { ...o, garages: o.garages.filter(g => g.key !== garageKey) };
            }
            return o;
        });
    }

    handleGarageModalClose() {
        this.isGarageModalOpen = false;
        this.editingRecord = {};
        this.editingOfficeKey = null;
    }

    handleGarageModalSave() {
        const fields = this.template.querySelectorAll('[data-modal="garage"]');
        const record = { ...this.editingRecord };
        fields.forEach(f => {
            if (f.dataset.field) {
                record[f.dataset.field] = f.type === 'checkbox' ? f.checked : f.value;
            }
        });

        this.offices = this.offices.map(o => {
            if (o.key === this.editingOfficeKey) {
                let garages;
                if (record.key) {
                    garages = o.garages.map(g => (g.key === record.key ? record : g));
                } else {
                    record.key = nextKey++;
                    garages = [...(o.garages || []), record];
                }
                return { ...o, garages };
            }
            return o;
        });
        this.isGarageModalOpen = false;
        this.editingRecord = {};
        this.editingOfficeKey = null;
    }

    // ===== 車両操作 =====
    handleAddVehicle() {
        this.editingRecord = {
            registrationNumber: '',
            chassisNumber: '',
            carModel: '',
            modelYear: '',
            passengerCapacity: null,
            length: null,
            width: null,
            height: null,
            weight: null,
            ownershipType: '所有',
            sortOrder: this.vehicles.length + 1
        };
        this.isVehicleModalOpen = true;
    }

    handleEditVehicle(event) {
        const key = event.detail.key;
        const vehicle = this.vehicles.find(v => v.key === key);
        if (vehicle) {
            this.editingRecord = { ...vehicle };
            this.isVehicleModalOpen = true;
        }
    }

    handleRemoveVehicle(event) {
        const key = event.detail.key;
        const vehicle = this.vehicles.find(v => v.key === key);
        if (vehicle && vehicle.id) {
            this.deletedVehicleIds.push(vehicle.id);
        }
        this.vehicles = this.vehicles.filter(v => v.key !== key);
    }

    handleVehicleModalClose() {
        this.isVehicleModalOpen = false;
        this.editingRecord = {};
    }

    handleVehicleModalSave() {
        const fields = this.template.querySelectorAll('[data-modal="vehicle"]');
        const record = { ...this.editingRecord };
        fields.forEach(f => {
            if (f.dataset.field) {
                record[f.dataset.field] = f.value;
            }
        });

        if (record.key) {
            this.vehicles = this.vehicles.map(v => (v.key === record.key ? record : v));
        } else {
            record.key = nextKey++;
            this.vehicles = [...this.vehicles, record];
        }
        this.isVehicleModalOpen = false;
        this.editingRecord = {};
    }

    // ===== 賠償種別変更 =====
    handlePersonalLiabilityTypeChange(event) {
        this.personalLiabilityType = event.detail.value;
        if (this.personalLiabilityType === '無制限') {
            this.personalLiabilityAmount = null;
        }
    }

    handlePropertyLiabilityTypeChange(event) {
        this.propertyLiabilityType = event.detail.value;
        if (this.propertyLiabilityType === '無制限') {
            this.propertyLiabilityAmount = null;
        }
    }

    handleTransportTermsTypeChange(event) {
        this.transportTermsType = event.detail.value;
    }

    // ===== 主たる事務所所有区分変更 =====
    handleMainOfficeOwnershipChange(event) {
        this.mainOfficeOwnership = event.detail.value;
    }

    // ===== バリデーション =====
    validateForm() {
        const inputs = this.template.querySelectorAll('lightning-input, lightning-combobox, lightning-textarea');
        let isValid = true;
        inputs.forEach(input => {
            if (!input.reportValidity()) {
                isValid = false;
            }
        });
        return isValid;
    }

    // ===== 保存リクエスト構築 =====
    buildSaveRequest() {
        return {
            applicationId: this._applicationId || null,
            applicationDate: this.applicationDate,
            transportBureau: this.transportBureau,
            applicantPostalCode: this.applicantPostalCode,
            applicantAddress: this.applicantAddress,
            applicantName: this.applicantName,
            applicantFurigana: this.applicantFurigana,
            representativeName: this.representativeName,
            representativeFurigana: this.representativeFurigana,
            contactName: this.contactName,
            contactFurigana: this.contactFurigana,
            contactDepartment: this.contactDepartment,
            contactPhone: this.contactPhone,
            contactFax: this.contactFax,
            contactEmail: this.contactEmail,
            mainOfficeName: this.mainOfficeName,
            mainOfficeAddress: this.mainOfficeAddress,
            mainOfficePhone: this.mainOfficePhone,
            mainOfficeOwnership: this.mainOfficeOwnership,
            mainOfficeSameAsApplicant: this.mainOfficeSameAsApplicant,
            personalLiabilityType: this.personalLiabilityType,
            personalLiabilityAmount: this.personalLiabilityAmount,
            propertyLiabilityType: this.propertyLiabilityType,
            propertyLiabilityAmount: this.propertyLiabilityAmount,
            transportTermsType: this.transportTermsType,
            routes: this.routes.map((r, i) => ({
                id: r.id || null,
                routeNumber: r.routeNumber,
                origin: r.origin,
                destination: r.destination,
                distance: r.distance,
                roadManager: r.roadManager,
                sortOrder: i + 1
            })),
            offices: this.offices.map((o, i) => ({
                id: o.id || null,
                name: o.name,
                address: o.address,
                phone: o.phone,
                fax: o.fax,
                ownership: o.ownership,
                sameAsMainOffice: o.sameAsMainOffice,
                sortOrder: i + 1,
                garages: (o.garages || []).map((g, j) => ({
                    id: g.id || null,
                    name: g.name,
                    address: g.address,
                    sameAsOffice: g.sameAsOffice,
                    capacity: g.capacity,
                    distanceFromOffice: g.distanceFromOffice,
                    adjacentToOffice: g.adjacentToOffice,
                    ownership: g.ownership,
                    coverType: g.coverType,
                    sortOrder: j + 1
                }))
            })),
            vehicles: this.vehicles.map((v, i) => ({
                id: v.id || null,
                registrationNumber: v.registrationNumber,
                chassisNumber: v.chassisNumber,
                carModel: v.carModel,
                modelYear: v.modelYear,
                passengerCapacity: v.passengerCapacity,
                length: v.length,
                width: v.width,
                height: v.height,
                weight: v.weight,
                ownershipType: v.ownershipType,
                sortOrder: i + 1
            })),
            deletedRouteIds: this.deletedRouteIds,
            deletedOfficeIds: this.deletedOfficeIds,
            deletedVehicleIds: this.deletedVehicleIds,
            deletedGarageIds: this.deletedGarageIds
        };
    }

    // ===== 保存 =====
    async handleSave() {
        if (!this.validateForm()) {
            this.showToast('エラー', '入力内容に不備があります。各タブを確認してください。', 'error');
            return;
        }

        this.isSaving = true;
        try {
            const request = this.buildSaveRequest();
            const newId = await saveApplication({ requestJson: JSON.stringify(request) });

            this.showToast('成功', '申請書を保存しました', 'success');

            if (!this._applicationId) {
                this._applicationId = newId;
            }

            // 削除IDリストをリセット
            this.deletedRouteIds = [];
            this.deletedOfficeIds = [];
            this.deletedVehicleIds = [];
            this.deletedGarageIds = [];

            // データ再読み込み
            await this.loadDetail();
        } catch (error) {
            this.showToast('エラー', error.body ? error.body.message : '保存に失敗しました', 'error');
        } finally {
            this.isSaving = false;
        }
    }

    handleCancel() {
        this.dispatchEvent(new CustomEvent('back'));
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}
