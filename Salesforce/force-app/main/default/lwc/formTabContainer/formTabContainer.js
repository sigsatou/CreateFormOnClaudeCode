import { LightningElement, api } from 'lwc';

const STATUS_ICON_MAP = {
    incomplete: { iconName: 'utility:routing_offline', variant: '' },
    error: { iconName: 'utility:error', variant: 'error' },
    complete: { iconName: 'utility:success', variant: 'success' }
};

export default class FormTabContainer extends LightningElement {
    @api tabs = [];
    @api activeTabName = '';

    get tabItems() {
        return this.tabs.map((tab) => {
            const isActive = tab.name === this.activeTabName;
            const statusInfo = STATUS_ICON_MAP[tab.status] || STATUS_ICON_MAP.incomplete;
            return {
                ...tab,
                isActive,
                liClass: `slds-tabs_default__item${isActive ? ' slds-is-active' : ''}`,
                iconName: statusInfo.iconName,
                iconClass: `slds-m-right_xx-small status-${tab.status || 'incomplete'}`
            };
        });
    }

    handleTabClick(event) {
        event.preventDefault();
        const tabName = event.currentTarget.dataset.name;
        this.dispatchEvent(new CustomEvent('tabchange', {
            detail: { tabName }
        }));
    }
}
