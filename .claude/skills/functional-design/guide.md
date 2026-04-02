# 機能設計書作成ガイド（Salesforce向け）

このガイドは、プロダクト要求定義書(PRD)に基づいてSalesforceプロジェクトの機能設計書を作成するための実践的な指針を提供します。

## 機能設計書の目的

機能設計書は、PRDで定義された「何を作るか」を「どう実現するか」に落とし込むドキュメントです。

**主な内容**:
- システム構成図（Salesforceプラットフォームアーキテクチャ）
- データモデル詳細設計（オブジェクト・項目・リレーション）
- Apexクラス設計
- LWCコンポーネント設計
- Flow設計（該当する場合）
- エラーハンドリング
- テスト戦略

## 作成の基本フロー

### ステップ1: PRDの確認

機能設計書を作成する前に、必ずPRDを確認します。

```
PRDの内容に基づいて機能設計書を作成してください。
特に優先度P0(MVP)の機能に焦点を当ててください。
```

### ステップ2: システム構成図の作成

#### Mermaid記法の使用

システム構成図はMermaid記法で記述します。

**Salesforceプラットフォームアーキテクチャの例**:
```mermaid
graph TB
    User[ユーザー]
    LWC[LWCコンポーネント]
    Apex[Apexコントローラー]
    SOQL[SOQL/DML]
    DB[(Salesforceデータベース)]
    Chatter[Chatter API]
    CustomMeta[カスタムメタデータ]

    User --> LWC
    LWC --> Apex
    Apex --> SOQL
    SOQL --> DB
    Apex --> Chatter
    Apex --> CustomMeta
```

**より詳細な例（停滞商談アラート）**:
```mermaid
graph TB
    Manager[営業管理者]
    StagnantList[停滞商談リストLWC]
    Controller[StagnantOpportunityController]
    ConnectApi[ConnectApi - Chatter]
    OppHistory[OpportunityFieldHistory]
    Opp[Opportunity]
    Setting[StagnantAlertSetting__mdt]

    Manager --> StagnantList
    StagnantList --> Controller
    Controller --> OppHistory
    Controller --> Opp
    Controller --> Setting
    Controller --> ConnectApi
```

### ステップ3: データモデル詳細設計

#### Salesforceオブジェクト定義

PRDで定義されたデータモデルをさらに詳細化します。

**カスタムメタデータの例**:
```
オブジェクト: StagnantAlertSetting__mdt
説明: 停滞判定のしきい値と動作パラメータを管理

項目定義:
- ThresholdDays__c (数値, 整数, 必須): 停滞とみなす日数
- ReminderMessageTemplate__c (テキスト長文): Chatter投稿テンプレート
- IsActive__c (チェックボックス, 必須): 有効フラグ

デフォルトレコード:
- DeveloperName: Default
- ThresholdDays__c: 14
- IsActive__c: true
```

#### ER図の作成

オブジェクト間のリレーションをER図で示します。

```mermaid
erDiagram
    Opportunity ||--o{ OpportunityFieldHistory : "項目履歴"
    Opportunity }o--|| User : "所有者"
    StagnantAlertSetting_mdt {
        number ThresholdDays
        text ReminderMessageTemplate
        boolean IsActive
    }
    Opportunity {
        string Name
        reference OwnerId
        currency Amount
        picklist StageName
        boolean IsClosed
    }
    OpportunityFieldHistory {
        reference OpportunityId
        string Field
        datetime CreatedDate
        string OldValue
        string NewValue
    }
```

### ステップ4: Apexクラス設計

Salesforce開発ではApexクラスの設計が中心となります。

#### コントローラークラス

**責務**: LWCからの呼び出しを受け、ビジネスロジックを実行してデータを返す

```java
// StagnantOpportunityController
public with sharing class StagnantOpportunityController {

    // 停滞商談リストを取得する
    @AuraEnabled(cacheable=true)
    public static List<StagnantOpportunityWrapper> getStagnantOpportunities(String ownerFilter);

    // Chatterリマインドを投稿する
    @AuraEnabled
    public static void postReminder(Id opportunityId, Integer stagnantDays);
}
```

