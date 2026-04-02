@IsTest
private class CompanyInfoControllerTest {

    @IsTest
    static void testGetCompanyInfoWithNull() {
        Test.startTest();
        try {
            CompanyInfoController.getCompanyInfo(null);
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assertEquals('会社名を入力してください。', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetCompanyInfoWithEmptyString() {
        Test.startTest();
        try {
            CompanyInfoController.getCompanyInfo('');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assertEquals('会社名を入力してください。', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetCompanyInfoWithBlankString() {
        Test.startTest();
        try {
            CompanyInfoController.getCompanyInfo('   ');
            System.assert(false, 'Expected AuraHandledException');
        } catch (AuraHandledException e) {
            System.assertEquals('会社名を入力してください。', e.getMessage());
        }
        Test.stopTest();
    }

    @IsTest
    static void testGetCompanyInfoConnectApiCall() {
        Test.startTest();
        try {
            CompanyInfoController.getCompanyInfo('株式会社テスト');
        } catch (AuraHandledException e) {
            // ConnectApi is not available in test context
            // Verifying that the method reaches the ConnectApi call
            // and handles the exception properly
            System.assert(e.getMessage().contains('企業情報の取得に失敗しました'),
                'Expected ConnectApi error to be wrapped: ' + e.getMessage());
        }
        Test.stopTest();
    }
}
