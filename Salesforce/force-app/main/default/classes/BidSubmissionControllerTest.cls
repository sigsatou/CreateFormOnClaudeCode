@IsTest
private class BidSubmissionControllerTest {

    @TestSetup
    static void setup() {
        BidSubmission__c sub = new BidSubmission__c(
            CompanyName__c = 'テスト建設株式会社',
            CompanyFurigana__c = 'てすとけんせつ',
            ProjectName__c = '○○庁舎新営工事',
            JvType__c = '単独',
            SubmissionDate__c = Date.today(),
            Status__c = '作成中'
        );
        insert sub;

        BidCompanyExperience__c ce = new BidCompanyExperience__c(
            BidSubmission__c = sub.Id,
            ConstructionName__c = '△△合同庁舎新営工事',
            OrdererType__c = '国',
            SortOrder__c = 1
        );
        insert ce;

        BidEngineerAssignment__c ea = new BidEngineerAssignment__c(
            BidSubmission__c = sub.Id,
            EngineerName__c = '法務太郎',
            EngineerFurigana__c = 'ほうむたろう',
            HasQualification__c = '有',
            QualificationDate__c = Date.newInstance(2010, 4, 1),
            CertificateNumber__c = '01X3456X',
            SortOrder__c = 1
        );
        insert ea;

        BidEngineerExperience__c ee = new BidEngineerExperience__c(
            BidEngineerAssignment__c = ea.Id,
            ConstructionName__c = '△△合同庁舎新営工事',
            JobRole__c = '監理技術者',
            OrdererType__c = '国',
            SortOrder__c = 1
        );
        insert ee;
    }

    @IsTest
    static void getBidSubmissions_noFilter_returnsAll() {
        Test.startTest();
        List<BidSubmissionWrapper> results = BidSubmissionController.getBidSubmissions(null);
        Test.stopTest();

        Assert.areEqual(1, results.size(), '全件取得で1件返る');
        Assert.areEqual('テスト建設株式会社', results[0].companyName, '会社名が一致');
    }

    @IsTest
    static void getBidSubmissions_withStatusFilter_returnsFiltered() {
        Test.startTest();
        List<BidSubmissionWrapper> results = BidSubmissionController.getBidSubmissions('作成中');
        Test.stopTest();

        Assert.areEqual(1, results.size(), 'ステータスフィルタで1件返る');

        List<BidSubmissionWrapper> noResults = BidSubmissionController.getBidSubmissions('提出済');
        Assert.areEqual(0, noResults.size(), '該当なしで0件');
    }

    @IsTest
    static void getBidSubmissionDetail_validId_returnsDetail() {
        BidSubmission__c sub = [SELECT Id FROM BidSubmission__c LIMIT 1];

        Test.startTest();
        BidSubmissionDetailWrapper detail = BidSubmissionController.getBidSubmissionDetail(sub.Id);
        Test.stopTest();

        Assert.isNotNull(detail.header, 'ヘッダーが返る');
        Assert.areEqual('テスト建設株式会社', detail.header.companyName, '会社名が一致');
        Assert.areEqual(1, detail.companyExperiences.size(), '施工実績が1件');
        Assert.areEqual(1, detail.engineerAssignments.size(), '技術者が1名');
        Assert.areEqual(1, detail.engineerAssignments[0].experiences.size(), '工事経験が1件');
        Assert.areEqual('監理技術者', detail.engineerAssignments[0].experiences[0].jobRole, '従事役職が一致');
    }