**重要なポイント**:
- `with sharing` でセキュリティモデルを尊重
- `@AuraEnabled(cacheable=true)` で読み取り専用メソッドのキャッシュを有効化
- `@AuraEnabled` で更新系メソッドを公開（cacheableはfalse）

#### ラッパークラス

LWCに返すデータ構造を定義します。

```java
// StagnantOpportunityWrapper
public class StagnantOpportunityWrapper {
    @AuraEnabled public Id opportunityId;
    @AuraEnabled public String opportunityName;
    @AuraEnabled public String ownerName;
    @AuraEnabled public Decimal amount;
    @AuraEnabled public String stageName;
    @AuraEnabled public Integer stagnantDays;
    @AuraEnabled public Date lastStageChangeDate;
}
```

#### サービスクラス（複雑なロジックの場合）

ビジネスロジックをコントローラーから分離する場合:

```java
// StagnantOpportunityService
public with sharing class StagnantOpportunityService {

    // しきい値を取得する
    public static Integer getThresholdDays();

    // ステージ最終変更日を取得する
    public static Map<Id, DateTime> getLastStageChangeDates(Set<Id> opportunityIds);

    // 停滞日数を計算する
    public static Integer calculateStagnantDays(DateTime lastStageChangeDate);
}
```

### ステップ5: LWCコンポーネント設計

#### コンポーネント構成

```
stagnantOpportunityList/
├── stagnantOpportunityList.html    # テンプレート
├── stagnantOpportunityList.js      # コントローラー
├── stagnantOpportunityList.css     # スタイル
└── stagnantOpportunityList.js-meta.xml  # メタデータ
```

#### プロパティとメソッド

```javascript
// stagnantOpportunityList.js
export default class StagnantOpportunityList extends LightningElement {
    // プロパティ
    stagnantOpportunities;  // 停滞商談リスト
    ownerFilter = '';        // 担当者フィルタ
    thresholdDays;           // しきい値表示用
    isLoading = false;       // ローディング状態
    error;                   // エラー情報

    // ライフサイクル
    connectedCallback();     // 初期データ読み込み

    // イベントハンドラ
    handleFilterChange(event);   // フィルタ変更
    handleRemindClick(event);    // リマインドボタン押下

    // Wire
    @wire(getStagnantOpportunities, { ownerFilter: '$ownerFilter' })
    wiredOpportunities;
}
```

#### メタデータ設定

```xml
<?xml version="1.0" encoding="UTF-8"?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>62.0</apiVersion>
    <isExposed>true</isExposed>
    <targets>
        <target>lightning__RecordPage</target>
    </targets>
    <targetConfigs>
        <targetConfig targets="lightning__RecordPage">
            <objects>
                <object>Opportunity</object>
            </objects>
        </targetConfig>
    </targetConfigs>
</LightningComponentBundle>
```

### ステップ6: ユースケース図

主要なユースケースをシーケンス図で表現します。

**停滞商談リスト表示フロー**:
```mermaid
sequenceDiagram
    participant Manager as 営業管理者
    participant LWC as 停滞商談リストLWC
    participant Apex as StagnantOpportunityController
    participant DB as Salesforce DB
    participant Meta as カスタムメタデータ

    Manager->>LWC: 商談レコードページを開く
    LWC->>Apex: getStagnantOpportunities()
    Apex->>Meta: しきい値を取得
    Meta-->>Apex: ThresholdDays = 14
    Apex->>DB: OpportunityFieldHistory SOQL
    DB-->>Apex: ステージ変更履歴
    Apex->>DB: Opportunity SOQL
    DB-->>Apex: オープン商談一覧
    Apex->>Apex: 停滞日数を計算・フィルタ
    Apex-->>LWC: StagnantOpportunityWrapper[]
    LWC-->>Manager: 停滞商談リストを表示
```

