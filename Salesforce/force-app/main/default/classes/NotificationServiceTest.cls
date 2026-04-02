@IsTest
private class NotificationServiceTest {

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
    static void testNotifyApprovalRequest() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        NotificationService.notifyApprovalRequest(ord.Id, UserInfo.getUserId());
        Test.stopTest();
    }

    @IsTest
    static void testNotifyApprovalResult_approved() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        NotificationService.notifyApprovalResult(ord.Id, '承認');
        Test.stopTest();
    }

    @IsTest
    static void testNotifyApprovalResult_rejected() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        NotificationService.notifyApprovalResult(ord.Id, '却下');
        Test.stopTest();
    }

    @IsTest
    static void testNotifyOrderCompleted() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];

        Test.startTest();
        NotificationService.notifyOrderCompleted(ord.Id);
        Test.stopTest();
    }

    @IsTest
    static void testNotifyDeliveryDateChange() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        OrderItem__c item = [SELECT Id FROM OrderItem__c WHERE Order__c = :ord.Id LIMIT 1];

        Test.startTest();
        NotificationService.notifyDeliveryDateChange(ord.Id, new List<Id>{ item.Id });
        Test.stopTest();
    }

    @IsTest
    static void testNotifyDeliveryApprovalResponse() {
        Order__c ord = [SELECT Id FROM Order__c LIMIT 1];
        OrderItem__c item = [SELECT Id FROM OrderItem__c WHERE Order__c = :ord.Id LIMIT 1];

        Test.startTest();
        NotificationService.notifyDeliveryApprovalResponse(ord.Id, item.Id, 'OK');
        Test.stopTest();
    }
}
