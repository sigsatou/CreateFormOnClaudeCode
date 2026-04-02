@IsTest
private class OrderControllerTest {

    @TestSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'テスト取引先');
        insert acc;

        Product__c product = new Product__c(
            Name = 'テスト商品A',
            ProductCode__c = 'TST-001',
            Category__c = '資材',
            IsActive__c = true
        );
        insert product;

        PriceTable__c priceTable = new PriceTable__c(
            Product__c = product.Id,
            MinQuantity__c = 1,
            MaxQuantity__c = 999,
            UnitPrice__c = 1000
        );
        insert priceTable;

        Order__c ord = new Order__c(
            Account__c = acc.Id,
            OrderDate__c = Date.today(),
            RequestedDeliveryDate__c = Date.today().addDays(30),
            Status__c = '下書き'
        );
        insert ord;

        OrderItem__c item = new OrderItem__c(
            Order__c = ord.Id,
            Product__c = product.Id,
            Quantity__c = 10,
            UnitPrice__c = 1000
        );
        insert item;
    }

    @IsTest
    static void testGetOrders_asOwner() {
        Test.startTest();
        List<OrderWrapper> orders = OrderController.getOrders('');
        Test.stopTest();

        System.assert(!orders.isEmpty(), '自分の受注が取得できるべき');
        System.assertEquals('テスト取引先', orders[0].accountName, '顧客名が正しいこと');
    }

    @IsTest
    static void testGetOrders_withStatusFilter() {
        Test.startTest();
        List<OrderWrapper> draftOrders = OrderController.getOrders('下書き');
        List<OrderWrapper> submittedOrders = OrderController.getOrders('申請中');
        Test.stopTest();

        System.assert(!draftOrders.isEmpty(), '下書き受注が取得できるべき');
        System.assert(submittedOrders.isEmpty(), '申請中の受注はないはず');
    }

    @IsTest
    static void testGetOrderDetail_withItems() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        OrderDetailWrapper detail = OrderController.getOrderDetail(ord.Id);
        Test.stopTest();

        System.assertNotEquals(null, detail, '詳細が取得できるべき');
        System.assertNotEquals(null, detail.header, 'ヘッダーが存在するべき');
        System.assert(!detail.items.isEmpty(), '明細が存在するべき');
        System.assertEquals('テスト商品A', detail.items[0].productName, '商品名が正しいこと');
    }

    @IsTest
    static void testSaveOrder_new() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        OrderSaveRequest request = new OrderSaveRequest();
        request.accountId = acc.Id;
        request.orderDate = Date.today();
        request.requestedDeliveryDate = Date.today().addDays(14);
        request.remarks = 'テスト備考';
        request.items = new List<OrderItemSaveRequest>();

        OrderItemSaveRequest itemReq = new OrderItemSaveRequest();
        itemReq.productId = product.Id;
        itemReq.quantity = 5;
        itemReq.unitPrice = 1000;
        request.items.add(itemReq);

        Test.startTest();
        Id newOrderId = OrderController.saveOrder(JSON.serialize(request));
        Test.stopTest();

        System.assertNotEquals(null, newOrderId, '受注IDが返されるべき');
        Order__c saved = [SELECT Status__c, Remarks__c FROM Order__c WHERE Id = :newOrderId];
        System.assertEquals('下書き', saved.Status__c, 'ステータスが下書きであるべき');
        System.assertEquals('テスト備考', saved.Remarks__c, '備考が保存されるべき');
    }

    @IsTest
    static void testSaveOrder_update() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        Account acc = [SELECT Id FROM Account LIMIT 1];
        OrderItem__c existingItem = [SELECT Id, Product__c FROM OrderItem__c WHERE Order__c = :ord.Id LIMIT 1];

        OrderSaveRequest request = new OrderSaveRequest();
        request.orderId = ord.Id;
        request.accountId = acc.Id;
        request.orderDate = Date.today();
        request.requestedDeliveryDate = Date.today().addDays(60);
        request.remarks = '更新後の備考';
        request.items = new List<OrderItemSaveRequest>();

        OrderItemSaveRequest itemReq = new OrderItemSaveRequest();
        itemReq.itemId = existingItem.Id;
        itemReq.productId = existingItem.Product__c;
        itemReq.quantity = 20;
        itemReq.unitPrice = 800;
        request.items.add(itemReq);

        Test.startTest();
        Id updatedOrderId = OrderController.saveOrder(JSON.serialize(request));
        Test.stopTest();

        System.assertEquals(ord.Id, updatedOrderId, '同じ受注IDが返されるべき');
        Order__c updated = [SELECT Remarks__c FROM Order__c WHERE Id = :updatedOrderId];
        System.assertEquals('更新後の備考', updated.Remarks__c, '備考が更新されるべき');
    }

    @IsTest
    static void testDeleteOrderItem() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        OrderItem__c extraItem = new OrderItem__c(
            Order__c = ord.Id,
            Product__c = product.Id,
            Quantity__c = 5,
            UnitPrice__c = 500
        );
        insert extraItem;

        Test.startTest();
        OrderController.deleteOrderItem(extraItem.Id);
        Test.stopTest();

        List<OrderItem__c> remaining = [SELECT Id FROM OrderItem__c WHERE Id = :extraItem.Id];
        System.assert(remaining.isEmpty(), '明細が削除されるべき');
    }

    @IsTest
    static void testSubmitForApproval() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        OrderController.submitForApproval(ord.Id);
        Test.stopTest();

        Order__c updated = [SELECT Status__c, SubmittedDate__c FROM Order__c WHERE Id = :ord.Id];
        System.assertEquals('申請中', updated.Status__c, 'ステータスが申請中になるべき');
        System.assertNotEquals(null, updated.SubmittedDate__c, '申請日時が設定されるべき');
    }

    @IsTest
    static void testSubmitForApproval_missingRequired() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Order__c ordNoItems = new Order__c(
            Account__c = acc.Id,
            OrderDate__c = Date.today(),
            RequestedDeliveryDate__c = Date.today().addDays(30),
            Status__c = '下書き'
        );
        insert ordNoItems;

        Test.startTest();
        try {
            OrderController.submitForApproval(ordNoItems.Id);
            System.assert(false, '明細なしで例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetUnitPrice_found() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        Test.startTest();
        Decimal price = OrderController.getUnitPrice(product.Id, 50);
        Test.stopTest();

        System.assertEquals(1000, price, '単価1000が返されるべき');
    }

    @IsTest
    static void testGetUnitPrice_notFound() {
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        Test.startTest();
        try {
            OrderController.getUnitPrice(product.Id, 10000);
            System.assert(false, '該当なしで例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }
        Test.stopTest();
    }

    @IsTest
    static void testCreateChangeRequest() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        Id newOrderId = OrderController.createChangeRequest(ord.Id, '変更', 'テスト変更理由');
        Test.stopTest();

        System.assertNotEquals(null, newOrderId, '新しい受注IDが返されるべき');
        Order__c newOrder = [
            SELECT ChangeType__c, ChangeReason__c, OriginalOrder__c, Status__c
            FROM Order__c
            WHERE Id = :newOrderId
        ];
        System.assertEquals('変更', newOrder.ChangeType__c, '変更種別が設定されるべき');
        System.assertEquals('テスト変更理由', newOrder.ChangeReason__c, '変更理由が設定されるべき');
        System.assertEquals(ord.Id, newOrder.OriginalOrder__c, '元受注が設定されるべき');
        System.assertEquals('下書き', newOrder.Status__c, 'ステータスが下書きであるべき');

        List<OrderItem__c> clonedItems = [
            SELECT Id FROM OrderItem__c WHERE Order__c = :newOrderId
        ];
        System.assert(!clonedItems.isEmpty(), '明細がクローンされるべき');
    }

    @IsTest
    static void testCreateChangeRequest_cancel() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        Id newOrderId = OrderController.createChangeRequest(ord.Id, 'キャンセル', 'キャンセル理由');
        Test.stopTest();

        System.assertNotEquals(null, newOrderId, '新しい受注IDが返されるべき');
        Order__c newOrder = [SELECT ChangeType__c FROM Order__c WHERE Id = :newOrderId];
        System.assertEquals('キャンセル', newOrder.ChangeType__c, 'キャンセル種別が設定されるべき');
    }

    @IsTest
    static void testCreateChangeRequest_cancelWithoutReason() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        try {
            OrderController.createChangeRequest(ord.Id, 'キャンセル', '');
            System.assert(false, 'キャンセル理由なしで例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetOrders_bulk() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        List<Order__c> bulkOrders = new List<Order__c>();
        for (Integer i = 0; i < 200; i++) {
            bulkOrders.add(new Order__c(
                Account__c = acc.Id,
                OrderDate__c = Date.today(),
                RequestedDeliveryDate__c = Date.today().addDays(30),
                Status__c = '下書き'
            ));
        }
        insert bulkOrders;

        List<OrderItem__c> bulkItems = new List<OrderItem__c>();
        for (Order__c o : bulkOrders) {
            bulkItems.add(new OrderItem__c(
                Order__c = o.Id,
                Product__c = product.Id,
                Quantity__c = 1,
                UnitPrice__c = 100
            ));
        }
        insert bulkItems;

        Test.startTest();
        List<OrderWrapper> orders = OrderController.getOrders('');
        Test.stopTest();

        System.assert(orders.size() <= 200, '最大200件が取得されるべき');
    }
}
