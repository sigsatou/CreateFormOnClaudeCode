public class OrderSaveRequest {
    @AuraEnabled public Id orderId;
    @AuraEnabled public Id accountId;
    @AuraEnabled public Date orderDate;
    @AuraEnabled public Date requestedDeliveryDate;
    @AuraEnabled public String remarks;
    @AuraEnabled public List<OrderItemSaveRequest> items;
}
