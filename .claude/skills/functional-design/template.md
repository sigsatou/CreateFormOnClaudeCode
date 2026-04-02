# 機能設計書 (Functional Design Document)

## システム構成図

```mermaid
graph TB
    User[ユーザー]
    LWC[LWCコンポーネント]
    Apex[Apexコントローラー]
    SOQL[SOQL/DML]
    DB[(Salesforceデータベース)]

    User --> LWC
    LWC --> Apex
    Apex --> SOQL
    SOQL --> DB
```

## 技術スタック

| 分類 | 技術 | 選定理由 |
|------|------|----------|
| プラットフォーム | Salesforce ([エディション]) | [理由] |
| APIバージョン | [例: 62.0] | [理由] |
| UI | LWC (Lightning Web Components) | [理由] |
| ビジネスロジック | Apex | [理由] |
| 自動化 | [Flow / Apex Batch / なし] | [理由] |
| 設定管理 | [カスタムメタデータ / カスタム設定 / なし] | [理由] |

## データモデル詳細設計

### 標準オブジェクトの利用

#### [標準オブジェクト名]

**利用する標準項目**:

| 項目名 | API名 | データ型 | 用途 |
|--------|--------|----------|------|
| [項目名] | [API名] | [型] | [用途] |

**項目履歴管理**（該当する場合）:
- [追跡対象項目]: [目的]

### カスタムオブジェクト / カスタムメタデータ

#### [オブジェクト名] (`API名__c` / `API名__mdt`)

**説明**: [オブジェクトの目的]

**項目定義**:

| 項目名 | API名 | データ型 | 必須 | デフォルト値 | 説明 |
|--------|--------|----------|------|------------|------|
| [項目名] | [API名__c] | [型] | [○/×] | [値] | [説明] |

**デフォルトレコード**（カスタムメタデータの場合）:
- DeveloperName: [名前]
- [項目]: [値]

### ER図

```mermaid
erDiagram
    OBJECT1 ||--o{ OBJECT2 : "リレーション名"
    OBJECT1 {
        string field1
        reference field2
    }
    OBJECT2 {
        string field1
        reference parentId FK
    }
```

## Apexクラス設計

### [コントローラークラス名]

**責務**: [責務の説明]

**共有モデル**: `with sharing`

```java
public with sharing class [ClassName] {

    @AuraEnabled(cacheable=true)
    public static [ReturnType] [methodName]([params]) {
        // [処理概要]
    }

    @AuraEnabled
    public static [ReturnType] [methodName]([params]) {
        // [処理概要]
    }
}
```

**メソッド詳細**:

| メソッド名 | 引数 | 戻り値 | cacheable | 説明 |
|-----------|------|--------|-----------|------|
| [メソッド名] | [引数] | [型] | [true/false] | [説明] |

### [ラッパークラス名]

**説明**: [LWCに返すデータ構造]

```java
public class [WrapperName] {
    @AuraEnabled public [Type] [field1];
    @AuraEnabled public [Type] [field2];
}
```

### [サービスクラス名]（該当する場合）

**責務**: [ビジネスロジックの説明]

```java
public with sharing class [ServiceName] {
    public static [ReturnType] [methodName]([params]) {
        // [処理概要]
    }
}
```

## LWCコンポーネント設計

### [コンポーネント名]

**ファイル構成**:
```
[componentName]/
├── [componentName].html
├── [componentName].js
├── [componentName].css
└── [componentName].js-meta.xml
```

**配置先**: [lightning__RecordPage / lightning__AppPage / lightning__HomePage]

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| [プロパティ名] | [型] | [説明] | [値] |

**メソッド**:

| メソッド名 | トリガー | 説明 |
|-----------|---------|------|
| [メソッド名] | [イベント/ライフサイクル] | [説明] |

**Wire/Imperative呼び出し**:

| Apexメソッド | 呼び出し方式 | パラメータ | 説明 |
|-------------|------------|-----------|------|
| [メソッド名] | [wire / imperative] | [パラメータ] | [説明] |

**メタデータ設定**:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>[バージョン]</apiVersion>
    <isExposed>true</isExposed>
    <targets>
        <target>[配置先]</target>
    </targets>
    <targetConfigs>
        <targetConfig targets="[配置先]">
            <objects>
                <object>[対象オブジェクト]</object>
            </objects>
        </targetConfig>
    </targetConfigs>
</LightningComponentBundle>
```

## ユースケース図

### [ユースケース1]

```mermaid
sequenceDiagram
    participant User as [ユーザーロール]
    participant LWC as [LWCコンポーネント]
    participant Apex as [Apexクラス]
    participant DB as Salesforce DB

    User->>LWC: [操作]
    LWC->>Apex: [メソッド呼び出し]
    Apex->>DB: [SOQLクエリ]
    DB-->>Apex: [データ]
    Apex-->>LWC: [レスポンス]
    LWC-->>User: [表示結果]