**Chatterリマインド送信フロー**:
```mermaid
sequenceDiagram
    participant Manager as 営業管理者
    participant LWC as 停滞商談リストLWC
    participant Apex as StagnantOpportunityController
    participant Chatter as ConnectApi

    Manager->>LWC: リマインドボタンをクリック
    LWC->>Apex: postReminder(oppId, stagnantDays)
    Apex->>Apex: メッセージテンプレート組み立て
    Apex->>Chatter: FeedItem投稿（@メンション付き）
    Chatter-->>Apex: 投稿成功
    Apex-->>LWC: 成功レスポンス
    LWC-->>Manager: トースト通知（成功）
```

### ステップ7: UI設計

#### LWCコンポーネントのレイアウト

```
┌─────────────────────────────────────────────────┐
│ 停滞商談アラート          14日以上ステージ未変更  │
├─────────────────────────────────────────────────┤
│ 担当者フィルタ: [________________] 🔍            │
├──────┬────────┬────────┬──────┬──────┬──────────┤
│ 商談名 │ 担当者  │ 金額    │ステージ│停滞日数│アクション │
├──────┼────────┼────────┼──────┼──────┼──────────┤
│ 商談A  │ 鈴木一郎│ ¥500万 │提案   │ 21日  │[リマインド]│
│ 商談B  │ 田中花子│ ¥300万 │見積   │ 16日  │[リマインド]│
│ 商談C  │ 鈴木一郎│ ¥100万 │交渉   │ 14日  │[リマインド]│
├──────┴────────┴────────┴──────┴──────┴──────────┤
│ 表示件数: 3件                                     │
└─────────────────────────────────────────────────┘
```

#### カラーコーディング

**停滞日数の色分け**:
- 30日以上: 赤（slds-text-color_error）- 重度の停滞
- 14-29日: オレンジ（slds-text-color_warning）- 要注意
- 14日未満: 表示対象外

#### 空状態

```
┌─────────────────────────────────────────────────┐
│ 停滞商談アラート          14日以上ステージ未変更  │
├─────────────────────────────────────────────────┤
│                                                   │
│        ✅ 停滞している商談はありません              │
│                                                   │
└─────────────────────────────────────────────────┘
```

### ステップ8: Apex SOQLクエリ設計

ガバナ制限を考慮したクエリ設計を行います。

**停滞商談取得クエリ**:
```sql
-- ステップ1: ステージ変更履歴から最終変更日を取得
SELECT OpportunityId, MAX(CreatedDate) lastChangeDate
FROM OpportunityFieldHistory
WHERE Field = 'StageName'
GROUP BY OpportunityId

-- ステップ2: オープン商談を取得
SELECT Id, Name, OwnerId, Owner.Name, Amount, StageName, CreatedDate
FROM Opportunity
WHERE IsClosed = false
```

**ガバナ制限への対応**:
- SOQLクエリは2回に抑える（OpportunityFieldHistory + Opportunity）
- 結果のフィルタリングとマッチングはApex内のMapで処理
- LIMIT句で最大取得件数を制御（1,000件）

### ステップ9: エラーハンドリング

#### Apex側

| エラー種別 | 処理 | LWCへの伝達 |
|-----------|------|------------|
| SOQLクエリ例外 | try-catchでキャッチ | AuraHandledException でユーザーフレンドリーなメッセージ |
| 項目履歴データなし | CreatedDateをフォールバック | 正常動作（エラーではない） |
| Chatter投稿失敗 | try-catchでキャッチ | AuraHandledException でエラーメッセージ |
| カスタムメタデータ未設定 | デフォルト値14日を使用 | 正常動作（エラーではない） |
| 権限不足 | SecurityExceptionをキャッチ | 「権限が不足しています」メッセージ |

```java
// Apex例外ハンドリングのパターン
try {
    // ビジネスロジック
} catch (QueryException e) {
    throw new AuraHandledException('データの取得に失敗しました。管理者に連絡してください。');
} catch (ConnectApi.ConnectApiException e) {
    throw new AuraHandledException('Chatterへの投稿に失敗しました: ' + e.getMessage());
}
```

