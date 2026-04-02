@IsTest
private class PriceServiceTest {

    @TestSetup
    static void setupTestData() {
        Product__c product = new Product__c(
            Name = 'テスト商品A',
            ProductCode__c = 'TST-001',
            Category__c = '資材',
            IsActive__c = true
        );
        insert product;

        List<PriceTable__c> priceTables = new List<PriceTable__c>{
            new PriceTable__c(
                Product__c = product.Id,
                MinQuantity__c = 1,
                MaxQuantity__c = 99,
                UnitPrice__c = 1000
            ),
            new PriceTable__c(
                Product__c = product.Id,
                MinQuantity__c = 100,
                MaxQuantity__c = 999,
                UnitPrice__c = 800
            ),
            new PriceTable__c(
                Product__c = product.Id,
                MinQuantity__c = 1000,
                MaxQuantity__c = 9999,
                UnitPrice__c = 600
            ),
            new PriceTable__c(
                Product__c = product.Id,
                MinQuantity__c = 1,
                MaxQuantity__c = 100,
                UnitPrice__c = 500,
                EffectiveFrom__c = Date.today().addDays(-30),
                EffectiveTo__c = Date.today().addDays(-1)
            )
        };
        insert priceTables;
    }

    @IsTest
    static void testFindUnitPrice_exactMatch() {
        Product__c product = [SELECT Id FROM Product__c WHERE ProductCode__c = 'TST-001'];

        Test.startTest();
        Decimal price = PriceService.findUnitPrice(product.Id, 50);
        Test.stopTest();

        System.assertEquals(1000, price, '数量50の場合、単価1000が返されるべき');
    }

    @IsTest
    static void testFindUnitPrice_boundary() {
        Product__c product = [SELECT Id FROM Product__c WHERE ProductCode__c = 'TST-001'];

        Test.startTest();
        Decimal priceAt1 = PriceService.findUnitPrice(product.Id, 1);
        Decimal priceAt99 = PriceService.findUnitPrice(product.Id, 99);
        Decimal priceAt100 = PriceService.findUnitPrice(product.Id, 100);
        Decimal priceAt999 = PriceService.findUnitPrice(product.Id, 999);
        Decimal priceAt1000 = PriceService.findUnitPrice(product.Id, 1000);
        Test.stopTest();

        System.assertNotEquals(null, priceAt1, '数量1で単価が取得できるべき');
        System.assertNotEquals(null, priceAt99, '数量99で単価が取得できるべき');
        System.assertEquals(800, priceAt100, '数量100の場合、単価800が返されるべき');
        System.assertEquals(800, priceAt999, '数量999の場合、単価800が返されるべき');
        System.assertEquals(600, priceAt1000, '数量1000の場合、単価600が返されるべき');
    }

    @IsTest
    static void testFindUnitPrice_noMatch() {
        Product__c product = [SELECT Id FROM Product__c WHERE ProductCode__c = 'TST-001'];

        Test.startTest();
        Decimal price = PriceService.findUnitPrice(product.Id, 10000);
        Test.stopTest();

        System.assertEquals(null, price, '該当なしの場合はnullが返されるべき');
    }

    @IsTest
    static void testFindUnitPrice_withDateRange() {
        Product__c product = [SELECT Id FROM Product__c WHERE ProductCode__c = 'TST-001'];

        Test.startTest();
        Decimal price = PriceService.findUnitPrice(product.Id, 50);
        Test.stopTest();

        System.assertNotEquals(500, price, '有効期間外の単価は返されるべきではない');
        System.assertEquals(1000, price, '有効期間内の単価が返されるべき');
    }
}
