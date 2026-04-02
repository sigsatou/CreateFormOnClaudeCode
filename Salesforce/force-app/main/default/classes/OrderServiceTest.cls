@IsTest
private class OrderServiceTest {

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
            Status__c = '下書き'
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
    static void testValidateStatusTransition_valid() {
        Test.startTest();
        try {
            OrderService.validateStatusTransition('下書き', '申請中');
            OrderService.validateStatusTransition('申請中', '承認済み');
            OrderService.validateStatusTransition('申請中', '却下');
            OrderService.validateStatusTransition('却下', '申請中');
            OrderService.validateStatusTransition('承認済み', '発注処理中');
            OrderService.validateStatusTransition('発注処理中', '発注済み');
            OrderService.validateStatusTransition('発注済み', '完了');
        } catch (AuraHandledException e) {
            System.assert(false, '有効な遷移で例外が発生してはいけない: ' + e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testValidateStatusTransition_invalid() {
        Test.startTest();

        try {
            OrderService.validateStatusTransition('下書き', '承認済み');
            System.assert(false, '無効な遷移で例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }

        try {
            OrderService.validateStatusTransition('完了', '下書き');
            System.assert(false, '完了からの遷移で例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }

        Test.stopTest();
    }

    @IsTest
    static void testAreAllItemsOrdered_true() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        List<OrderItem__c> items = [SELECT Id FROM OrderItem__c WHERE Order__c = :ord.Id];
        for (OrderItem__c item : items) {
            item.IsOrdered__c = true;
        }
        update items;

        Test.startTest();
        Boolean result = OrderService.areAllItemsOrdered(ord.Id);
        Test.stopTest();

        System.assertEquals(true, result, '全明細チェック済みならtrueが返るべき');
    }

    @IsTest
    static void testAreAllItemsOrdered_false() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        Boolean result = OrderService.areAllItemsOrdered(ord.Id);
        Test.stopTest();

        System.assertEquals(false, result, '未チェック明細があるならfalseが返るべき');
    }
}
