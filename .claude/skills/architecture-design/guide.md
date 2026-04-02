# アーキテクチャ設計ガイド（Salesforce向け）

## 基本原則

### 1. 技術選定には理由を明記

**悪い例**:
```
- Apex
- LWC
```

**良い例**:
```
- Apex (with sharing)
  - 停滞商談の検出ロジックはSOQLの集約クエリとApex内のMap処理を組み合わせる必要があり、
    Flowでは実現困難
  - ConnectApi（Chatter投稿）はApexからのみ呼び出し可能
  - with sharing により商談の共有ルールを自動的に尊重

- LWC (Lightning Web Components)
  - 商談レコードページに配置するカスタムUIコンポーネントが必要
  - 標準リストビューやレポートでは「ステージ最終変更日からの経過日数」を
    リアルタイムに計算・表示できない
  - リマインドボタンなどのインタラクティブな操作が必要

- カスタムメタデータ型 (Custom Metadata Type)
  - しきい値（日数）を管理者が変更可能にする必要がある
  - カスタム設定と異なり、メタデータデプロイに含められるため環境移行が容易
  - SOQLのカウント制限にカウントされない
```

### 2. 宣言的カスタマイズ優先の原則

Salesforce開発では、宣言的カスタマイズを最優先とし、プログラム的カスタマイズは必要な場合のみ使用します。

**判断フローチャート**:
```
要件の確認
  → 標準機能で実現可能？ → Yes → 標準機能を使用
  → No
  → 宣言的カスタマイズで実現可能？ → Yes → Flow/バリデーションルール等を使用
  → No
  → プログラム的カスタマイズ（Apex/LWC）を使用
```

**宣言的カスタマイズの例**:
- バリデーションルール: 入力値の検証
- 数式項目: 計算結果の表示
- Flow: レコード操作の自動化、画面フロー
- レポート・ダッシュボード: データの可視化
- ページレイアウト: 画面構成

**プログラム的カスタマイズが必要な場合**:
- 複雑な集約クエリやデータ加工が必要
- 外部APIとの連携が必要
- 標準UIでは実現できないカスタムUI
- Flowのトランザクション制御では対応できない複雑な処理

### 3. レイヤー分離の原則

Salesforceプラットフォーム上でもレイヤー分離を適用します:

```
LWC（UIレイヤー） → Apex Controller → Apex Service → SOQL/DML（データレイヤー）
```

各レイヤーの責務:

**LWC（UIレイヤー）**:
```javascript
// 責務: ユーザー操作の受付、データの表示、トースト通知
// OK: Apexコントローラーを呼び出す
import getStagnantOpportunities from '@salesforce/apex/StagnantOpportunityController.getStagnantOpportunities';

// NG: LWC内で直接ビジネスロジックを実装する
```

**Apexコントローラー**:
```java
// 責務: LWCとの接点、入力バリデーション、サービス呼び出し
public with sharing class StagnantOpportunityController {
    @AuraEnabled(cacheable=true)
    public static List<StagnantOpportunityWrapper> getStagnantOpportunities(String ownerFilter) {
        // サービスクラスに委譲
        return StagnantOpportunityService.getStagnantOpportunities(ownerFilter);
    }
}
```

**Apexサービス**:
```java
// 責務: ビジネスロジックの実装
public with sharing class StagnantOpportunityService {
    public static List<StagnantOpportunityWrapper> getStagnantOpportunities(String ownerFilter) {
        Integer thresholdDays = getThresholdDays();
        // ビジネスロジック実装
    }
}
```

### 4. 測定可能な要件

すべてのパフォーマンス要件はSalesforce環境で測定可能な形で記述します。

## ガバナ制限を考慮した設計

### ガバナ制限の主要項目

| 制限項目 | 同期トランザクション | 非同期トランザクション |
|---------|-------------------|-------------------|
| SOQLクエリ数 | 100 | 200 |
| SOQLクエリ行数 | 50,000 | 50,000 |
| DML操作数 | 150 | 150 |
| DML行数 | 10,000 | 10,000 |
| CPU時間 | 10,000ms | 60,000ms |
| ヒープサイズ | 6MB | 12MB |
| Callout数 | 100 | 100 |
| Calloutタイムアウト | 120秒 | 120秒 |

### 設計パターン

**SOQLクエリの最適化**:
```java
// 悪い例: ループ内でSOQL（N+1問題）
for (Opportunity opp : opportunities) {
    List<OpportunityFieldHistory> history =
        [SELECT Id FROM OpportunityFieldHistory WHERE OpportunityId = :opp.Id]; // ❌
}

// 良い例: 一括取得してMap化
Map<Id, List<OpportunityFieldHistory>> historyMap = new Map<Id, List<OpportunityFieldHistory>>();
for (OpportunityFieldHistory h : [
    SELECT OpportunityId, CreatedDate, OldValue, NewValue
    FROM OpportunityFieldHistory
    WHERE OpportunityId IN :opportunityIds AND Field = 'StageName'
]) {
    if (!historyMap.containsKey(h.OpportunityId)) {
        historyMap.put(h.OpportunityId, new List<OpportunityFieldHistory>());
    }
    historyMap.get(h.OpportunityId).add(h);
}
```

**バルク処理対応**:
```java
// 悪い例: 1件ずつDML
for (Task t : tasksToCreate) {
    insert t; // ❌
}

// 良い例: 一括DML
insert tasksToCreate; // ✅
```

