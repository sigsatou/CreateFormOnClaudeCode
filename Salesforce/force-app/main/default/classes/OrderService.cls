public with sharing class OrderService {

    private static final Map<String, Set<String>> STATUS_TRANSITIONS = new Map<String, Set<String>>{
        '下書き' => new Set<String>{ '申請中' },
        '申請中' => new Set<String>{ '承認済み', '却下' },
        '却下' => new Set<String>{ '申請中' },
        '承認済み' => new Set<String>{ '発注処理中' },
        '発注処理中' => new Set<String>{ '発注済み', '納期確認中' },
        '納期確認中' => new Set<String>{ '発注処理中' },
        '発注済み' => new Set<String>{ '完了' }
    };

    public static void validateStatusTransition(String currentStatus, String newStatus) {
        Set<String> allowedStatuses = STATUS_TRANSITIONS.get(currentStatus);
        if (allowedStatuses == null || !allowedStatuses.contains(newStatus)) {
            throw new AuraHandledException(
                'ステータスを「' + currentStatus + '」から「' + newStatus + '」に変更することはできません'
            );
        }
    }

    public static void updateStatus(Id orderId, String newStatus) {
        Order__c ord = [
            SELECT Id, Status__c
            FROM Order__c
            WHERE Id = :orderId
            LIMIT 1
        ];
        validateStatusTransition(ord.Status__c, newStatus);

        ord.Status__c = newStatus;

        if (newStatus == '申請中') {
            ord.SubmittedDate__c = Datetime.now();
        } else if (newStatus == '承認済み') {
            ord.ApprovedDate__c = Datetime.now();
            ord.ApprovedBy__c = UserInfo.getUserId();
        }

        update ord;
    }

    public static Boolean areAllItemsOrdered(Id orderId) {
        Integer uncheckedCount = [
            SELECT COUNT()
            FROM OrderItem__c
            WHERE Order__c = :orderId
            AND IsOrdered__c = false
        ];
        return uncheckedCount == 0;
    }

    public static Order__c cloneOrderForChange(Id originalOrderId, String changeType) {
        Order__c original = [
            SELECT Id, Name, Account__c, OrderDate__c, RequestedDeliveryDate__c,
                   Remarks__c,
                   (SELECT Id, Product__c, Quantity__c, UnitPrice__c
                    FROM OrderItems__r)
            FROM Order__c
            WHERE Id = :originalOrderId
            LIMIT 1
        ];

        Order__c newOrder = new Order__c(
            Account__c = original.Account__c,
            OrderDate__c = Date.today(),
            RequestedDeliveryDate__c = original.RequestedDeliveryDate__c,
            Remarks__c = original.Remarks__c,
            Status__c = '下書き',
            ChangeType__c = changeType,
            OriginalOrder__c = originalOrderId
        );
        insert newOrder;

        if (changeType == '変更') {
            List<OrderItem__c> newItems = new List<OrderItem__c>();
            for (OrderItem__c item : original.OrderItems__r) {
                newItems.add(new OrderItem__c(
                    Order__c = newOrder.Id,
                    Product__c = item.Product__c,
                    Quantity__c = item.Quantity__c,
                    UnitPrice__c = item.UnitPrice__c
                ));
            }
            if (!newItems.isEmpty()) {
                insert newItems;
            }
        }

        return newOrder;
    }
}
