import { LightningElement, api } from 'lwc';

export default class ChildRecordList extends LightningElement {
    @api title = '';
    @api columns = [];
    @api records = [];
    @api addLabel = '追加';
    @api maxRecords = 0;

    get hasRecords() {
        return this.records && this.records.length > 0;
    }

    get canAdd() {
        if (this.maxRecords <= 0) {
            return true;
        }
        return !this.records || this.records.length < this.maxRecords;
    }

    handleAdd() {
        this.dispatchEvent(new CustomEvent('add'));
    }

    handleEdit(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        this.dispatchEvent(new CustomEvent('edit', { detail: { key } }));
    }

    handleRemove(event) {
        const key = parseInt(event.currentTarget.dataset.key, 10);
        this.dispatchEvent(new CustomEvent('remove', { detail: { key } }));
    }
}