    @IsTest
    static void saveBidSubmission_newRecord_createsAll() {
        String requestJson = JSON.serialize(new Map<String, Object>{
            'companyName' => '新規建設株式会社',
            'companyFurigana' => 'しんきけんせつ',
            'projectName' => '□□庁舎改修工事',
            'jvType' => '単独',
            'submissionDate' => Date.today(),
            'companyExperiences' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'constructionName' => '過去工事A',
                    'ordererType' => '国',
                    'sortOrder' => 1
                }
            },
            'engineerAssignments' => new List<Map<String, Object>>{
                new Map<String, Object>{
                    'engineerName' => '山田次郎',
                    'engineerFurigana' => 'やまだじろう',
                    'hasQualification' => '有',
                    'qualificationDate' => Date.newInstance(2015, 6, 1),
                    'certificateNumber' => '02Y1234Y',
                    'sortOrder' => 1,
                    'experiences' => new List<Map<String, Object>>{
                        new Map<String, Object>{
                            'constructionName' => '過去工事A',
                            'jobRole' => '主任技術者',
                            'ordererType' => '国',
                            'sortOrder' => 1
                        }
                    }
                }
            }
        });

        Test.startTest();
        Id newId = BidSubmissionController.saveBidSubmission(requestJson);
        Test.stopTest();

        Assert.isNotNull(newId, '新規IDが返る');

        BidSubmission__c created = [SELECT CompanyName__c, ProjectName__c FROM BidSubmission__c WHERE Id = :newId];
        Assert.areEqual('新規建設株式会社', created.CompanyName__c, '会社名が一致');
        Assert.areEqual('□□庁舎改修工事', created.ProjectName__c, '案件名が一致');

        List<BidCompanyExperience__c> ces = [SELECT ConstructionName__c FROM BidCompanyExperience__c WHERE BidSubmission__c = :newId];
        Assert.areEqual(1, ces.size(), '施工実績が1件作成');

        List<BidEngineerAssignment__c> eas = [SELECT EngineerName__c FROM BidEngineerAssignment__c WHERE BidSubmission__c = :newId];
        Assert.areEqual(1, eas.size(), '技術者が1名作成');

        List<BidEngineerExperience__c> ees = [SELECT ConstructionName__c FROM BidEngineerExperience__c WHERE BidEngineerAssignment__c = :eas[0].Id];
        Assert.areEqual(1, ees.size(), '工事経験が1件作成');
    }

    @IsTest
    static void saveBidSubmission_existingRecord_updatesAll() {
        BidSubmission__c sub = [SELECT Id FROM BidSubmission__c LIMIT 1];

        String requestJson = JSON.serialize(new Map<String, Object>{
            'bidSubmissionId' => sub.Id,
            'companyName' => '更新建設株式会社',
            'companyFurigana' => 'こうしんけんせつ',
            'projectName' => '更新後案件名',
            'jvType' => '代表者',
            'submissionDate' => Date.today()
        });

        Test.startTest();
        Id updatedId = BidSubmissionController.saveBidSubmission(requestJson);
        Test.stopTest();

        Assert.areEqual(sub.Id, updatedId, '同じIDが返る');
        BidSubmission__c updated = [SELECT CompanyName__c, JvType__c FROM BidSubmission__c WHERE Id = :updatedId];
        Assert.areEqual('更新建設株式会社', updated.CompanyName__c, '会社名が更新');
        Assert.areEqual('代表者', updated.JvType__c, 'JV区分が更新');
    }

    @IsTest
    static void deleteBidSubmission_validId_deletesRecord() {
        BidSubmission__c sub = [SELECT Id FROM BidSubmission__c LIMIT 1];

        Test.startTest();
        BidSubmissionController.deleteBidSubmission(sub.Id);
        Test.stopTest();

        List<BidSubmission__c> remaining = [SELECT Id FROM BidSubmission__c WHERE Id = :sub.Id];
        Assert.areEqual(0, remaining.size(), '削除されている');
    }

    @IsTest
    static void deleteCompanyExperience_validId_deletesRecord() {
        BidCompanyExperience__c ce = [SELECT Id FROM BidCompanyExperience__c LIMIT 1];

        Test.startTest();
        BidSubmissionController.deleteCompanyExperience(ce.Id);
        Test.stopTest();

        List<BidCompanyExperience__c> remaining = [SELECT Id FROM BidCompanyExperience__c WHERE Id = :ce.Id];
        Assert.areEqual(0, remaining.size(), '削除されている');
    }

    @IsTest
    static void deleteEngineerAssignment_validId_deletesWithChildren() {
        BidEngineerAssignment__c ea = [SELECT Id FROM BidEngineerAssignment__c LIMIT 1];
        Id eaId = ea.Id;

        Test.startTest();
        BidSubmissionController.deleteEngineerAssignment(eaId);
        Test.stopTest();

        List<BidEngineerAssignment__c> remainingEa = [SELECT Id FROM BidEngineerAssignment__c WHERE Id = :eaId];
        Assert.areEqual(0, remainingEa.size(), '技術者が削除されている');

        List<BidEngineerExperience__c> remainingEe = [SELECT Id FROM BidEngineerExperience__c WHERE BidEngineerAssignment__c = :eaId];
        Assert.areEqual(0, remainingEe.size(), '工事経験も連鎖削除されている');
    }

    @IsTest
    static void deleteEngineerExperience_validId_deletesRecord() {
        BidEngineerExperience__c ee = [SELECT Id FROM BidEngineerExperience__c LIMIT 1];

        Test.startTest();
        BidSubmissionController.deleteEngineerExperience(ee.Id);
        Test.stopTest();

        List<BidEngineerExperience__c> remaining = [SELECT Id FROM BidEngineerExperience__c WHERE Id = :ee.Id];
        Assert.areEqual(0, remaining.size(), '削除されている');
    }
}
