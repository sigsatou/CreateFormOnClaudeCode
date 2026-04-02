public class OrderDetailWrapper {
    @AuraEnabled public OrderWrapper header;
    @AuraEnabled public List<OrderItemWrapper> items;
    @AuraEnabled public Datetime submittedDate;
    @AuraEnabled public Datetime approvedDate;
    @AuraEnabled public String approvedByName;
    @AuraEnabled public String changeType;
    @AuraEnabled public String changeReason;
    @AuraEnabled public String originalOrderName;
}
