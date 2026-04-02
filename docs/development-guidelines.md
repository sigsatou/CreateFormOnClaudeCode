# 開発ガイドライン (Development Guidelines)

## コーディング規約

### Apex命名規則

#### クラス名
```java
// PascalCase、役割が明確
public class ApplicationController { }        // コントローラー
public class ApplicationService { }           // サービス（必要時に抽出）
public class ApplicationWrapper { }           // ラッパー/DTO
public class ApplicationDetailWrapper { }     // 詳細ラッパー（親+子レコード）
public class ApplicationSaveRequest { }       // 保存リクエスト
@IsTest private class ApplicationControllerTest { }  // テストクラス
```

#### メソッド名・変数名
```java
// メソッド: camelCase、動詞で始める
public static List<ApplicationWrapper> getApplications(String statusFilter) { }
public static ApplicationDetailWrapper getApplicationDetail(Id applicationId) { }
public static Id saveApplication(String requestJson) { }
public static void deleteApplication(Id applicationId) { }

// 変数: camelCase、意味が明確
List<Route__c> routesToUpsert = new List<Route__c>();
Map<Id, List<Garage__c>> garagesByOfficeId = new Map<Id, List<Garage__c>>();
Boolean isNewRecord = (request.applicationId == null);

// 定数: UPPER_SNAKE_CASE
private static final String STATUS_DRAFT = '作成中';
```

#### カスタムオブジェクト・項目
```
// オブジェクト: PascalCase + __c
Application__c, Route__c, Office__c, Garage__c, Vehicle__c

// 項目: PascalCase + __c（意味が明確）
ApplicantName__c, RouteNumber__c, SortOrder__c

// ルックアップ項目: 親オブジェクト名
Application__c（Route__c上のルックアップ項目）
Office__c（Garage__c上のルックアップ項目）
```

### Apexコードフォーマット

**インデント**: 4スペース

**行の長さ**: 最大120文字

**中括弧**: K&Rスタイル（同じ行に開き中括弧）
```java
public with sharing class ApplicationController {
    public static void exampleMethod() {
        if (condition) {
            // 処理
        } else {
            // 処理
        }
    }
}
```

### LWC命名規則

```
// コンポーネント: camelCase、機能プレフィックスでグルーピング
applicationList/          // 帳票固有: 申請書一覧
applicationEntry/         // 帳票固有: 申請書入力フォーム
formTabContainer/         // 共通: タブコンテナ
childRecordList/          // 共通: 子レコード一覧

// JavaScript
// プロパティ: camelCase（descriptiveName）
activeTab = 'applicant';
isLoading = false;

// メソッド: handle[EventName]() / build[Something]() / validate[Something]()
handleTabChange(event) { }
handleSave() { }
buildSaveRequest() { }
validateForm() { }

// @track: 複雑なオブジェクト（配列）のみ
@track routes = [];
@track offices = [];

// 定数: UPPER_SNAKE_CASE
const TAB_APPLICANT = 'applicant';
```

### コメント規約

**ApexDocコメント**:
```java
/**
 * 申請書のCRUD操作を提供するコントローラー
 */
public with sharing class ApplicationController {

    /**
     * 申請書の詳細（親+全子レコード）を取得する
     *
     * @param applicationId 申請書ID
     * @return 申請書詳細ラッパー
     * @throws AuraHandledException データ取得に失敗した場合
     */
    @AuraEnabled(cacheable=true)
    public static ApplicationDetailWrapper getApplicationDetail(Id applicationId) {
        // 実装
    }
}
```

**インラインコメント（なぜを説明）**:
```java
// ✅ 理由を説明
// SOQLサブクエリのネストは1階層までのため、車庫は別クエリで取得
List<Garage__c> garages = [SELECT ... FROM Garage__c WHERE Office__c IN :officeIds];

// ❌ 何をしているかの繰り返し（不要）
// 車庫を取得する
List<Garage__c> garages = [SELECT ... FROM Garage__c WHERE Office__c IN :officeIds];
```

### エラーハンドリング

**Apex（LWC向け）**:
```java
@AuraEnabled
public static Id saveApplication(String requestJson) {
    try {
        ApplicationSaveRequest request =
            (ApplicationSaveRequest) JSON.deserialize(requestJson, ApplicationSaveRequest.class);
        // 保存ロジック
    } catch (DmlException e) {
        throw new AuraHandledException('保存に失敗しました: ' + e.getMessage());
    } catch (JSONException e) {
        throw new AuraHandledException('リクエストデータが不正です');
    } catch (Exception e) {
        throw new AuraHandledException('予期しないエラーが発生しました。管理者に連絡してください。');
    }
}
```

