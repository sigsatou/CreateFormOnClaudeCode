public class OrderWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public String accountName;
    @AuraEnabled public Id accountId;
    @AuraEnabled public Date orderDate;
    @AuraEnabled public Date requestedDeliveryDate;
    @AuraEnabled public String status;
    @AuraEnabled public Decimal totalAmount;
    @AuraEnabled public String remarks;
    @AuraEnabled public String ownerName;
}
