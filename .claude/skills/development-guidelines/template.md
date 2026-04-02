# 開発ガイドライン (Development Guidelines)

## コーディング規約

### Apex命名規則

#### クラス名
```java
// PascalCase、役割が明確
public class [機能名]Controller { }     // コントローラー
public class [機能名]Service { }        // サービス
public class [機能名]Wrapper { }        // ラッパー/DTO
public class [機能名]Trigger { }        // トリガーハンドラ
@IsTest private class [対象クラス名]Test { }  // テストクラス
```

#### メソッド名・変数名
```java
// メソッド: camelCase、動詞で始める
public static [ReturnType] get[Something]() { }
public static void post[Something]() { }
private static Integer calculate[Something]() { }

// 変数: camelCase、意味が明確
[Type] [descriptiveName] = [value];
Boolean is[Condition] = true;

// 定数: UPPER_SNAKE_CASE
private static final Integer [CONSTANT_NAME] = [value];
```

#### カスタムオブジェクト・項目
```
// オブジェクト: PascalCase + __c / __mdt
[ObjectName]__c          // カスタムオブジェクト
[ObjectName]__mdt        // カスタムメタデータ

// 項目: PascalCase + __c
[FieldName]__c
```

### Apexコードフォーマット

**インデント**: 4スペース

**行の長さ**: 最大120文字

**中括弧**: K&Rスタイル（同じ行に開き中括弧）
```java
public with sharing class ExampleClass {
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
// コンポーネント: camelCase
[componentName]/
├── [componentName].html
├── [componentName].js
├── [componentName].css
└── [componentName].js-meta.xml

// JavaScript: camelCase
// プロパティ: [descriptiveName]
// メソッド: handle[EventName](), get[Something]()
// 定数: UPPER_SNAKE_CASE
```

### コメント規約

**ApexDocコメント**:
```java
/**
 * [クラスの説明]
 */
public with sharing class [ClassName] {

    /**
     * [メソッドの説明]
     *
     * @param [paramName] [パラメータの説明]
     * @return [戻り値の説明]
     * @throws AuraHandledException [例外の説明]
     */
    @AuraEnabled(cacheable=true)
    public static [ReturnType] [methodName]([params]) {
        // 実装
    }
}
```

**インラインコメント（なぜを説明）**:
```java
// ✅ 理由を説明
// [なぜこの実装にしたかの説明]
[コード]

// ❌ 何をしているかの繰り返し（不要）
```

### エラーハンドリング

**Apex（LWC向け）**:
```java
@AuraEnabled
public static void [methodName]([params]) {
    try {
        // ビジネスロジック
    } catch ([ExpectedException] e) {
        throw new AuraHandledException('[ユーザーフレンドリーなメッセージ]');
    } catch (Exception e) {
        throw new AuraHandledException('予期しないエラーが発生しました。管理者に連絡してください。');
    }
}
```

**LWC**:
```javascript
// トースト通知でフィードバック
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// 成功時
this.dispatchEvent(new ShowToastEvent({
    title: '成功', message: '[成功メッセージ]', variant: 'success'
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
public with sharing class [ClassName] { }

// without sharing は理由をコメントに記載
// [理由の説明]
public without sharing class [ClassName] { }
```

### FLS/CRUDチェック
```java
// SOQL: WITH SECURITY_ENFORCED
[SELECT ... FROM ... WHERE ... WITH SECURITY_ENFORCED]

// または: stripInaccessible
SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, records);
```

### SOQLインジェクション防止
```java
// バインド変数を使用
String filter = '%' + String.escapeSingleQuotes(userInput) + '%';
List<SObject> results = [SELECT Id FROM [Object] WHERE [Field] LIKE :filter];
```

## ガバナ制限対応

### SOQLクエリ
```java
// ✅ ループ外で一括取得 → Map化
Map<Id, [Type]> [mapName] = new Map<Id, [Type]>();
for ([Type] record : [SOQL]) {
    [mapName].put(record.Id, record);
}

// ❌ ループ内SOQL禁止
```

### DML操作
```java
// ✅ リストに貯めて一括DML
List<[SObjectType]> recordsToInsert = new List<[SObjectType]>();
// ... リストに追加 ...
if (!recordsToInsert.isEmpty()) {
    insert recordsToInsert;
}

// ❌ ループ内DML禁止
```

