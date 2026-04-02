public class OrderItemSaveRequest {
    @AuraEnabled public Id itemId;
    @AuraEnabled public Id productId;
    @AuraEnabled public Integer quantity;
    @AuraEnabled public Decimal unitPrice;
}
