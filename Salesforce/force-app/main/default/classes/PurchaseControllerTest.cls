@IsTest
private class PurchaseControllerTest {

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

        Order__c ord = new Order__c(
            Account__c = acc.Id,
            OrderDate__c = Date.today(),
            RequestedDeliveryDate__c = Date.today().addDays(30),
            Status__c = '承認済み',
            ApprovedDate__c = Datetime.now(),
            ApprovedBy__c = UserInfo.getUserId()
        );
        insert ord;

        List<OrderItem__c> items = new List<OrderItem__c>{
            new OrderItem__c(
                Order__c = ord.Id,
                Product__c = product.Id,
                Quantity__c = 10,
                UnitPrice__c = 1000,
                IsOrdered__c = false
            ),
            new OrderItem__c(
                Order__c = ord.Id,
                Product__c = product.Id,
                Quantity__c = 20,
                UnitPrice__c = 800,
                IsOrdered__c = false
            )
        };
        insert items;
    }

    @IsTest
    static void testGetApprovedOrders() {
        Test.startTest();
        List<OrderWrapper> orders = PurchaseController.getApprovedOrders();
        Test.stopTest();

        System.assert(!orders.isEmpty(), '承認済み受注が取得できるべき');
    }

    @IsTest
    static void testUpdateOrderItems() {
        List<OrderItem__c> items = [SELECT Id FROM OrderItem__c];

        List<OrderItemUpdateRequest> requests = new List<OrderItemUpdateRequest>();
        for (OrderItem__c item : items) {
            OrderItemUpdateRequest req = new OrderItemUpdateRequest();
            req.itemId = item.Id;
            req.isOrdered = true;
            req.purchaseUnitPrice = 950;
            req.purchaseDeliveryDate = Date.today().addDays(25);
            requests.add(req);
        }

        Test.startTest();
        PurchaseController.updateOrderItems(JSON.serialize(requests));
        Test.stopTest();

        List<OrderItem__c> updated = [
            SELECT IsOrdered__c, PurchaseUnitPrice__c, PurchaseDeliveryDate__c
            FROM OrderItem__c
        ];
        for (OrderItem__c item : updated) {
            System.assertEquals(true, item.IsOrdered__c, '発注済みフラグが設定されるべき');
            System.assertEquals(950, item.PurchaseUnitPrice__c, '発注単価が設定されるべき');
        }

        Order__c ord = [SELECT Status__c FROM Order__c LIMIT 1];
        System.assertEquals('発注処理中', ord.Status__c, 'ステータスが発注処理中になるべき');
    }

    @IsTest
    static void testCompleteOrder_allChecked() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        ord.Status__c = '発注処理中';
        update ord;

        List<OrderItem__c> items = [SELECT Id FROM OrderItem__c WHERE Order__c = :ord.Id];
        for (OrderItem__c item : items) {
            item.IsOrdered__c = true;
        }
        update items;

        Test.startTest();
        PurchaseController.completeOrder(ord.Id);
        Test.stopTest();

        Order__c updated = [SELECT Status__c FROM Order__c WHERE Id = :ord.Id];
        System.assertEquals('発注済み', updated.Status__c, 'ステータスが発注済みになるべき');
    }

    @IsTest
    static void testCompleteOrder_notAllChecked() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        ord.Status__c = '発注処理中';
        update ord;

        Test.startTest();
        try {
            PurchaseController.completeOrder(ord.Id);
            System.assert(false, '未チェック明細がある場合に例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }
        Test.stopTest();
    }

    @IsTest
    static void testNotifyDeliveryDateChange() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        ord.Status__c = '発注処理中';
        update ord;

        List<OrderItem__c> items = [SELECT Id FROM OrderItem__c WHERE Order__c = :ord.Id];
        for (OrderItem__c item : items) {
            item.IsOrdered__c = true;
            item.PurchaseDeliveryDate__c = Date.today().addDays(60);
        }
        update items;

        List<Id> itemIds = new List<Id>();
        for (OrderItem__c item : items) {
            itemIds.add(item.Id);
        }

        Test.startTest();
        PurchaseController.notifyDeliveryDateChange(ord.Id, itemIds);
        Test.stopTest();

        Order__c updated = [SELECT Status__c FROM Order__c WHERE Id = :ord.Id];
        System.assertEquals('納期確認中', updated.Status__c, 'ステータスが納期確認中になるべき');

        List<OrderItem__c> updatedItems = [
            SELECT DeliveryApproval__c
            FROM OrderItem__c
            WHERE Order__c = :ord.Id
        ];
        for (OrderItem__c item : updatedItems) {
            System.assertEquals('承認待ち', item.DeliveryApproval__c, '納期承認ステータスが承認待ちになるべき');
        }
    }

    @IsTest
    static void testRespondDeliveryApproval_OK() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        ord.Status__c = '納期確認中';
        update ord;

        List<OrderItem__c> items = [SELECT Id FROM OrderItem__c WHERE Order__c = :ord.Id];
        for (OrderItem__c item : items) {
            item.DeliveryApproval__c = '承認待ち';
        }
        update items;

        Test.startTest();
        for (OrderItem__c item : items) {
            PurchaseController.respondDeliveryApproval(item.Id, 'OK');
        }
        Test.stopTest();

        Order__c updated = [SELECT Status__c FROM Order__c WHERE Id = :ord.Id];
        System.assertEquals('発注処理中', updated.Status__c, '全件OK後、ステータスが発注処理中に戻るべき');
    }

    @IsTest
    static void testRespondDeliveryApproval_NG() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        ord.Status__c = '納期確認中';
        update ord;

        OrderItem__c item = [SELECT Id FROM OrderItem__c WHERE Order__c = :ord.Id LIMIT 1];
        item.DeliveryApproval__c = '承認待ち';
        update item;

        Test.startTest();
        PurchaseController.respondDeliveryApproval(item.Id, 'NG');
        Test.stopTest();

        OrderItem__c updated = [SELECT DeliveryApproval__c FROM OrderItem__c WHERE Id = :item.Id];
        System.assertEquals('NG', updated.DeliveryApproval__c, 'NGが設定されるべき');
    }

    @IsTest
    static void testRespondDeliveryApproval_invalidResponse() {
        OrderItem__c item = [SELECT Id FROM OrderItem__c LIMIT 1];

        Test.startTest();
        try {
            PurchaseController.respondDeliveryApproval(item.Id, '無効');
            System.assert(false, '無効な回答で例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }
        Test.stopTest();
    }

    @IsTest
    static void testUpdateOrderItems_empty() {
        Test.startTest();
        PurchaseController.updateOrderItems(JSON.serialize(new List<OrderItemUpdateRequest>()));
        Test.stopTest();
    }

    @IsTest
    static void testUpdateOrderItems_bulk() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Product__c product = [SELECT Id FROM Product__c LIMIT 1];

        Order__c bulkOrder = new Order__c(
            Account__c = acc.Id,
            OrderDate__c = Date.today(),
            RequestedDeliveryDate__c = Date.today().addDays(30),
            Status__c = '承認済み',
            ApprovedDate__c = Datetime.now()
        );
        insert bulkOrder;

        List<OrderItem__c> bulkItems = new List<OrderItem__c>();
        for (Integer i = 0; i < 200; i++) {
            bulkItems.add(new OrderItem__c(
                Order__c = bulkOrder.Id,
                Product__c = product.Id,
                Quantity__c = 1,
                UnitPrice__c = 100,
                IsOrdered__c = false
            ));
        }
        insert bulkItems;

        List<OrderItemUpdateRequest> requests = new List<OrderItemUpdateRequest>();
        for (OrderItem__c item : bulkItems) {
            OrderItemUpdateRequest req = new OrderItemUpdateRequest();
            req.itemId = item.Id;
            req.isOrdered = true;
            req.purchaseUnitPrice = 100;
            req.purchaseDeliveryDate = Date.today().addDays(20);
            requests.add(req);
        }

        Test.startTest();
        PurchaseController.updateOrderItems(JSON.serialize(requests));
        Test.stopTest();

        Integer checkedCount = [
            SELECT COUNT()
            FROM OrderItem__c
            WHERE Order__c = :bulkOrder.Id
            AND IsOrdered__c = true
        ];
        System.assertEquals(200, checkedCount, '200件の明細が全てチェック済みになるべき');
    }
}