#### LWC側

| エラー種別 | 表示方法 | メッセージ |
|-----------|---------|-----------|
| データ取得エラー | エラーパネル表示 | 「データの読み込みに失敗しました」 |
| リマインド送信エラー | トースト通知（error） | 「リマインドの送信に失敗しました」 |
| リマインド送信成功 | トースト通知（success） | 「リマインドを送信しました」 |

```javascript
// LWCトースト通知のパターン
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

this.dispatchEvent(new ShowToastEvent({
    title: '成功',
    message: 'リマインドを送信しました',
    variant: 'success'
}));
```

### ステップ10: テスト戦略

#### Apexテスト

```java
@IsTest
private class StagnantOpportunityControllerTest {

    // 正常系: 停滞商談が存在する場合
    @IsTest static void testGetStagnantOpportunities_withStagnant() { }

    // 正常系: 停滞商談が存在しない場合
    @IsTest static void testGetStagnantOpportunities_noStagnant() { }

    // 境界値: しきい値ちょうどの商談
    @IsTest static void testGetStagnantOpportunities_exactThreshold() { }

    // 異常系: 項目履歴がない商談（CreatedDateフォールバック）
    @IsTest static void testGetStagnantOpportunities_noHistory() { }

    // フィルタ: 担当者名でのフィルタリング
    @IsTest static void testGetStagnantOpportunities_withOwnerFilter() { }

    // 正常系: Chatterリマインド投稿成功
    @IsTest static void testPostReminder_success() { }

    // バルク: 200件以上の商談データ
    @IsTest static void testGetStagnantOpportunities_bulk() { }
}
```

**テストデータ作成の方針**:
- `@TestSetup` でテスト用の商談・ユーザーデータを作成
- 項目履歴はDML操作では直接作成できないため、テスト内でステージを変更して履歴を生成
- ConnectApi のテストは `Test.isRunningTest()` で分岐

#### LWCテスト（Jest）

```javascript
// stagnantOpportunityList.test.js
describe('c-stagnant-opportunity-list', () => {
    // データ表示テスト
    it('停滞商談リストが正しく表示される');
    it('停滞商談がない場合に空状態メッセージが表示される');

    // フィルタテスト
    it('担当者名でフィルタリングできる');

    // リマインドテスト
    it('リマインドボタン押下でApexメソッドが呼ばれる');
    it('リマインド成功時にサクセストーストが表示される');
    it('リマインド失敗時にエラートーストが表示される');
});
```

## 機能設計書のレビュー

### レビュー観点

```
この機能設計書を評価してください。以下の観点で確認してください:

1. PRDの要件を満たしているか
2. Apexクラスの責務分担は適切か（コントローラー/サービス/ラッパー）
3. SOQLクエリはガバナ制限を考慮しているか
4. LWCコンポーネントのプロパティとメソッドは必要十分か
5. エラーハンドリングは網羅されているか
6. with sharing でセキュリティモデルを尊重しているか
7. テストケースは正常系/異常系/境界値/バルクを網羅しているか
8. 宣言的カスタマイズとプログラム的カスタマイズの使い分けは適切か
```

### 改善の実施

レビューの指摘に基づいて改善します。

## まとめ

Salesforce向け機能設計書作成の成功のポイント:

1. **PRDとの整合性**: PRDで定義された要件を正確に反映
2. **Mermaid記法の活用**: システム構成図・シーケンス図・ER図で視覚的に表現
3. **Apexクラス設計**: コントローラー/サービス/ラッパーの責務分離
4. **ガバナ制限の考慮**: SOQLクエリ数、DML数、バルク処理を常に意識
5. **LWCコンポーネント設計**: プロパティ、メソッド、メタデータを明確に
6. **セキュリティ**: `with sharing`、FLS/CRUDの考慮
7. **テスト戦略**: 正常系/異常系/境界値/バルクの網羅、カバレッジ85%以上目標
