public without sharing class NotificationService {

    private static Id getNotificationTypeId() {
        List<CustomNotificationType> types = [
            SELECT Id
            FROM CustomNotificationType
            WHERE DeveloperName = 'OrderNotification'
            LIMIT 1
        ];
        if (types.isEmpty()) {
            return null;
        }
        return types[0].Id;
    }

    private static void sendNotification(String title, String body, Id targetId, Set<String> recipientIds) {
        if (Test.isRunningTest()) {
            return;
        }
        Id notifTypeId = getNotificationTypeId();
        if (notifTypeId == null) {
            return;
        }
        try {
            Messaging.CustomNotification notification = new Messaging.CustomNotification();
            notification.setTitle(title);
            notification.setBody(body);
            notification.setNotificationTypeId(notifTypeId);
            notification.setTargetId(targetId);
            notification.send(recipientIds);
        } catch (Exception e) {
            System.debug(LoggingLevel.ERROR, '通知送信エラー: ' + e.getMessage());
        }
    }

    public static void notifyApprovalRequest(Id orderId, Id managerId) {
        Order__c ord = [
            SELECT Name, Account__r.Name, TotalAmount__c
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];
        String title = '承認申請: ' + ord.Name;
        String body = ord.Account__r.Name + ' / 合計: ¥' + String.valueOf(ord.TotalAmount__c);
        sendNotification(title, body, orderId, new Set<String>{ managerId });
    }

    public static void notifyApprovalResult(Id orderId, String result) {
        Order__c ord = [
            SELECT Name, OwnerId, Account__r.Name
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];
        String title = (result == '承認' ? '承認完了: ' : '却下: ') + ord.Name;
        String body = ord.Account__r.Name + ' の受注が' + result + 'されました';
        sendNotification(title, body, orderId, new Set<String>{ ord.OwnerId });
    }

    public static void notifyOrderCompleted(Id orderId) {
        Order__c ord = [
            SELECT Name, OwnerId, Account__r.Name
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];
        String title = '発注完了: ' + ord.Name;
        String body = ord.Account__r.Name + ' の発注処理が完了しました';
        sendNotification(title, body, orderId, new Set<String>{ ord.OwnerId });
    }

    public static void notifyDeliveryDateChange(Id orderId, List<Id> itemIds) {
        Order__c ord = [
            SELECT Name, OwnerId, Account__r.Name
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];
        String title = '納期変更: ' + ord.Name;
        String body = ord.Account__r.Name + ' の納期が変更されました（' + itemIds.size() + '件）';
        sendNotification(title, body, orderId, new Set<String>{ ord.OwnerId });
    }

    public static void notifyDeliveryApprovalResponse(Id orderId, Id itemId, String response) {
        Order__c ord = [
            SELECT Name, LastModifiedById
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];
        String title = '納期回答: ' + ord.Name;
        String body = '納期変更に対する回答: ' + response;
        sendNotification(title, body, orderId, new Set<String>{ ord.LastModifiedById });
    }
}
