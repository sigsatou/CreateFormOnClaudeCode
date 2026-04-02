import { LightningElement, api } from 'lwc';

export default class FormSection extends LightningElement {
    @api title = '';
    @api collapsible = false;

    _isExpanded = true;

    @api
    get isExpanded() {
        return this._isExpanded;
    }
    set isExpanded(value) {
        this._isExpanded = value;
    }

    get isContentVisible() {
        return !this.collapsible || this._isExpanded;
    }

    get expandIcon() {
        return this._isExpanded ? 'utility:chevrondown' : 'utility:chevronright';
    }

    get expandLabel() {
        return this._isExpanded ? '折りたたむ' : '展開する';
    }

    handleToggle() {
        this._isExpanded = !this._isExpanded;
    }
}
