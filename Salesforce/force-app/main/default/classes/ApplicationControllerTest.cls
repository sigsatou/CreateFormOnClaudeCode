@IsTest
private class ApplicationControllerTest {

    @TestSetup
    static void setup() {
        Application__c app = new Application__c(
            ApplicationDate__c = Date.today(),
            TransportBureau__c = '関東運輸局',
            Status__c = '作成中',
            ApplicantPostalCode__c = '100-0001',
            ApplicantAddress__c = '東京都千代田区千代田1-1',
            ApplicantName__c = 'テスト運送株式会社',
            ApplicantFurigana__c = 'てすとうんそう',
            RepresentativeName__c = '代表太郎',
            RepresentativeFurigana__c = 'だいひょうたろう',
            ContactName__c = '担当花子',
            ContactFurigana__c = 'たんとうはなこ',
            ContactDepartment__c = '総務部',
            ContactPhone__c = '03-1234-5678',
            ContactFax__c = '03-1234-5679',
            ContactEmail__c = 'test@example.com',
            MainOfficeName__c = '本社事務所',
            MainOfficeAddress__c = '東京都千代田区千代田1-1',
            MainOfficePhone__c = '03-1234-5678',
            MainOfficeOwnership__c = '所有',
            MainOfficeSameAsApplicant__c = true,
            PersonalLiabilityType__c = '無制限',
            PropertyLiabilityType__c = '金額指定',
            PropertyLiabilityAmount__c = 5000000,
            TransportTermsType__c = '標準適用'
        );
        insert app;

        Route__c route = new Route__c(
            Application__c = app.Id,
            Name = '路線1',
            RouteNumber__c = 1,
            Origin__c = '東京駅',
            Destination__c = '横浜駅',
            Distance__c = 28.80,
            RoadManager__c = '国道1号',
            SortOrder__c = 1
        );
        insert route;

        Office__c office = new Office__c(
            Application__c = app.Id,
            Name = '営業所A',
            Address__c = '東京都港区芝1-1',
            Phone__c = '03-2222-3333',
            Fax__c = '03-2222-3334',
            Ownership__c = '所有',
            SameAsMainOffice__c = false,
            SortOrder__c = 1
        );
        insert office;

        Garage__c garage = new Garage__c(
            Office__c = office.Id,
            Name = '車庫A-1',
            Address__c = '東京都港区芝1-2',
            SameAsOffice__c = false,
            Capacity__c = 10,
            DistanceFromOffice__c = 0.50,
            AdjacentToOffice__c = false,
            Ownership__c = '所有',
            CoverType__c = '有蓋',
            SortOrder__c = 1
        );
        insert garage;

        Vehicle__c vehicle = new Vehicle__c(
            Application__c = app.Id,
            Name = '品川500あ1234',
            RegistrationNumber__c = '品川500あ1234',
            ChassisNumber__c = 'ABC-1234567',
            CarModel__c = 'いすゞエルガ',
            ModelYear__c = '2024',
            PassengerCapacity__c = 70,
            Length__c = 10.5,
            Width__c = 2.5,
            Height__c = 3.2,
            Weight__c = 10000,
            OwnershipType__c = '所有',
            SortOrder__c = 1
        );
        insert vehicle;
    }

    @IsTest
    static void testGetApplications_all() {
        Test.startTest();
        List<ApplicationWrapper> results = ApplicationController.getApplications(null);
        Test.stopTest();

        Assert.areEqual(1, results.size(), '全件取得で1件返る');
        Assert.areEqual('テスト運送株式会社', results[0].applicantName, '申請者名が一致');
        Assert.areEqual('作成中', results[0].status, 'ステータスが一致');
    }

    @IsTest
    static void testGetApplications_withFilter() {
        Test.startTest();
        List<ApplicationWrapper> results = ApplicationController.getApplications('作成中');
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'ステータスフィルタで1件返る');

