# 設計書

## アーキテクチャ概要

{採用するアーキテクチャパターンを記述}

```
{アーキテクチャ図をテキストやMermaidで記述}

例:
LWC Component
    ↓ @wire / imperative
Apex Controller (@AuraEnabled)
    ↓
Apex Service (ビジネスロジック)
    ↓
Apex Selector (SOQL) / Domain (DML)
    ↓
SObject
```

## Apexクラス設計

### 1. {ClassName}Controller

**種別**: Controller（LWCアダプター層）
**ファイル**: `force-app/main/default/classes/{ClassName}Controller.cls`

**責務**:
- {責務1}
- {責務2}

**主要メソッド**:
```apex
@AuraEnabled(cacheable=true)
public static {ReturnType} {methodName}({parameters}) {
    // {処理概要}
}
```

### 2. {ClassName}Service

**種別**: Service（ビジネスロジック層）
**ファイル**: `force-app/main/default/classes/{ClassName}Service.cls`

**責務**:
- {責務1}
- {責務2}

**主要メソッド**:
```apex
public static {ReturnType} {methodName}({parameters}) {
    // {処理概要}
}
```

### 3. {ClassName}Selector

**種別**: Selector（データアクセス層）
**ファイル**: `force-app/main/default/classes/{ClassName}Selector.cls`

**責務**:
- {責務1: SOQLクエリの実行}

**主要メソッド**:
```apex
public static List<{SObjectType}> {methodName}({parameters}) {
    // {SOQLクエリの概要}
}
```

## LWCコンポーネント設計

### 1. {componentName}

**ファイル**: `force-app/main/default/lwc/{componentName}/`
**配置先**: {Lightning Record Page / App Page / Home Page}

**責務**:
- {責務1: UIの表示}
- {責務2: ユーザー操作の処理}

**プロパティ**:
| プロパティ名 | 型 | @api | 説明 |
|-------------|---|------|------|
| {propName} | {type} | {yes/no} | {説明} |

**Apexメソッド呼び出し**:
| メソッド | 呼び出し方法 | タイミング |
|---------|------------|-----------|
| {methodName} | @wire / imperative | {いつ呼ばれるか} |

**イベント**:
| イベント名 | 方向 | データ |
|-----------|------|--------|
| {eventName} | {発火/受信} | {detail内容} |

### 2. {childComponentName}（子コンポーネント、該当する場合）

**ファイル**: `force-app/main/default/lwc/{childComponentName}/`

**責務**:
- {責務1}

**親との連携**:
- 親 → 子: {属性バインディング}
- 子 → 親: {CustomEvent}

## オブジェクト/メタデータ設計

### カスタムオブジェクト（該当する場合）

#### {ObjectName}__c

**用途**: {説明}

| フィールドAPI名 | 表示ラベル | データ型 | 必須 | 説明 |
|---------------|----------|---------|------|------|
| {FieldName__c} | {ラベル} | {型} | {Yes/No} | {説明} |

### カスタムメタデータ（該当する場合）

#### {TypeName}__mdt

**用途**: {アプリケーション設定値の管理}

| フィールドAPI名 | 表示ラベル | データ型 | 説明 |
|---------------|----------|---------|------|
| {FieldName__c} | {ラベル} | {型} | {説明} |

### 標準オブジェクトへのカスタムフィールド追加（該当する場合）

| オブジェクト | フィールドAPI名 | 表示ラベル | データ型 | 説明 |
|------------|---------------|----------|---------|------|
| {Object} | {FieldName__c} | {ラベル} | {型} | {説明} |

## データフロー

### {ユースケース名}
```
1. ユーザーが{LWCコンポーネント名}で{操作}
2. LWCが{Controller名}.{メソッド名}()を呼び出し
3. Controllerが{Service名}.{メソッド名}()を呼び出し
4. Serviceが{Selector名}.{メソッド名}()でSOQLクエリ実行
5. 結果をLWCに返却し、UIを更新
```

## エラーハンドリング戦略

### Apex側
- `AuraHandledException`: LWCに返すユーザー向けエラー
- `try-catch`: Service層でキャッチし、Controller層でAuraHandledExceptionに変換
- DMLException、QueryException等の個別ハンドリング

### LWC側
- `@wire`エラー: `error`プロパティで検知、UIにメッセージ表示
- imperative callエラー: `.catch()`でハンドリング
- `lightning-toast`によるユーザー通知

## テスト戦略

### Apexユニットテスト

| テストクラス | テスト対象 | 主要テストケース |
|------------|----------|----------------|
| {ClassName}ControllerTest | {ClassName}Controller | {テストケース概要} |
| {ClassName}ServiceTest | {ClassName}Service | {テストケース概要} |
| {ClassName}SelectorTest | {ClassName}Selector | {テストケース概要} |

**テストデータ作成方針**:
- `@TestSetup`メソッドで共通テストデータを作成
- `Test.startTest()` / `Test.stopTest()` でガバナリミットをリセット
- バルクテスト: 200件のレコードでテスト

### LWC Jestテスト

| テストファイル | テスト対象 | 主要テストケース |
|-------------|----------|----------------|
| {componentName}.test.js | {componentName} | {テストケース概要} |

**テスト方針**:
- Apexメソッドのモック（`@salesforce/apex`）
- ユーザー操作のシミュレーション
- 条件付きレンダリングの検証

## ディレクトリ構造（追加・変更されるファイル）

```
force-app/main/default/
├── classes/
│   ├── {ClassName}Controller.cls
│   ├── {ClassName}Controller.cls-meta.xml
│   ├── {ClassName}ControllerTest.cls
│   ├── {ClassName}ControllerTest.cls-meta.xml
│   ├── {ClassName}Service.cls
│   ├── {ClassName}Service.cls-meta.xml
│   ├── {ClassName}ServiceTest.cls
│   ├── {ClassName}ServiceTest.cls-meta.xml
│   ├── {ClassName}Selector.cls
│   ├── {ClassName}Selector.cls-meta.xml
│   ├── {ClassName}SelectorTest.cls
│   └── {ClassName}SelectorTest.cls-meta.xml
├── lwc/
│   └── {componentName}/
│       ├── {componentName}.html
│       ├── {componentName}.js
│       ├── {componentName}.css
│       ├── {componentName}.js-meta.xml
│       └── __tests__/
│           └── {componentName}.test.js
├── objects/
│   └── {ObjectName}/
│       └── fields/
│           └── {FieldName__c}.field-meta.xml
└── customMetadata/
    └── {TypeName}.{RecordName}.md-meta.xml
```

## 実装の順序

1. カスタムオブジェクト/メタデータ/フィールドの作成（データ基盤）
2. Apex Selectorクラスの実装（データアクセス層）
3. Apex Serviceクラスの実装（ビジネスロジック層）
4. Apex Controllerクラスの実装（UIアダプター層）
5. Apexテストクラスの実装
6. LWCコンポーネントの実装
7. LWC Jestテストの実装
8. Lightningページへの配置・権限セット設定

## Salesforceガバナリミット考慮事項

- SOQLクエリ数: {想定クエリ数} / 100（同期）
- DML操作数: {想定DML数} / 150（同期）
- Heap Size: {考慮事項}
- バルク処理: 200件のレコードで正常動作すること

## セキュリティ考慮事項

- FLS (Field Level Security): `WITH SECURITY_ENFORCED` / `Security.stripInaccessible()`
- CRUD権限チェック: `Schema.sObjectType.{Object}.isAccessible()`
- Sharing設定: `with sharing` / `without sharing` の使い分け
- {追加のセキュリティ考慮事項}

## 将来の拡張性

{将来的な拡張を考慮した設計}
