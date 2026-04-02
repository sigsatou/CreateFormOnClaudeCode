public with sharing class OrderController {

    @AuraEnabled(cacheable=true)
    public static List<OrderWrapper> getOrders(String statusFilter) {
        try {
            String userId = UserInfo.getUserId();
            List<Order__c> orders;

            if (String.isBlank(statusFilter)) {
                orders = [
                    SELECT Id, Name, Account__r.Name, Account__c,
                           OrderDate__c, RequestedDeliveryDate__c,
                           Status__c, TotalAmount__c, Remarks__c,
                           OwnerId, Owner.Name
                    FROM Order__c
                    WHERE OwnerId = :userId
                    ORDER BY OrderDate__c DESC
                    LIMIT 200
                ];
            } else {
                orders = [
                    SELECT Id, Name, Account__r.Name, Account__c,
                           OrderDate__c, RequestedDeliveryDate__c,
                           Status__c, TotalAmount__c, Remarks__c,
                           OwnerId, Owner.Name
                    FROM Order__c
                    WHERE OwnerId = :userId
                    AND Status__c = :statusFilter
                    ORDER BY OrderDate__c DESC
                    LIMIT 200
                ];
            }

            return toOrderWrappers(orders);
        } catch (Exception e) {
            throw new AuraHandledException('データの取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static OrderDetailWrapper getOrderDetail(Id orderId) {
        try {
            Order__c ord = [
                SELECT Id, Name, Account__c, Account__r.Name,
                       OrderDate__c, RequestedDeliveryDate__c,
                       Status__c, TotalAmount__c, Remarks__c,
                       SubmittedDate__c, ApprovedDate__c, ApprovedBy__r.Name,
                       ChangeType__c, ChangeReason__c, OriginalOrder__r.Name,
                       OwnerId, Owner.Name,
                       (SELECT Id, Name, Product__c, Product__r.Name,
                               Quantity__c, UnitPrice__c, Amount__c,
                               IsOrdered__c, PurchaseUnitPrice__c,
                               PurchaseDeliveryDate__c, PriceDiscrepancy__c,
                               DeliveryDateChanged__c, DeliveryApproval__c
                        FROM OrderItems__r
                        ORDER BY Name ASC)
                FROM Order__c
                WHERE Id = :orderId
                LIMIT 1
            ];

            OrderDetailWrapper detail = new OrderDetailWrapper();
            detail.header = toOrderWrapper(ord);
            detail.items = new List<OrderItemWrapper>();
            detail.submittedDate = ord.SubmittedDate__c;
            detail.approvedDate = ord.ApprovedDate__c;
            detail.approvedByName = ord.ApprovedBy__r.Name;
            detail.changeType = ord.ChangeType__c;
            detail.changeReason = ord.ChangeReason__c;
            detail.originalOrderName = ord.OriginalOrder__r.Name;

            for (OrderItem__c item : ord.OrderItems__r) {
                OrderItemWrapper itemWrapper = new OrderItemWrapper();
                itemWrapper.id = item.Id;
                itemWrapper.name = item.Name;
                itemWrapper.productId = item.Product__c;
                itemWrapper.productName = item.Product__r.Name;
                itemWrapper.quantity = item.Quantity__c != null ? item.Quantity__c.intValue() : 0;
                itemWrapper.unitPrice = item.UnitPrice__c;
                itemWrapper.amount = item.Amount__c;
                itemWrapper.isOrdered = item.IsOrdered__c;
                itemWrapper.purchaseUnitPrice = item.PurchaseUnitPrice__c;
                itemWrapper.purchaseDeliveryDate = item.PurchaseDeliveryDate__c;
                itemWrapper.priceDiscrepancy = item.PriceDiscrepancy__c;
                itemWrapper.deliveryDateChanged = item.DeliveryDateChanged__c;
                itemWrapper.deliveryApproval = item.DeliveryApproval__c;
                detail.items.add(itemWrapper);
            }

            return detail;
        } catch (Exception e) {
            throw new AuraHandledException('データの取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Id saveOrder(String requestJson) {
        try {
            OrderSaveRequest request = (OrderSaveRequest) JSON.deserialize(requestJson, OrderSaveRequest.class);
            if (request.requestedDeliveryDate == null) {
                throw new AuraHandledException('納期希望日を入力してください');
            }
            if (request.items == null || request.items.isEmpty()) {
                throw new AuraHandledException('受注明細を1行以上入力してください');
            }

            Order__c ord;
            if (request.orderId != null) {
                ord = [
                    SELECT Id, Status__c
                    FROM Order__c
                    WHERE Id = :request.orderId
                        LIMIT 1
                ];
                ord.Account__c = request.accountId;
                ord.OrderDate__c = request.orderDate;
                ord.RequestedDeliveryDate__c = request.requestedDeliveryDate;
                ord.Remarks__c = request.remarks;
                update ord;
            } else {
                ord = new Order__c(
                    Account__c = request.accountId,
                    OrderDate__c = request.orderDate,
                    RequestedDeliveryDate__c = request.requestedDeliveryDate,
                    Remarks__c = request.remarks,
                    Status__c = '下書き'
                );
                insert ord;
            }

            List<OrderItem__c> itemsToUpsert = new List<OrderItem__c>();
            for (OrderItemSaveRequest itemReq : request.items) {
                OrderItem__c item = new OrderItem__c();
                if (itemReq.itemId != null) {
                    item.Id = itemReq.itemId;
                } else {
                    item.Order__c = ord.Id;
                }
                item.Product__c = itemReq.productId;
                item.Quantity__c = itemReq.quantity;
                item.UnitPrice__c = itemReq.unitPrice;
                itemsToUpsert.add(item);
            }
            upsert itemsToUpsert;

            return ord.Id;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('データの保存に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void deleteOrderItem(Id orderItemId) {
        try {
            OrderItem__c item = [
                SELECT Id
                FROM OrderItem__c
                WHERE Id = :orderItemId
                LIMIT 1
            ];
            delete item;
        } catch (Exception e) {
            throw new AuraHandledException('明細の削除に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void submitForApproval(Id orderId) {
        try {
            Order__c ord = [
                SELECT Id, Status__c, Account__c, OwnerId,
                       (SELECT Id FROM OrderItems__r LIMIT 1)
                FROM Order__c
                WHERE Id = :orderId
                LIMIT 1
            ];

            if (ord.Account__c == null) {
                throw new AuraHandledException('顧客を選択してください');
            }
            if (ord.OrderItems__r.isEmpty()) {
                throw new AuraHandledException('受注明細を1行以上入力してください');
            }

            OrderService.updateStatus(orderId, '申請中');

            try {
                Id managerId = getManagerId(ord.OwnerId);
                if (managerId != null) {
                    NotificationService.notifyApprovalRequest(orderId, managerId);
                }
            } catch (Exception e) {
                System.debug(LoggingLevel.ERROR, '通知送信エラー: ' + e.getMessage());
            }
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('承認申請に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Decimal getUnitPrice(Id productId, Integer quantity) {
        try {
            Decimal unitPrice = PriceService.findUnitPrice(productId, quantity);
            if (unitPrice == null) {
                throw new AuraHandledException('この数量に対応する単価が見つかりません');
            }
            return unitPrice;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('単価の取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Id createChangeRequest(Id originalOrderId, String changeType, String changeReason) {
        try {
            if (String.isBlank(changeType)) {
                throw new AuraHandledException('変更種別を選択してください');
            }
            if (changeType == 'キャンセル' && String.isBlank(changeReason)) {
                throw new AuraHandledException('キャンセル理由を入力してください');
            }

            Order__c newOrder = OrderService.cloneOrderForChange(originalOrderId, changeType);

            if (String.isNotBlank(changeReason)) {
                newOrder.ChangeReason__c = changeReason;
                update newOrder;
            }

            return newOrder.Id;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('変更申請の作成に失敗しました: ' + e.getMessage());
        }
    }

    private static List<OrderWrapper> toOrderWrappers(List<Order__c> orders) {
        List<OrderWrapper> wrappers = new List<OrderWrapper>();
        for (Order__c ord : orders) {
            wrappers.add(toOrderWrapper(ord));
        }
        return wrappers;
    }

    private static OrderWrapper toOrderWrapper(Order__c ord) {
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
        return ow;
    }

    private static Id getManagerId(Id userId) {
        List<User> users = [
            SELECT ManagerId
            FROM User
            WHERE Id = :userId
            LIMIT 1
        ];
        if (!users.isEmpty() && users[0].ManagerId != null) {
            return users[0].ManagerId;
        }
        return null;
    }
}
