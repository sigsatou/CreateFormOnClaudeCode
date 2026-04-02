public with sharing class PurchaseController {

    @AuraEnabled(cacheable=true)
    public static List<OrderWrapper> getApprovedOrders() {
        try {
            List<Order__c> orders = [
                SELECT Id, Name, Account__r.Name, Account__c,
                       OrderDate__c, RequestedDeliveryDate__c,
                       Status__c, TotalAmount__c, Remarks__c,
                       OwnerId, Owner.Name
                FROM Order__c
                WHERE Status__c IN ('承認済み', '発注処理中', '納期確認中')
                ORDER BY ApprovedDate__c ASC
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
    public static void updateOrderItems(String itemsJson) {
        try {
            List<OrderItemUpdateRequest> items = (List<OrderItemUpdateRequest>) JSON.deserialize(itemsJson, List<OrderItemUpdateRequest>.class);
            if (items == null || items.isEmpty()) {
                return;
            }

            List<OrderItem__c> itemsToUpdate = new List<OrderItem__c>();
            for (OrderItemUpdateRequest req : items) {
                OrderItem__c item = new OrderItem__c(Id = req.itemId);
                item.IsOrdered__c = req.isOrdered;
                item.PurchaseUnitPrice__c = req.purchaseUnitPrice;
                item.PurchaseDeliveryDate__c = req.purchaseDeliveryDate;
                itemsToUpdate.add(item);
            }
            update itemsToUpdate;

            if (!itemsToUpdate.isEmpty()) {
                OrderItem__c firstItem = [
                    SELECT Order__c, Order__r.Status__c
                    FROM OrderItem__c
                    WHERE Id = :itemsToUpdate[0].Id
                        LIMIT 1
                ];
                if (firstItem.Order__r.Status__c == '承認済み') {
                    OrderService.updateStatus(firstItem.Order__c, '発注処理中');
                }
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('発注情報の更新に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void completeOrder(Id orderId) {
        try {
            if (!OrderService.areAllItemsOrdered(orderId)) {
                throw new AuraHandledException('未発注の明細があります。全ての明細にチェックを入れてください');
            }

            OrderService.updateStatus(orderId, '発注済み');

            try {
                NotificationService.notifyOrderCompleted(orderId);
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, '通知送信エラー: ' + e.getMessage());
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('発注完了処理に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void notifyDeliveryDateChange(Id orderId, List<Id> itemIds) {
        try {
            List<OrderItem__c> items = [
                SELECT Id
                FROM OrderItem__c
                WHERE Id IN :itemIds
                AND DeliveryDateChanged__c = true
            ];

            List<Id> changedItemIds = new List<Id>();
            for (OrderItem__c item : items) {
                changedItemIds.add(item.Id);
            }

            if (!changedItemIds.isEmpty()) {
                List<OrderItem__c> itemsToUpdate = new List<OrderItem__c>();
                for (Id itemId : changedItemIds) {
                    itemsToUpdate.add(new OrderItem__c(
                        Id = itemId,
                        DeliveryApproval__c = '承認待ち'
                    ));
                }
                update itemsToUpdate;

                Order__c ord = [
                    SELECT Status__c
                    FROM Order__c
                    WHERE Id = :orderId
                        LIMIT 1
                ];
                if (ord.Status__c == '発注処理中') {
                    OrderService.updateStatus(orderId, '納期確認中');
                }

                NotificationService.notifyDeliveryDateChange(orderId, changedItemIds);
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('納期変更通知の送信に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void respondDeliveryApproval(Id orderItemId, String response) {
        try {
            if (response != 'OK' && response != 'NG') {
                throw new AuraHandledException('回答はOKまたはNGを選択してください');
            }

            OrderItem__c item = [
                SELECT Id, Order__c
                FROM OrderItem__c
                WHERE Id = :orderItemId
                LIMIT 1
            ];

            item.DeliveryApproval__c = response;
            update item;

            try {
                NotificationService.notifyDeliveryApprovalResponse(item.Order__c, orderItemId, response);
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, '通知送信エラー: ' + e.getMessage());
            }

            if (response == 'OK') {
                List<OrderItem__c> pendingItems = [
                    SELECT Id
                    FROM OrderItem__c
                    WHERE Order__c = :item.Order__c
                    AND DeliveryApproval__c = '承認待ち'
                    ];
                if (pendingItems.isEmpty()) {
                    Order__c ord = [
                        SELECT Status__c
                        FROM Order__c
                        WHERE Id = :item.Order__c
                                LIMIT 1
                    ];
                    if (ord.Status__c == '納期確認中') {
                        OrderService.updateStatus(item.Order__c, '発注処理中');
                    }
                }
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('納期回答の処理に失敗しました: ' + e.getMessage());
        }
    }
}
