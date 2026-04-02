@IsTest
private class ApprovalControllerTest {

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
            Status__c = '申請中',
            SubmittedDate__c = Datetime.now()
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
    static void testGetPendingApprovals() {
        Test.startTest();
        List<OrderWrapper> pending = ApprovalController.getPendingApprovals();
        Test.stopTest();

        System.assert(!pending.isEmpty(), '申請中受注が取得できるべき');
        System.assertEquals('申請中', pending[0].status, 'ステータスが申請中であるべき');
    }

    @IsTest
    static void testApproveOrder() {
        Order__c ord = [SELECT Id FROM Order__c WHERE Status__c = '申請中' LIMIT 1];

        Test.startTest();
        ApprovalController.approveOrder(ord.Id);
        Test.stopTest();

        Order__c updated = [
            SELECT Status__c, ApprovedDate__c, ApprovedBy__c
            FROM Order__c
            WHERE Id = :ord.Id
        ];
        System.assertEquals('承認済み', updated.Status__c, 'ステータスが承認済みになるべき');
        System.assertNotEquals(null, updated.ApprovedDate__c, '承認日時が設定されるべき');
        System.assertEquals(UserInfo.getUserId(), updated.ApprovedBy__c, '承認者が設定されるべき');
    }

    @IsTest
    static void testRejectOrder() {
        Order__c ord = [SELECT Id FROM Order__c WHERE Status__c = '申請中' LIMIT 1];

        Test.startTest();
        ApprovalController.rejectOrder(ord.Id);
        Test.stopTest();

        Order__c updated = [SELECT Status__c FROM Order__c WHERE Id = :ord.Id];
        System.assertEquals('却下', updated.Status__c, 'ステータスが却下になるべき');
    }

    @IsTest
    static void testApproveOrder_invalidStatus() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Order__c draftOrder = new Order__c(
            Account__c = acc.Id,
            OrderDate__c = Date.today(),
            RequestedDeliveryDate__c = Date.today().addDays(30),
            Status__c = '下書き'
        );
        insert draftOrder;

        Test.startTest();
        try {
            ApprovalController.approveOrder(draftOrder.Id);
            System.assert(false, '下書きからの承認で例外が発生すべき');
        } catch (AuraHandledException e) {
            System.assertNotEquals(null, e, '例外が発生すること');
        }
        Test.stopTest();
    }
}
