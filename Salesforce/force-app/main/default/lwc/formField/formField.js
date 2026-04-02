import { LightningElement, api } from 'lwc';

let fieldCounter = 0;

export default class FormField extends LightningElement {
    @api label = '';
    @api required = false;
    @api errorMessage = '';
    @api helpText = '';

    _fieldId;

    connectedCallback() {
        fieldCounter += 1;
        this._fieldId = `form-field-${fieldCounter}`;
    }

    get helpId() {
        return this.helpText ? `${this._fieldId}-help` : undefined;
    }

    get controlClass() {
        return `slds-form-element__control${this.errorMessage ? ' slds-has-error' : ''}`;
    }
}
