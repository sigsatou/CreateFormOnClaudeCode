public with sharing class ApprovalController {

    @AuraEnabled(cacheable=true)
    public static List<OrderWrapper> getPendingApprovals() {
        try {
            List<Order__c> orders = [
                SELECT Id, Name, Account__r.Name, Account__c,
                       OrderDate__c, RequestedDeliveryDate__c,
                       Status__c, TotalAmount__c, Remarks__c,
                       OwnerId, Owner.Name
                FROM Order__c
                WHERE Status__c = '申請中'
                ORDER BY SubmittedDate__c ASC
                LIMIT 200
            ];

            List<OrderWrapper> wrappers = new List<OrderWrapper>();
            for (Order__c ord : orders) {
                OrderWrapper ow = new OrderWrapper();
                ow.id = ord.Id;
                ow.name = ord.Name;
                ow.accountName = ord.Account__r.Name;
                ow.accountId = ord.Account__c;
                ow.orderDate = ord.OrderDate__c;
                ow.requestedDeliveryDate = ord.RequestedDeliveryDate__c;
                ow.status = ord.Status__c;
                ow.totalAmount = ord.TotalAmount__c;
                ow.remarks = ord.Remarks__c;
                ow.ownerName = ord.Owner.Name;
                wrappers.add(ow);
            }
            return wrappers;
        } catch (Exception e) {
            throw new AuraHandledException('データの取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void approveOrder(Id orderId) {
        try {
            OrderService.updateStatus(orderId, '承認済み');

            try {
                NotificationService.notifyApprovalResult(orderId, '承認');
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, '通知送信エラー: ' + e.getMessage());
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('承認処理に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void rejectOrder(Id orderId) {
        try {
            OrderService.updateStatus(orderId, '却下');

            try {
                NotificationService.notifyApprovalResult(orderId, '却下');
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, '通知送信エラー: ' + e.getMessage());
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('却下処理に失敗しました: ' + e.getMessage());
        }
    }
}
