# MVP実装設計 (FormBridge)

## アーキテクチャ概要

```
┌─────────────────────────────────────┐
│   LWC（UIレイヤー）                   │
│   共通: formTabContainer, formSection,│
│         formField, childRecordList,  │
│         childRecordEditModal,        │
│         checkboxRadioGroup           │
│   帳票: applicationList,             │
│         applicationEntry             │
├─────────────────────────────────────┤
│   Apex Controller                    │
│   ApplicationController (with sharing)│
├─────────────────────────────────────┤
│   Wrapper / SaveRequest              │
│   ApplicationWrapper,                │
│   ApplicationDetailWrapper,          │
│   RouteWrapper, OfficeWrapper,       │
│   GarageWrapper, VehicleWrapper,     │
│   ApplicationSaveRequest             │
├─────────────────────────────────────┤
│   SOQL / DML                         │
│   リレーションクエリ（親+子 1回）     │
│   車庫別クエリ（孫 1回）              │
│   バルクDML（upsert/delete）          │
├─────────────────────────────────────┤
│   Salesforce Database                │
│   Application__c → Route__c          │
│                  → Office__c → Garage__c│
│                  → Vehicle__c        │
└─────────────────────────────────────┘
```

## Apexクラス設計

### ApplicationController

```java
public with sharing class ApplicationController {
    @AuraEnabled(cacheable=true)
    public static List<ApplicationWrapper> getApplications(String statusFilter)
    // → Q-1: 申請書一覧取得

    @AuraEnabled(cacheable=true)
    public static ApplicationDetailWrapper getApplicationDetail(Id applicationId)
    // → Q-2: 親+子リレーションクエリ + 車庫別クエリ
    // → Wrapper変換（Garage__cはMap<Id, List>でOfficeに紐付け）

    @AuraEnabled
    public static Id saveApplication(String requestJson)
    // → JSON.deserialize → ApplicationSaveRequest
    // → 親upsert → 削除処理 → 子upsert（Route, Office, Vehicle） → 孫upsert（Garage）

    @AuraEnabled
    public static void deleteApplication(Id applicationId)
    // → 子レコード削除 → 親レコード削除
}
```

### Wrapper/SaveRequestクラス（各独立ファイル）

- **ApplicationWrapper**: 一覧表示用（id, name, applicantName, applicationDate, status, transportBureau）
- **ApplicationDetailWrapper**: 詳細表示用（全親項目 + routes[], offices[](garages[]含む), vehicles[]）
- **RouteWrapper**: 路線（id, routeNumber, origin, destination, distance, roadManager, sortOrder）
- **OfficeWrapper**: 営業所（id, name, address, phone, fax, ownership, sameAsMainOffice, sortOrder, garages[]）
- **GarageWrapper**: 車庫（id, address, sameAsOffice, capacity, distanceFromOffice, adjacentToOffice, ownership, coverType, sortOrder）
- **VehicleWrapper**: 車両（id, registrationNumber, chassisNumber, carModel, modelYear, passengerCapacity, length, width, height, weight, ownershipType, sortOrder）
- **ApplicationSaveRequest**: 保存リクエスト（全親項目 + RouteRequest[], OfficeRequest[](GarageRequest[]含む), VehicleRequest[] + deletedXxxIds[]）

## LWCコンポーネント設計

### 共通コンポーネント

#### formTabContainer
- プロパティ: tabs[{label, name, iconName, status}], activeTabName
- イベント: tabchange({tabName})
- ステータスアイコン: incomplete(グレー), error(赤), complete(緑)

#### formSection
- プロパティ: title, collapsible, isExpanded
- lightning-cardベースのカードレイアウト

#### formField
- プロパティ: label, required, errorMessage, helpText
- slotで入力コンポーネントを受け取る

#### childRecordList
- プロパティ: title, columns[], records[], addLabel, maxRecords
- イベント: add, edit({key}), remove({key}), reorder({records})
- テーブル表示 + 追加/編集/削除ボタン

#### childRecordEditModal
- プロパティ: title, isOpen, size
- イベント: close, save
- slotベースのモーダル

#### checkboxRadioGroup
- プロパティ: label, options[], value, required
- イベント: change({value})
- lightning-radio-groupのラッパー

### 帳票固有コンポーネント

#### applicationList
- imperative: getApplications(statusFilter)
- NavigationMixinで画面遷移

#### applicationEntry
- api: applicationId
- タブ管理: activeTab, tabStatuses
- 子レコード管理: routes[], offices[], vehicles[] (key付き)
- 削除ID管理: deletedRouteIds[], deletedOfficeIds[], deletedVehicleIds[], deletedGarageIds[]
- imperative: getApplicationDetail, saveApplication

## SOQLクエリ設計

### Q-1: 一覧取得
```sql
SELECT Id, Name, ApplicantName__c, ApplicationDate__c, Status__c, TransportBureau__c
FROM Application__c
WHERE Status__c = :statusFilter  -- 空の場合はWHERE句なし
ORDER BY ApplicationDate__c DESC
LIMIT 200
```

### Q-2: 詳細取得（親+子）
```sql
SELECT Id, Name, ApplicationDate__c, TransportBureau__c, Status__c,
       [全Application__c項目],
       (SELECT [全Route__c項目] FROM Routes__r ORDER BY SortOrder__c),
       (SELECT [全Office__c項目] FROM Offices__r ORDER BY SortOrder__c),
       (SELECT [全Vehicle__c項目] FROM Vehicles__r ORDER BY SortOrder__c)
FROM Application__c
WHERE Id = :applicationId
```

### Q-3: 車庫取得（孫）
```sql
SELECT Id, Office__c, [全Garage__c項目]
FROM Garage__c
WHERE Office__c IN :officeIds
ORDER BY Office__c, SortOrder__c
```

## DML設計（保存処理）

1. **親 upsert**: Application__c 1件
2. **削除処理**: deletedRouteIds, deletedOfficeIds, deletedGarageIds, deletedVehicleIds（空でないもののみ）
3. **子 upsert**: Route__c[], Office__c[], Vehicle__c[]（リスト一括）
4. **孫 upsert**: Garage__c[]（Office__cのId取得後）

DML回数: 最大 1(upsert親) + 4(delete) + 3(upsert子) + 1(upsert孫) = 9回

## エラーハンドリング

### Apex側
- try-catch → AuraHandledException
- DmlException: 「保存に失敗しました: {詳細}」
- JSONException: 「リクエストデータが不正です」
- Exception: 「予期しないエラーが発生しました」

### LWC側
- データ取得エラー: トースト通知(error)
- バリデーションエラー: タブアイコン + 項目インラインエラー
- 保存エラー: トースト通知(error)
- 成功: トースト通知(success)「保存しました」

## セキュリティ

- ApplicationController: with sharing
- FLS/CRUD: @AuraEnabled + Lightning Lockerで自動適用
- OWD: Application__c = Private
- 権限セット: FormBridge_User（CRUD全オブジェクト）, FormBridge_Manager（全件参照）

## テスト戦略

### Apexテスト (ApplicationControllerTest)
- @TestSetup: 申請書+全子レコードのテストデータ作成
- 正常系: getApplications(全件/フィルタ/0件), getApplicationDetail(子あり/なし)
- 正常系: saveApplication(新規/更新/子追加/子削除/孫保存)
- 異常系: saveApplication(バリデーションエラー)
- 正常系: deleteApplication(子レコードごと)
- カバレッジ目標: 85%以上

### LWC Jestテスト
- applicationList: 一覧表示、フィルタ、ナビゲーション
- applicationEntry: 空フォーム、データ展開、タブ切替、子レコード追加、バリデーション、保存