**LWC**:
```javascript
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// 成功時
this.dispatchEvent(new ShowToastEvent({
    title: '成功', message: '保存しました', variant: 'success'
}));

// エラー時
this.dispatchEvent(new ShowToastEvent({
    title: 'エラー', message: error.body.message, variant: 'error'
}));
```

## セキュリティ規約

### 共有モデル
```java
// デフォルト: with sharing
public with sharing class ApplicationController { }

// without sharing は必要な場合のみ（理由をコメントに記載）
```

### FLS/CRUDチェック
- `@AuraEnabled` メソッドはLightning Lockerにより自動的にFLS/CRUDが適用される
- `with sharing` でレコードレベルのアクセス制御を尊重
- 追加の明示的チェックは基本的に不要

### SOQLインジェクション防止
```java
// バインド変数を使用（動的SOQLは使わない）
List<Application__c> apps = [SELECT Id FROM Application__c WHERE Status__c = :statusFilter];
```

## ガバナ制限対応

### SOQLクエリ
```java
// ✅ リレーションクエリで親子を一括取得
Application__c app = [
    SELECT Id, Name,
        (SELECT Id, Origin__c, Destination__c FROM Routes__r ORDER BY SortOrder__c),
        (SELECT Id, Name, Address__c FROM Offices__r ORDER BY SortOrder__c)
    FROM Application__c
    WHERE Id = :applicationId
];

// ✅ 孫レコードは別クエリ → Map化
Map<Id, List<Garage__c>> garagesByOfficeId = new Map<Id, List<Garage__c>>();
for (Garage__c g : [SELECT Id, Office__c, Address__c FROM Garage__c WHERE Office__c IN :officeIds]) {
    if (!garagesByOfficeId.containsKey(g.Office__c)) {
        garagesByOfficeId.put(g.Office__c, new List<Garage__c>());
    }
    garagesByOfficeId.get(g.Office__c).add(g);
}

// ❌ ループ内SOQL禁止
```

### DML操作
```java
// ✅ リストに貯めて一括DML
List<Route__c> routesToUpsert = new List<Route__c>();
for (ApplicationSaveRequest.RouteRequest rr : request.routes) {
    routesToUpsert.add(new Route__c(
        Id = rr.id,
        Application__c = application.Id,
        Origin__c = rr.origin,
        Destination__c = rr.destination,
        SortOrder__c = rr.sortOrder
    ));
}
if (!routesToUpsert.isEmpty()) {
    upsert routesToUpsert;
}

// ❌ ループ内DML禁止
```

## Git運用ルール

### ブランチ戦略

```
main (本番環境)
├── feature/[YYYYMMDD]-[タスク名]    # 新機能開発
└── fix/[YYYYMMDD]-[修正内容]         # バグ修正
```

**運用ルール**:
- **main**: 本番環境にデプロイ済みのソースコード
- **feature/\*、fix/\***: mainから分岐し、作業完了後にPRでmainへマージ
- ブランチ名は`.steering/`のディレクトリ名と一致させる

### コミットメッセージ規約

```
<type>(<scope>): <subject>
```

**Type**: feat / fix / docs / style / refactor / test / chore
**Scope**: apex / lwc / object / permission / layout

**例**:
```
feat(lwc): applicationEntryコンポーネントを追加
feat(apex): ApplicationControllerの一括保存を実装
feat(object): Application__c, Route__cオブジェクトを追加
fix(lwc): タブ切り替え時のデータ消失を修正
test(apex): ApplicationControllerTestのバルクテストを追加
```

### プルリクエスト

**作成前のチェック**:
- [ ] Apexテストがパス
- [ ] テストカバレッジ85%以上
- [ ] with sharing が適切に設定されている
- [ ] SOQLがループ外で実行されている
- [ ] Sandbox環境にデプロイ・動作確認済み

## テスト戦略

### Apexテスト

**カバレッジ目標**: 85%以上（最低75%）