```

**フロー説明**:
1. [ステップ1]
2. [ステップ2]
3. [ステップ3]

### [ユースケース2]

```mermaid
sequenceDiagram
    participant User as [ユーザーロール]
    participant LWC as [LWCコンポーネント]
    participant Apex as [Apexクラス]
    participant External as [外部サービス/API]

    User->>LWC: [操作]
    LWC->>Apex: [メソッド呼び出し]
    Apex->>External: [API呼び出し]
    External-->>Apex: [レスポンス]
    Apex-->>LWC: [結果]
    LWC-->>User: [表示/通知]
```

## UI設計

### 画面レイアウト

```
┌─────────────────────────────────────────────────┐
│ [コンポーネントタイトル]          [補足情報]       │
├─────────────────────────────────────────────────┤
│ [フィルタ/操作エリア]                              │
├──────┬────────┬────────┬──────┬──────────────────┤
│ [列1] │ [列2]  │ [列3]  │ [列4] │ [アクション列]   │
├──────┼────────┼────────┼──────┼──────────────────┤
│ [値]  │ [値]   │ [値]   │ [値]  │ [ボタン]         │
├──────┴────────┴────────┴──────┴──────────────────┤
│ [フッター情報]                                     │
└─────────────────────────────────────────────────┘
```

### カラーコーディング

| 条件 | SLDS クラス | 色 | 用途 |
|------|-----------|-----|------|
| [条件1] | [slds-text-color_error] | [赤] | [説明] |
| [条件2] | [slds-text-color_warning] | [オレンジ] | [説明] |

### 空状態表示

```
┌─────────────────────────────────────────────────┐
│ [コンポーネントタイトル]                           │
├─────────────────────────────────────────────────┤
│                                                   │
│        [空状態メッセージ]                           │
│                                                   │
└─────────────────────────────────────────────────┘
```

## SOQLクエリ設計

### [クエリ1: 説明]

```sql
SELECT [fields]
FROM [Object]
WHERE [conditions]
ORDER BY [sort]
LIMIT [limit]
```

**ガバナ制限への考慮**:
- [考慮事項1]
- [考慮事項2]

### [クエリ2: 説明]

```sql
SELECT [fields]
FROM [Object]
WHERE [conditions]
```

## Flow設計（該当する場合）

### [フロー名]

**種別**: [レコードトリガーフロー / スケジュールトリガーフロー / 画面フロー]

**トリガー条件**: [いつ実行されるか]

**処理フロー**:
```mermaid
flowchart TD
    Start([開始]) --> Condition{[条件分岐]}
    Condition -->|Yes| Action1[アクション1]
    Condition -->|No| End([終了])
    Action1 --> Action2[アクション2]
    Action2 --> End
```

**要素詳細**:

| 要素 | 種別 | 説明 |
|------|------|------|
| [要素名] | [決定/割り当て/レコード取得/レコード更新/etc] | [説明] |

## エラーハンドリング

### Apex側

| エラー種別 | 例外クラス | 処理 | LWCへの伝達 |
|-----------|-----------|------|------------|
| [種別1] | [Exception] | [処理内容] | AuraHandledException: [メッセージ] |
| [種別2] | [Exception] | [処理内容] | AuraHandledException: [メッセージ] |

### LWC側

| エラー種別 | 表示方法 | メッセージ |
|-----------|---------|-----------|
| [種別1] | [トースト通知(error) / エラーパネル] | [メッセージ] |
| [種別2] | [トースト通知(error) / エラーパネル] | [メッセージ] |

### 成功通知

| 操作 | 表示方法 | メッセージ |
|------|---------|-----------|
| [操作1] | トースト通知(success) | [メッセージ] |

## セキュリティ考慮事項

### Apexセキュリティ

| クラス名 | 共有モデル | 理由 |
|---------|-----------|------|
| [クラス名] | [with sharing / without sharing / inherited sharing] | [理由] |

### FLS/CRUD確認

- [確認事項1]
- [確認事項2]

### データアクセス制御

- [制御方針1]
- [制御方針2]

## パフォーマンス最適化

### ガバナ制限対応

| 制限項目 | 上限 | 本設計での使用量 | 対策 |
|---------|------|----------------|------|
| SOQLクエリ数 | 100/トランザクション | [使用数] | [対策] |
| DML操作数 | 150/トランザクション | [使用数] | [対策] |
| SOQLクエリ行数 | 50,000/トランザクション | [想定行数] | [対策] |

### その他の最適化

- [最適化1]: [説明]
- [最適化2]: [説明]

## テスト戦略

### Apexテスト

#### [テストクラス名]

| テストメソッド | テスト種別 | テスト内容 |
|--------------|-----------|-----------|
| [メソッド名] | 正常系 | [説明] |
| [メソッド名] | 正常系 | [説明] |
| [メソッド名] | 異常系 | [説明] |
| [メソッド名] | 境界値 | [説明] |
| [メソッド名] | バルク | [説明] |

**テストデータ作成方針**:
- [方針1]
- [方針2]

**カバレッジ目標**: [目標値]%以上

### LWCテスト（Jest）

| テストケース | テスト内容 |
|-------------|-----------|
| [テスト名] | [説明] |
| [テスト名] | [説明] |
