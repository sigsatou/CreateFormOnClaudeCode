public class OrderItemUpdateRequest {
    @AuraEnabled public Id itemId;
    @AuraEnabled public Boolean isOrdered;
    @AuraEnabled public Decimal purchaseUnitPrice;
    @AuraEnabled public Date purchaseDeliveryDate;
}