**大量データ処理（バッチApex）**:
```java
// 50,000件以上のデータを処理する場合
public class StagnantOpportunityBatch implements Database.Batchable<SObject> {
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id, Name, StageName, OwnerId FROM Opportunity WHERE IsClosed = false
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Opportunity> scope) {
        // 200件ずつ処理される
    }

    public void finish(Database.BatchableContext bc) {
        // 完了処理
    }
}
```

## セキュリティアーキテクチャ

### Salesforceセキュリティモデルの4層

```
┌─────────────────────────────────────┐
│ 1. 組織レベル                        │ ← IPアドレス制限、ログインポリシー
├─────────────────────────────────────┤
│ 2. オブジェクトレベル（CRUD）          │ ← プロファイル、権限セット
├─────────────────────────────────────┤
│ 3. 項目レベル（FLS）                  │ ← 項目レベルセキュリティ
├─────────────────────────────────────┤
│ 4. レコードレベル                     │ ← OWD、共有ルール、ロール階層
└─────────────────────────────────────┘
```

### Apexでのセキュリティ対応

**with sharing の使い分け**:

| キーワード | 用途 | 説明 |
|-----------|------|------|
| `with sharing` | 標準的なApexクラス | ユーザーの共有ルールを尊重（推奨） |
| `without sharing` | システム処理 | 共有ルールを無視（管理者権限で実行が必要な場合のみ） |
| `inherited sharing` | ユーティリティクラス | 呼び出し元の共有設定を継承 |

```java
// 推奨: with sharing をデフォルトとする
public with sharing class StagnantOpportunityController {
    // ユーザーがアクセス可能な商談のみ取得される
}
```

**FLS/CRUDチェック**:
```java
// Schema.DescribeSObjectResult による権限チェック
if (!Schema.sObjectType.Opportunity.isAccessible()) {
    throw new AuraHandledException('商談へのアクセス権限がありません');
}
```

## スケーラビリティ設計

### データ量増加への対応

**想定データ量と対策**:

| データ量 | 対策 |
|---------|------|
| ~1,000件 | SOQLクエリ + Apex内処理で対応 |
| 1,000~50,000件 | SOQL WHERE句での絞り込み最適化、LIMIT句の活用 |
| 50,000件以上 | バッチApex、非同期処理への切り替え |

### 機能拡張性

**カスタムメタデータによる設定の外部化**:
```
設定項目をカスタムメタデータに保持することで:
- コード変更なしで動作パラメータを変更可能
- 環境間のデプロイに含められる
- SOQLの制限にカウントされない
```

**Apexインターフェースによる拡張**:
```java
// 将来の拡張ポイントをインターフェースで定義
public interface ReminderService {
    void sendReminder(Id opportunityId, Integer stagnantDays);
}

// Chatter実装
public class ChatterReminderService implements ReminderService {
    public void sendReminder(Id opportunityId, Integer stagnantDays) {
        // Chatter投稿
    }
}

// 将来: メール実装、Slack実装なども追加可能
```

## デプロイメントアーキテクチャ

### 環境戦略

```
┌──────────┐    ┌──────────┐    ┌──────────┐
│  開発      │ →  │  QA/UAT  │ →  │  本番     │
│ (Sandbox) │    │ (Sandbox)│    │          │
└──────────┘    └──────────┘    └──────────┘
     ↑                                ↑
     │                                │
  Git Repository ─────────────────────┘
  (ソースドリブン開発)
```

### ソースドリブン開発

```bash
# ソース管理フロー
sf project generate --name MyProject     # プロジェクト作成
sf org login web --alias dev             # 組織認証
sf project deploy start --source-dir force-app  # デプロイ
sf project retrieve start --source-dir force-app  # リトリーブ
```

## テスト戦略

### テストピラミッド（Salesforce向け）

```
         /  E2E  \          ← ブラウザテスト（手動/自動）
        / 統合テスト \        ← 複数クラスの連携テスト
       / Apexユニット \       ← 個別クラスのテスト（主力）
      /  LWC Jest テスト \    ← コンポーネント単体テスト
```

### Apexテストの原則

1. **カバレッジ85%以上**（最低75%）
2. **正常系・異常系・境界値・バルクを網羅**
3. **テストデータは@TestSetupで作成**（SeeAllData=false）
4. **ConnectApiなど外部APIのモック対応**

```java
@IsTest
private class StagnantOpportunityControllerTest {
    @TestSetup
    static void setup() {
        // テストデータ作成
        List<Opportunity> opps = new List<Opportunity>();
        for (Integer i = 0; i < 200; i++) {
            opps.add(new Opportunity(
                Name = 'Test Opp ' + i,
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30)
            ));
        }
        insert opps;
    }

    @IsTest
    static void testBulkProcessing() {
        // バルクテスト: 200件以上のデータで正常動作することを確認
        Test.startTest();
        List<StagnantOpportunityWrapper> results =
            StagnantOpportunityController.getStagnantOpportunities(null);
        Test.stopTest();
        // アサーション
    }
}
```

## チェックリスト

- [ ] すべての技術選定に理由が記載されている
- [ ] 宣言的カスタマイズが優先されている（プログラム的カスタマイズの理由が明確）
- [ ] レイヤードアーキテクチャが明確に定義されている
- [ ] ガバナ制限を考慮した設計になっている
- [ ] セキュリティモデル（with sharing / FLS / CRUD / 共有ルール）が定義されている
- [ ] パフォーマンス要件が測定可能である
- [ ] スケーラビリティ（データ量増加への対応）が考慮されている
- [ ] デプロイメント戦略が定義されている
- [ ] テスト戦略が定義されている（カバレッジ85%以上目標）
- [ ] エラーハンドリング方針が明確である
