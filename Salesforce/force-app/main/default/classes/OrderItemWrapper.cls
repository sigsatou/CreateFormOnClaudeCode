public class OrderItemWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public Id productId;
    @AuraEnabled public String productName;
    @AuraEnabled public Integer quantity;
    @AuraEnabled public Decimal unitPrice;
    @AuraEnabled public Decimal amount;
    @AuraEnabled public Boolean isOrdered;
    @AuraEnabled public Decimal purchaseUnitPrice;
    @AuraEnabled public Date purchaseDeliveryDate;
    @AuraEnabled public Boolean priceDiscrepancy;
    @AuraEnabled public Boolean deliveryDateChanged;
    @AuraEnabled public String deliveryApproval;
}