## Git運用ルール

### ブランチ戦略

```
main (本番環境)
└── develop (開発環境)
    ├── feature/[機能名]
    ├── fix/[修正内容]
    └── release/[バージョン]
```

### コミットメッセージ規約

```
<type>(<scope>): <subject>

<body>

<footer>
```

**Type**: feat / fix / docs / style / refactor / test / chore
**Scope**: apex / lwc / flow / object / permission / layout

**例**:
```
feat(lwc): [コンポーネント名]を追加

[変更内容の説明]

Closes #[Issue番号]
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
private class [TargetClass]Test {

    @TestSetup
    static void setup() {
        // テストデータ作成
    }

    // テスト命名: メソッド名_条件_期待結果
    @IsTest
    static void [methodName]_[condition]_[expectedResult]() {
        // Given: テストデータ準備

        // When
        Test.startTest();
        [テスト対象のメソッド呼び出し]
        Test.stopTest();

        // Then
        Assert.areEqual([expected], [actual], '[エラーメッセージ]');
    }
}
```

**テスト種別**:
- [ ] 正常系テスト
- [ ] 異常系テスト
- [ ] 境界値テスト
- [ ] バルクテスト（200件以上）
- [ ] セキュリティテスト（System.runAs）

### LWC Jestテスト

```javascript
import { createElement } from 'lwc';
import [ComponentName] from 'c/[componentName]';

describe('c-[component-name]', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
    });

    it('[テスト内容の説明]', async () => {
        // Given / When / Then
    });
});
```

## コードレビュー基準

### Salesforce固有のレビューポイント

**ガバナ制限**:
- [ ] SOQLがループ外で実行されているか
- [ ] DMLが一括実行されているか

**セキュリティ**:
- [ ] with sharing が適切か
- [ ] FLS/CRUDチェックが実装されているか
- [ ] SOQLインジェクション対策がされているか

**設計**:
- [ ] 宣言的カスタマイズが優先されているか
- [ ] コントローラー/サービスの責務分離が適切か

**テスト**:
- [ ] カバレッジ85%以上
- [ ] バルクテストが含まれているか

### レビューコメントの優先度
- `[必須]`: 修正必須（ガバナ制限違反、セキュリティ問題）
- `[推奨]`: 修正推奨（パフォーマンス、可読性）
- `[提案]`: 検討してほしい
- `[質問]`: 理解のための質問

## デプロイメントプロセス

### デプロイフロー

```
開発 (Developer Sandbox)
  → テスト (Partial Copy Sandbox)
    → UAT (Full Copy Sandbox)※必要に応じて
      → 本番 (Production)
```

### デプロイコマンド

```bash
# Sandboxへのデプロイ
sf project deploy start --source-dir force-app --target-org [alias] --test-level RunLocalTests

# 本番へのデプロイ
sf project deploy start --source-dir force-app --target-org production --test-level RunLocalTests
```

### デプロイ前チェックリスト
- [ ] Apexテスト全件パス
- [ ] カバレッジ75%以上（目標85%）
- [ ] Sandbox環境で動作確認完了
- [ ] PRレビュー承認済み
- [ ] カスタムメタデータの設定値確認
- [ ] 権限セットの割り当て手順確認

## 開発環境セットアップ

### 必要なツール

| ツール | 用途 | インストール方法 |
|--------|------|-----------------|
| Salesforce CLI (sf) | デプロイ・リトリーブ | `npm install -g @salesforce/cli` |
| VS Code | 開発IDE | https://code.visualstudio.com/ |
| Salesforce Extension Pack | VS Code拡張 | VS Code Marketplaceからインストール |
| Node.js (v20+) | LWC Jestテスト | https://nodejs.org/ |
| Git | ソース管理 | https://git-scm.com/ |

### セットアップ手順

```bash
# 1. リポジトリのクローン
git clone [URL]
cd [project-name]

# 2. 依存関係のインストール（LWC Jestテスト用）
npm install

# 3. Salesforce組織の認証
sf org login web --alias dev --set-default

# 4. ソースのプル（既存環境からの取得）
sf project retrieve start --source-dir force-app

# 5. ソースのデプロイ（開発環境への反映）
sf project deploy start --source-dir force-app
```
