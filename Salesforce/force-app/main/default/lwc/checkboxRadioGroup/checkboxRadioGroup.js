import { LightningElement, api } from 'lwc';

export default class CheckboxRadioGroup extends LightningElement {
    @api label = '';
    @api options = [];
    @api value = '';
    @api required = false;

    handleChange(event) {
        this.dispatchEvent(new CustomEvent('change', {
            detail: { value: event.detail.value }
        }));
    }
}
