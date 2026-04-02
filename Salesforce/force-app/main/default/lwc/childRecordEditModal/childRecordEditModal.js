import { LightningElement, api } from 'lwc';

export default class ChildRecordEditModal extends LightningElement {
    @api title = '';
    @api isOpen = false;
    @api size = 'medium';

    get modalContainerClass() {
        const sizeClass = this.size === 'large' ? 'slds-modal__container_large' : '';
        return `slds-modal__container ${sizeClass}`;
    }

    handleClose() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleSave() {
        this.dispatchEvent(new CustomEvent('save'));
    }
}