**テストクラス構造**:
```java
@IsTest
private class ApplicationControllerTest {

    @TestSetup
    static void setup() {
        // テスト用申請書+子レコードを作成
        Application__c app = new Application__c(
            ApplicationDate__c = Date.today(),
            TransportBureau__c = '北海道運輸局長',
            ApplicantName__c = 'テスト交通',
            // ... 必須項目
        );
        insert app;

        List<Route__c> routes = new List<Route__c>();
        routes.add(new Route__c(
            Application__c = app.Id,
            RouteNumber__c = 1,
            Origin__c = '札幌駅',
            Destination__c = '旭川駅',
            Distance__c = 12.5,
            SortOrder__c = 1
        ));
        insert routes;
    }

    // テスト命名: メソッド名_条件_期待結果
    @IsTest
    static void getApplicationDetail_existingRecord_returnsDetailWithChildren() {
        // Given
        Application__c app = [SELECT Id FROM Application__c LIMIT 1];

        // When
        Test.startTest();
        ApplicationDetailWrapper detail =
            ApplicationController.getApplicationDetail(app.Id);
        Test.stopTest();

        // Then
        Assert.isNotNull(detail, '詳細が取得できること');
        Assert.areEqual(1, detail.routes.size(), '路線が1件取得できること');
    }
}
```

**テスト種別**:
- [ ] 正常系テスト（CRUD各操作）
- [ ] 異常系テスト（バリデーションエラー、権限不足）
- [ ] 境界値テスト（子レコード0件、最大件数）
- [ ] バルクテスト（子レコード各20件の申請書）

### LWC Jestテスト

```javascript
import { createElement } from 'lwc';
import ApplicationList from 'c/applicationList';
import getApplications from '@salesforce/apex/ApplicationController.getApplications';

jest.mock('@salesforce/apex/ApplicationController.getApplications',
    () => ({ default: jest.fn() }), { virtual: true }
);

describe('c-application-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('一覧データが正しく表示される', async () => {
        // Given
        getApplications.mockResolvedValue([
            { id: '001xx', name: 'APP-00001', applicantName: 'テスト交通' }
        ]);

        // When
        const element = createElement('c-application-list', { is: ApplicationList });
        document.body.appendChild(element);
        await Promise.resolve();

        // Then
        const rows = element.shadowRoot.querySelectorAll('tr');
        expect(rows.length).toBeGreaterThan(0);
    });
});
```

## コードレビュー基準

### Salesforce固有のレビューポイント

**ガバナ制限**:
- [ ] SOQLがループ外で実行されているか
- [ ] DMLが一括実行されているか
- [ ] リレーションクエリで取得回数が最適化されているか

**セキュリティ**:
- [ ] with sharing が適切か
- [ ] 動的SOQLを使用していないか（使用する場合はbind変数）

**設計**:
- [ ] 既存パターン（JSON SaveRequest、Wrapper、key管理）に沿っているか
- [ ] 共通コンポーネントが再利用されているか

**テスト**:
- [ ] カバレッジ85%以上
- [ ] 正常系・異常系・バルクのテストが含まれているか

### レビューコメントの優先度
- `[必須]`: 修正必須（ガバナ制限違反、セキュリティ問題）
- `[推奨]`: 修正推奨（パフォーマンス、可読性）
- `[提案]`: 検討してほしい
- `[質問]`: 理解のための質問

## デプロイメントプロセス

### デプロイフロー

```
開発 (Developer Sandbox) → 本番 (Production)
```

### デプロイコマンド

```bash
# Sandboxへのデプロイ
sf project deploy start --source-dir force-app --target-org dev --test-level RunLocalTests

# 本番へのデプロイ
sf project deploy start --source-dir force-app --target-org production --test-level RunLocalTests
```

### デプロイ前チェックリスト
- [ ] Apexテスト全件パス
- [ ] カバレッジ75%以上（目標85%）
- [ ] Sandbox環境で動作確認完了
- [ ] 権限セットの割り当て手順確認

## 開発環境セットアップ

### 必要なツール

| ツール | 用途 | インストール方法 |
|--------|------|-----------------|
| Salesforce CLI (sf) | デプロイ・リトリーブ | devcontainerに同梱 |
| Node.js (v20+) | LWC Jestテスト | devcontainerに同梱 |
| Git | ソース管理 | devcontainerに同梱 |

### セットアップ手順

```bash
# 1. devcontainerを起動

# 2. 依存関係のインストール（LWC Jestテスト用）
cd Salesforce && npm install

# 3. Salesforce組織の認証
sf org login web --alias dev --set-default

# 4. ソースのデプロイ
sf project deploy start --source-dir force-app
```