        List<ApplicationWrapper> noResults = ApplicationController.getApplications('承認済み');
        Assert.areEqual(0, noResults.size(), '該当なしで0件');
    }

    @IsTest
    static void testGetApplications_empty() {
        // テストデータを全削除
        Application__c app = [SELECT Id FROM Application__c LIMIT 1];
        // 孫→子→親の順で削除
        List<Office__c> offices = [SELECT Id FROM Office__c WHERE Application__c = :app.Id];
        if (!offices.isEmpty()) {
            delete [SELECT Id FROM Garage__c WHERE Office__c IN :offices];
        }
        delete [SELECT Id FROM Route__c WHERE Application__c = :app.Id];
        delete [SELECT Id FROM Vehicle__c WHERE Application__c = :app.Id];
        delete offices;
        delete app;

        Test.startTest();
        List<ApplicationWrapper> results = ApplicationController.getApplications(null);
        Test.stopTest();

        Assert.areEqual(0, results.size(), '0件が返る');
    }

    @IsTest
    static void testGetApplicationDetail() {
        Application__c app = [SELECT Id FROM Application__c LIMIT 1];

        Test.startTest();
        ApplicationDetailWrapper detail = ApplicationController.getApplicationDetail(app.Id);
        Test.stopTest();

        Assert.isNotNull(detail.header, 'ヘッダーが返る');
        Assert.areEqual('テスト運送株式会社', detail.header.applicantName, '申請者名が一致');
        Assert.areEqual('100-0001', detail.applicantPostalCode, '郵便番号が一致');
        Assert.areEqual('担当花子', detail.contactName, '担当者名が一致');
        Assert.areEqual('本社事務所', detail.mainOfficeName, '事務所名が一致');
        Assert.areEqual('無制限', detail.personalLiabilityType, '対人賠償種別が一致');
        Assert.areEqual('標準適用', detail.transportTermsType, '運送約款が一致');

        // 子レコード
        Assert.areEqual(1, detail.routes.size(), '路線が1件');
        Assert.areEqual('東京駅', detail.routes[0].origin, '起点が一致');
        Assert.areEqual('横浜駅', detail.routes[0].destination, '終点が一致');

        Assert.areEqual(1, detail.offices.size(), '営業所が1件');
        Assert.areEqual('営業所A', detail.offices[0].name, '営業所名が一致');

        // 孫レコード（車庫）
        Assert.areEqual(1, detail.offices[0].garages.size(), '車庫が1件');
        Assert.areEqual('車庫A-1', detail.offices[0].garages[0].name, '車庫名が一致');
        Assert.areEqual(10, detail.offices[0].garages[0].capacity, '収容能力が一致');

        Assert.areEqual(1, detail.vehicles.size(), '車両が1件');
        Assert.areEqual('品川500あ1234', detail.vehicles[0].registrationNumber, '登録番号が一致');
    }

    @IsTest
    static void testGetApplicationDetail_noChildren() {
        // 子レコードなしの申請書を作成
        Application__c app = new Application__c(
            ApplicationDate__c = Date.today(),
            TransportBureau__c = '近畿運輸局',
            Status__c = '作成中',
            ApplicantPostalCode__c = '530-0001',
            ApplicantAddress__c = '大阪市北区梅田1-1',
            ApplicantName__c = '子レコードなし株式会社',
            ApplicantFurigana__c = 'これこーどなし',
            RepresentativeName__c = '代表次郎',
            RepresentativeFurigana__c = 'だいひょうじろう',
            ContactName__c = '連絡担当',
            ContactPhone__c = '06-1111-2222',
            MainOfficeName__c = '大阪事務所',
            MainOfficeAddress__c = '大阪市北区梅田1-1',
            MainOfficePhone__c = '06-1111-2222',
            MainOfficeOwnership__c = '所有',
            PersonalLiabilityType__c = '無制限',
            PropertyLiabilityType__c = '無制限',
            TransportTermsType__c = '標準適用'
        );
        insert app;

        Test.startTest();
        ApplicationDetailWrapper detail = ApplicationController.getApplicationDetail(app.Id);
        Test.stopTest();

        Assert.isNotNull(detail.header, 'ヘッダーが返る');
        Assert.areEqual('子レコードなし株式会社', detail.header.applicantName, '申請者名が一致');
        Assert.areEqual(0, detail.routes.size(), '路線が0件');
        Assert.areEqual(0, detail.offices.size(), '営業所が0件');
        Assert.areEqual(0, detail.vehicles.size(), '車両が0件');
    }

    @IsTest
    static void testSaveApplication_new() {
        String requestJson = JSON.serialize(new Map<String, Object>{
            'applicantName' => '新規運送株式会社',
            'applicantFurigana' => 'しんきうんそう',
            'applicationDate' => Date.today(),
            'transportBureau' => '中部運輸局',
            'applicantPostalCode' => '460-0001',
            'applicantAddress' => '名古屋市中区丸の内1-1',
            'representativeName' => '代表四郎',
            'representativeFurigana' => 'だいひょうしろう',
            'contactName' => '新規担当',
            'contactPhone' => '052-111-2222',
            'mainOfficeName' => '名古屋本社',
            'mainOfficeAddress' => '名古屋市中区丸の内1-1',
            'mainOfficePhone' => '052-111-2222',
            'mainOfficeOwnership' => '所有',
            'personalLiabilityType' => '無制限',
            'propertyLiabilityType' => '無制限',
            'transportTermsType' => '標準適用'
        });

        Test.startTest();
        Id newId = ApplicationController.saveApplication(requestJson);
        Test.stopTest();

        Assert.isNotNull(newId, '新規IDが返る');
        Application__c created = [
            SELECT ApplicantName__c, Status__c, TransportBureau__c
            FROM Application__c WHERE Id = :newId
        ];
        Assert.areEqual('新規運送株式会社', created.ApplicantName__c, '申請者名が一致');
        Assert.areEqual('作成中', created.Status__c, 'ステータスが作成中');
        Assert.areEqual('中部運輸局', created.TransportBureau__c, '運輸局が一致');
    }

    @IsTest
    static void testSaveApplication_update() {
        Application__c app = [SELECT Id FROM Application__c LIMIT 1];

        String requestJson = JSON.serialize(new Map<String, Object>{
            'applicationId' => app.Id,
            'applicantName' => '更新運送株式会社',
            'applicantFurigana' => 'こうしんうんそう',
            'applicationDate' => Date.today(),
            'transportBureau' => '東北運輸局',
            'applicantPostalCode' => '100-0001',
            'applicantAddress' => '東京都千代田区千代田1-1',
            'representativeName' => '代表太郎',
            'representativeFurigana' => 'だいひょうたろう',
            'contactName' => '担当花子',
            'contactPhone' => '03-1234-5678',
            'mainOfficeName' => '本社事務所',
            'mainOfficeAddress' => '東京都千代田区千代田1-1',
            'mainOfficePhone' => '03-1234-5678',
            'mainOfficeOwnership' => '所有',
            'personalLiabilityType' => '金額指定',
            'personalLiabilityAmount' => 30000000,
            'propertyLiabilityType' => '金額指定',
            'propertyLiabilityAmount' => 5000000,
            'transportTermsType' => '標準適用'
        });

        Test.startTest();
        Id updatedId = ApplicationController.saveApplication(requestJson);
        Test.stopTest();

        Assert.areEqual(app.Id, updatedId, '同じIDが返る');
        Application__c updated = [
            SELECT ApplicantName__c, TransportBureau__c, PersonalLiabilityType__c, PersonalLiabilityAmount__c
            FROM Application__c WHERE Id = :updatedId
        ];
        Assert.areEqual('更新運送株式会社', updated.ApplicantName__c, '申請者名が更新');
        Assert.areEqual('東北運輸局', updated.TransportBureau__c, '運輸局が更新');
        Assert.areEqual('金額指定', updated.PersonalLiabilityType__c, '対人賠償種別が更新');
        Assert.areEqual(30000000, updated.PersonalLiabilityAmount__c, '対人賠償金額が更新');
    }

    @IsTest
    static void testSaveApplication_addChildren() {
        Application__c app = [SELECT Id FROM Application__c LIMIT 1];

        String requestJson = JSON.serialize(new Map<String, Object>{
            'applicationId' => app.Id,
            'applicantName' => 'テスト運送株式会社',
            'applicantFurigana' => 'てすとうんそう',
            'applicationDate' => Date.today(),
            'transportBureau' => '関東運輸局',
            'applicantPostalCode' => '100-0001',
            'applicantAddress' => '東京都千代田区千代田1-1',
            'representativeName' => '代表太郎',
            'representativeFurigana' => 'だいひょうたろう',
            'contactName' => '担当花子',
            'contactPhone' => '03-1234-5678',
            'mainOfficeName' => '本社事務所',
            'mainOfficeAddress' => '東京都千代田区千代田1-1',
            'mainOfficePhone' => '03-1234-5678',
            'mainOfficeOwnership' => '所有',
            'personalLiabilityType' => '無制限',
            'propertyLiabilityType' => '金額指定',
            'propertyLiabilityAmount' => 5000000,
            'transportTermsType' => '標準適用',
            'routes' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'routeNumber' => 2,
                    'origin' => '新宿駅',
                    'destination' => '渋谷駅',
                    'distance' => 5.50,
                    'roadManager' => '都道413号',
                    'sortOrder' => 2
                }
            },
            'vehicles' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'registrationNumber' => '品川500い5678',
                    'chassisNumber' => 'DEF-7654321',
                    'carModel' => '日野ブルーリボン',
                    'modelYear' => '2025',
                    'passengerCapacity' => 65,
                    'length' => 10.4,
                    'width' => 2.5,
                    'height' => 3.1,
                    'weight' => 9500,
                    'ownershipType' => '購入',
                    'sortOrder' => 2
                }
            }
        });

        Test.startTest();
        ApplicationController.saveApplication(requestJson);
        Test.stopTest();

        List<Route__c> routes = [SELECT Origin__c FROM Route__c WHERE Application__c = :app.Id ORDER BY SortOrder__c];
        Assert.areEqual(2, routes.size(), '路線が2件（既存1+新規1）');

        List<Vehicle__c> vehicles = [SELECT RegistrationNumber__c FROM Vehicle__c WHERE Application__c = :app.Id ORDER BY SortOrder__c];
        Assert.areEqual(2, vehicles.size(), '車両が2件（既存1+新規1）');
    }

    @IsTest
    static void testSaveApplication_removeChildren() {
        Application__c app = [SELECT Id FROM Application__c LIMIT 1];
        Route__c existingRoute = [SELECT Id FROM Route__c WHERE Application__c = :app.Id LIMIT 1];
        Vehicle__c existingVehicle = [SELECT Id FROM Vehicle__c WHERE Application__c = :app.Id LIMIT 1];

        String requestJson = JSON.serialize(new Map<String, Object>{
            'applicationId' => app.Id,
            'applicantName' => 'テスト運送株式会社',
            'applicantFurigana' => 'てすとうんそう',
            'applicationDate' => Date.today(),
            'transportBureau' => '関東運輸局',
            'applicantPostalCode' => '100-0001',
            'applicantAddress' => '東京都千代田区千代田1-1',
            'representativeName' => '代表太郎',
            'representativeFurigana' => 'だいひょうたろう',
            'contactName' => '担当花子',
            'contactPhone' => '03-1234-5678',
            'mainOfficeName' => '本社事務所',
            'mainOfficeAddress' => '東京都千代田区千代田1-1',
            'mainOfficePhone' => '03-1234-5678',
            'mainOfficeOwnership' => '所有',
            'personalLiabilityType' => '無制限',
            'propertyLiabilityType' => '金額指定',
            'propertyLiabilityAmount' => 5000000,
            'transportTermsType' => '標準適用',
            'deletedRouteIds' => new List<Id>{ existingRoute.Id },
            'deletedVehicleIds' => new List<Id>{ existingVehicle.Id }
        });

        Test.startTest();
        ApplicationController.saveApplication(requestJson);
        Test.stopTest();

        List<Route__c> routes = [SELECT Id FROM Route__c WHERE Application__c = :app.Id];
        Assert.areEqual(0, routes.size(), '路線が削除された');

        List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c WHERE Application__c = :app.Id];
        Assert.areEqual(0, vehicles.size(), '車両が削除された');
    }

    @IsTest
    static void testSaveApplication_nestedGarages() {
        String requestJson = JSON.serialize(new Map<String, Object>{
            'applicantName' => '営業所車庫テスト株式会社',
            'applicantFurigana' => 'えいぎょうしょしゃこてすと',
            'applicationDate' => Date.today(),
            'transportBureau' => '関東運輸局',
            'applicantPostalCode' => '100-0001',
            'applicantAddress' => '東京都千代田区千代田1-1',
            'representativeName' => '代表五郎',
            'representativeFurigana' => 'だいひょうごろう',
            'contactName' => '連絡担当',
            'contactPhone' => '03-1111-2222',
            'mainOfficeName' => '東京事務所',
            'mainOfficeAddress' => '東京都千代田区千代田1-1',
            'mainOfficePhone' => '03-1111-2222',
            'mainOfficeOwnership' => '所有',
            'personalLiabilityType' => '無制限',
            'propertyLiabilityType' => '無制限',
            'transportTermsType' => '標準適用',
            'offices' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'name' => '営業所B',
                    'address' => '横浜市中区1-1',
                    'phone' => '045-111-2222',
                    'ownership' => '借入',
                    'sameAsMainOffice' => false,
                    'sortOrder' => 1,
                    'garages' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'name' => '車庫B-1',
                            'address' => '横浜市中区1-2',
                            'sameAsOffice' => false,
                            'capacity' => 5,
                            'distanceFromOffice' => 0.30,
                            'adjacentToOffice' => true,
                            'ownership' => '借入',
                            'coverType' => '無蓋',
                            'sortOrder' => 1
                        },
                        new Map<String, Object>{
                            'name' => '車庫B-2',
                            'address' => '横浜市中区1-3',
                            'sameAsOffice' => false,
                            'capacity' => 8,
                            'distanceFromOffice' => 1.00,
                            'adjacentToOffice' => false,
                            'ownership' => '所有',
                            'coverType' => '有蓋',
                            'sortOrder' => 2
                        }
                    }
                }
            }
        });

        Test.startTest();
        Id newId = ApplicationController.saveApplication(requestJson);
        Test.stopTest();

        Assert.isNotNull(newId, '新規IDが返る');

        List<Office__c> offices = [SELECT Id, Name FROM Office__c WHERE Application__c = :newId];
        Assert.areEqual(1, offices.size(), '営業所が1件作成');
        Assert.areEqual('営業所B', offices[0].Name, '営業所名が一致');

        List<Garage__c> garages = [
            SELECT Name, Capacity__c, CoverType__c
            FROM Garage__c WHERE Office__c = :offices[0].Id ORDER BY SortOrder__c
        ];
        Assert.areEqual(2, garages.size(), '車庫が2件作成');
        Assert.areEqual('車庫B-1', garages[0].Name, '車庫1の名前が一致');
        Assert.areEqual(5, garages[0].Capacity__c, '車庫1の収容能力が一致');
        Assert.areEqual('無蓋', garages[0].CoverType__c, '車庫1のカバーが一致');
        Assert.areEqual('車庫B-2', garages[1].Name, '車庫2の名前が一致');
        Assert.areEqual('有蓋', garages[1].CoverType__c, '車庫2のカバーが一致');
    }

    @IsTest
    static void testSaveApplication_validationError() {
        // 不正なJSONを送信
        String invalidJson = '{ invalid json }';

        Test.startTest();
        try {
            ApplicationController.saveApplication(invalidJson);
            Assert.fail('例外が発生すべき');
        } catch (AuraHandledException e) {
            Assert.isNotNull(e.getMessage(), 'エラーメッセージが返る');
        }
        Test.stopTest();
    }

    @IsTest
    static void testDeleteApplication() {
        // 子レコードなしの申請書を作成して削除
        Application__c app = new Application__c(
            ApplicationDate__c = Date.today(),
            TransportBureau__c = '九州運輸局',
            Status__c = '作成中',
            ApplicantPostalCode__c = '810-0001',
            ApplicantAddress__c = '福岡市中央区天神1-1',
            ApplicantName__c = '削除テスト株式会社',
            ApplicantFurigana__c = 'さくじょてすと',
            RepresentativeName__c = '代表三郎',
            RepresentativeFurigana__c = 'だいひょうさぶろう',
            ContactName__c = '連絡担当',
            ContactPhone__c = '092-111-2222',
            MainOfficeName__c = '福岡事務所',
            MainOfficeAddress__c = '福岡市中央区天神1-1',
            MainOfficePhone__c = '092-111-2222',
            MainOfficeOwnership__c = '所有',
            PersonalLiabilityType__c = '無制限',
            PropertyLiabilityType__c = '無制限',
            TransportTermsType__c = '標準適用'
        );
        insert app;

        Test.startTest();
        ApplicationController.deleteApplication(app.Id);
        Test.stopTest();

        List<Application__c> remaining = [SELECT Id FROM Application__c WHERE Id = :app.Id];
        Assert.areEqual(0, remaining.size(), '削除されている');
    }

    @IsTest
    static void testDeleteApplication_withChildren() {
        Application__c app = [SELECT Id FROM Application__c LIMIT 1];
        Id appId = app.Id;

        Test.startTest();
        ApplicationController.deleteApplication(appId);
        Test.stopTest();

        Assert.areEqual(0, [SELECT COUNT() FROM Application__c WHERE Id = :appId], '親レコードが削除');
        Assert.areEqual(0, [SELECT COUNT() FROM Route__c WHERE Application__c = :appId], '路線が削除');
        Assert.areEqual(0, [SELECT COUNT() FROM Vehicle__c WHERE Application__c = :appId], '車両が削除');
        Assert.areEqual(0, [SELECT COUNT() FROM Office__c WHERE Application__c = :appId], '営業所が削除');
        Assert.areEqual(0, [SELECT COUNT() FROM Garage__c], '車庫が削除');
    }
}
