# 機能設計書 (Functional Design Document)

## システム構成図

```mermaid
graph TB
    User[ユーザー]

    subgraph LWC[LWCコンポーネント]
        AppList[applicationList<br/>申請書一覧]
        AppEntry[applicationEntry<br/>申請書入力フォーム]

        subgraph Shared[共通コンポーネント]
            TabContainer[formTabContainer<br/>タブコンテナ]
            Section[formSection<br/>セクション]
            Field[formField<br/>フィールド]
            ChildList[childRecordList<br/>子レコード一覧]
            EditModal[childRecordEditModal<br/>編集モーダル]
            CBGroup[checkboxRadioGroup<br/>排他選択]
        end
    end

    Apex[ApplicationController]
    SOQL[SOQL/DML]
    DB[(Salesforce DB)]

    User --> AppList
    User --> AppEntry
    AppEntry --> TabContainer
    AppEntry --> ChildList
    TabContainer --> Section
    Section --> Field
    Section --> CBGroup
    ChildList --> EditModal
    AppList --> Apex
    AppEntry --> Apex
    Apex --> SOQL
    SOQL --> DB
```

## 技術スタック

| 分類 | 技術 | 選定理由 |
|------|------|----------|
| プラットフォーム | Salesforce (Enterprise Edition) | 既存環境 |
| APIバージョン | 66.0 | プロジェクト標準 |
| UI | LWC (Lightning Web Components) | 複雑なフォームUI。標準UIでは実現不可 |
| ビジネスロジック | Apex | 親子孫レコードの一括保存、バリデーション |
| 自動化 | なし | MVP範囲ではフロー不要 |
| 設定管理 | なし | MVP範囲では設定可変パラメータなし |

## データモデル詳細設計

### カスタムオブジェクト

#### 申請書 (`Application__c`)

**説明**: 許可申請書の親レコード。申請者情報、主たる事務所、損害賠償、運送約款を直接保持する。

**項目定義**:

| 項目名 | API名 | データ型 | 必須 | デフォルト値 | 説明 |
|--------|--------|----------|------|------------|------|
| 申請書名 | Name | 自動採番 | ○ | APP-{00000} | |
| 申請年月日 | ApplicationDate__c | 日付 | ○ | TODAY() | |
| 宛先運輸局 | TransportBureau__c | テキスト(100) | ○ | | 例: 北海道運輸局長 |
| ステータス | Status__c | 選択リスト | ○ | 作成中 | 作成中/申請中/承認済み |
| 申請者郵便番号 | ApplicantPostalCode__c | テキスト(8) | ○ | | ハイフン付き |
| 申請者住所 | ApplicantAddress__c | テキスト(255) | ○ | | |
| 申請者名称 | ApplicantName__c | テキスト(255) | ○ | | |
| 申請者フリガナ | ApplicantFurigana__c | テキスト(255) | ○ | | |
| 代表者名 | RepresentativeName__c | テキスト(100) | ○ | | |
| 代表者フリガナ | RepresentativeFurigana__c | テキスト(100) | ○ | | |
| 担当者氏名 | ContactName__c | テキスト(100) | ○ | | |
| 担当者フリガナ | ContactFurigana__c | テキスト(100) | × | | |
| 担当者所属 | ContactDepartment__c | テキスト(100) | × | | |
| 担当者TEL | ContactPhone__c | 電話 | ○ | | |
| 担当者FAX | ContactFax__c | テキスト(20) | × | | |
| 担当者Eメール | ContactEmail__c | メール | × | | |
| 事務所名称 | MainOfficeName__c | テキスト(255) | ○ | | |
| 事務所位置 | MainOfficeAddress__c | テキスト(255) | ○ | | |
| 事務所TEL | MainOfficePhone__c | 電話 | ○ | | |
| 事務所所有区分 | MainOfficeOwnership__c | 選択リスト | ○ | | 所有/借入 |
| 事務所住所同一 | MainOfficeSameAsApplicant__c | チェックボックス | × | false | |
| 対人賠償種別 | PersonalLiabilityType__c | 選択リスト | ○ | | 無制限/金額指定 |
| 対人賠償金額 | PersonalLiabilityAmount__c | 数値(18,0) | × | | 万円単位 |
| 対物賠償種別 | PropertyLiabilityType__c | 選択リスト | ○ | | 無制限/金額指定 |
| 対物賠償金額 | PropertyLiabilityAmount__c | 数値(18,0) | × | | 万円単位 |
| 運送約款種別 | TransportTermsType__c | 選択リスト | ○ | | 標準適用/別途申請 |

#### 路線 (`Route__c`)

**説明**: 申請書に紐づく路線情報。

**項目定義**:

| 項目名 | API名 | データ型 | 必須 | デフォルト値 | 説明 |
|--------|--------|----------|------|------------|------|
| 路線名 | Name | テキスト(80) | ○ | | 自動設定: 路線{番号} |
| 申請書 | Application__c | ルックアップ(Application__c) | ○ | | |
| 路線番号 | RouteNumber__c | 数値(3,0) | ○ | | |
| 起点 | Origin__c | テキスト(255) | ○ | | 地名地番 |
| 終点 | Destination__c | テキスト(255) | ○ | | 地名地番 |
| キロ程 | Distance__c | 数値(7,2) | ○ | | km |
| 道路管理者 | RoadManager__c | テキスト(255) | × | | |
| 表示順 | SortOrder__c | 数値(3,0) | ○ | | |

#### 営業所 (`Office__c`)

**説明**: 申請書に紐づく営業所情報。

**項目定義**:

| 項目名 | API名 | データ型 | 必須 | デフォルト値 | 説明 |
|--------|--------|----------|------|------------|------|
| 営業所名 | Name | テキスト(80) | ○ | | |
| 申請書 | Application__c | ルックアップ(Application__c) | ○ | | |
| 位置 | Address__c | テキスト(255) | ○ | | |
| TEL | Phone__c | 電話 | ○ | | |
| FAX | Fax__c | テキスト(20) | × | | |
| 所有区分 | Ownership__c | 選択リスト | ○ | | 所有/借入 |
| 主たる事務所と同一 | SameAsMainOffice__c | チェックボックス | × | false | |
| 表示順 | SortOrder__c | 数値(3,0) | ○ | | |

#### 車庫 (`Garage__c`)

**説明**: 営業所に紐づく車庫情報。

**項目定義**:

| 項目名 | API名 | データ型 | 必須 | デフォルト値 | 説明 |
|--------|--------|----------|------|------------|------|
| 車庫名 | Name | テキスト(80) | ○ | | 自動設定: 車庫{番号} |
| 営業所 | Office__c | ルックアップ(Office__c) | ○ | | |
| 位置 | Address__c | テキスト(255) | ○ | | |
| 営業所と同一 | SameAsOffice__c | チェックボックス | × | false | |
| 収容能力 | Capacity__c | 数値(10,2) | ○ | | ㎡ |
| 営業所との距離 | DistanceFromOffice__c | 数値(7,2) | × | | m。併設時null |
| 営業所併設 | AdjacentToOffice__c | チェックボックス | × | false | |
| 所有区分 | Ownership__c | 選択リスト | ○ | | 所有/借入 |
| 屋根区分 | CoverType__c | 選択リスト | ○ | | 有蓋/無蓋 |
| 表示順 | SortOrder__c | 数値(3,0) | ○ | | |

#### 車両 (`Vehicle__c`)

**説明**: 申請書に紐づく車両明細。

**項目定義**:

| 項目名 | API名 | データ型 | 必須 | デフォルト値 | 説明 |
|--------|--------|----------|------|------------|------|
| 車両名 | Name | テキスト(80) | ○ | | 登録番号または車台番号 |
| 申請書 | Application__c | ルックアップ(Application__c) | ○ | | |
| 自動車登録番号 | RegistrationNumber__c | テキスト(50) | × | | いずれか必須 |
| 車台番号 | ChassisNumber__c | テキスト(50) | × | | いずれか必須 |
| 車名 | CarModel__c | テキスト(100) | ○ | | |
| 年式 | ModelYear__c | テキスト(10) | ○ | | |
| 乗車定員 | PassengerCapacity__c | 数値(4,0) | ○ | | |
| 長さ | Length__c | 数値(7,1) | ○ | | cm |
| 幅 | Width__c | 数値(7,1) | ○ | | cm |
| 高さ | Height__c | 数値(7,1) | ○ | | cm |
| 車両重量 | Weight__c | 数値(8,0) | ○ | | kg |
| 保有形態 | OwnershipType__c | 選択リスト | ○ | | 所有/購入/リース |
| 表示順 | SortOrder__c | 数値(3,0) | ○ | | |

### ER図

```mermaid
erDiagram
    Application__c ||--o{ Route__c : "路線"
    Application__c ||--o{ Office__c : "営業所"
    Application__c ||--o{ Vehicle__c : "車両"
    Office__c ||--o{ Garage__c : "車庫"

    Application__c {
        autonumber Name
        date ApplicationDate__c
        text TransportBureau__c
        picklist Status__c
        text ApplicantName__c
        text ApplicantAddress__c
        text RepresentativeName__c
        text ContactName__c
        phone ContactPhone__c
        text MainOfficeName__c
        picklist PersonalLiabilityType__c
        picklist TransportTermsType__c
    }
    Route__c {
        text Name
        reference Application__c FK
        number RouteNumber__c
        text Origin__c
        text Destination__c
        number Distance__c
        number SortOrder__c
    }
    Office__c {
        text Name
        reference Application__c FK
        text Address__c
        phone Phone__c
        picklist Ownership__c
        number SortOrder__c
    }
    Garage__c {
        text Name
        reference Office__c FK
        text Address__c
        number Capacity__c
        number DistanceFromOffice__c
        picklist Ownership__c
        picklist CoverType__c
        number SortOrder__c
    }
    Vehicle__c {
        text Name
        reference Application__c FK
        text RegistrationNumber__c
        text ChassisNumber__c
        text CarModel__c
        number PassengerCapacity__c
        picklist OwnershipType__c
        number SortOrder__c
    }
```

## Apexクラス設計

### ApplicationController

**責務**: 申請書の一覧取得、詳細取得、一括保存、削除を担う。LWCからの唯一のエントリポイント。

**共有モデル**: `with sharing`

```java
public with sharing class ApplicationController {

    @AuraEnabled(cacheable=true)
    public static List<ApplicationWrapper> getApplications(String statusFilter) {
        // 申請書一覧を取得（ステータスフィルタ対応）
    }

    @AuraEnabled(cacheable=true)
    public static ApplicationDetailWrapper getApplicationDetail(Id applicationId) {
        // 申請書+全子レコードを一括取得
    }

    @AuraEnabled
    public static Id saveApplication(String requestJson) {
        // JSON→ApplicationSaveRequestにデシリアライズ
        // 親→子→孫の順にupsert、削除対象を処理
    }

    @AuraEnabled
    public static void deleteApplication(Id applicationId) {
        // 申請書と全子レコードを削除
    }
}
```

**メソッド詳細**:

| メソッド名 | 引数 | 戻り値 | cacheable | 説明 |
|-----------|------|--------|-----------|------|
| getApplications | String statusFilter | List\<ApplicationWrapper\> | true | 一覧取得。statusFilterが空の場合は全件 |
| getApplicationDetail | Id applicationId | ApplicationDetailWrapper | true | 親+全子レコード取得 |
| saveApplication | String requestJson | Id | false | 一括保存。新規時は作成されたIdを返す |
| deleteApplication | Id applicationId | void | false | 申請書削除（子レコードは連鎖削除） |

### ApplicationWrapper

**説明**: 一覧画面に返す申請書サマリ情報。

```java
public class ApplicationWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public String applicantName;
    @AuraEnabled public Date applicationDate;
    @AuraEnabled public String status;
    @AuraEnabled public String transportBureau;
}
```

### ApplicationDetailWrapper

**説明**: 入力フォームに返す申請書+全子レコード。

```java
public class ApplicationDetailWrapper {
    @AuraEnabled public ApplicationWrapper header;
    @AuraEnabled public String applicantPostalCode;
    @AuraEnabled public String applicantAddress;
    @AuraEnabled public String applicantFurigana;
    @AuraEnabled public String representativeName;
    @AuraEnabled public String representativeFurigana;
    @AuraEnabled public String contactName;
    @AuraEnabled public String contactFurigana;
    @AuraEnabled public String contactDepartment;
    @AuraEnabled public String contactPhone;
    @AuraEnabled public String contactFax;
    @AuraEnabled public String contactEmail;
    @AuraEnabled public String mainOfficeName;
    @AuraEnabled public String mainOfficeAddress;
    @AuraEnabled public String mainOfficePhone;
    @AuraEnabled public String mainOfficeOwnership;
    @AuraEnabled public Boolean mainOfficeSameAsApplicant;
    @AuraEnabled public String personalLiabilityType;
    @AuraEnabled public Decimal personalLiabilityAmount;
    @AuraEnabled public String propertyLiabilityType;
    @AuraEnabled public Decimal propertyLiabilityAmount;
    @AuraEnabled public String transportTermsType;
    @AuraEnabled public List<RouteWrapper> routes;
    @AuraEnabled public List<OfficeWrapper> offices;
    @AuraEnabled public List<VehicleWrapper> vehicles;
}
```

### RouteWrapper

```java
public class RouteWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public Integer routeNumber;
    @AuraEnabled public String origin;
    @AuraEnabled public String destination;
    @AuraEnabled public Decimal distance;
    @AuraEnabled public String roadManager;
    @AuraEnabled public Integer sortOrder;
}
```

### OfficeWrapper

```java
public class OfficeWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public String address;
    @AuraEnabled public String phone;
    @AuraEnabled public String fax;
    @AuraEnabled public String ownership;
    @AuraEnabled public Boolean sameAsMainOffice;
    @AuraEnabled public Integer sortOrder;
    @AuraEnabled public List<GarageWrapper> garages;
}
```

### GarageWrapper

```java
public class GarageWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String address;
    @AuraEnabled public Boolean sameAsOffice;
    @AuraEnabled public Decimal capacity;
    @AuraEnabled public Decimal distanceFromOffice;
    @AuraEnabled public Boolean adjacentToOffice;
    @AuraEnabled public String ownership;
    @AuraEnabled public String coverType;
    @AuraEnabled public Integer sortOrder;
}
```

### VehicleWrapper

```java
public class VehicleWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String registrationNumber;
    @AuraEnabled public String chassisNumber;
    @AuraEnabled public String carModel;
    @AuraEnabled public String modelYear;
    @AuraEnabled public Integer passengerCapacity;
    @AuraEnabled public Decimal length;
    @AuraEnabled public Decimal width;
    @AuraEnabled public Decimal height;
    @AuraEnabled public Decimal weight;
    @AuraEnabled public String ownershipType;
    @AuraEnabled public Integer sortOrder;
}
```

### ApplicationSaveRequest

**説明**: LWCから送信されるJSON保存リクエスト。ネストされた内部クラスで親子孫構造を表現。

```java
public class ApplicationSaveRequest {
    @AuraEnabled public Id applicationId;
    @AuraEnabled public Date applicationDate;
    @AuraEnabled public String transportBureau;
    // 申請者情報
    @AuraEnabled public String applicantPostalCode;
    @AuraEnabled public String applicantAddress;
    @AuraEnabled public String applicantName;
    @AuraEnabled public String applicantFurigana;
    @AuraEnabled public String representativeName;
    @AuraEnabled public String representativeFurigana;
    // 連絡担当者
    @AuraEnabled public String contactName;
    @AuraEnabled public String contactFurigana;
    @AuraEnabled public String contactDepartment;
    @AuraEnabled public String contactPhone;
    @AuraEnabled public String contactFax;
    @AuraEnabled public String contactEmail;
    // 主たる事務所
    @AuraEnabled public String mainOfficeName;
    @AuraEnabled public String mainOfficeAddress;
    @AuraEnabled public String mainOfficePhone;
    @AuraEnabled public String mainOfficeOwnership;
    @AuraEnabled public Boolean mainOfficeSameAsApplicant;
    // 損害賠償
    @AuraEnabled public String personalLiabilityType;
    @AuraEnabled public Decimal personalLiabilityAmount;
    @AuraEnabled public String propertyLiabilityType;
    @AuraEnabled public Decimal propertyLiabilityAmount;
    // 運送約款
    @AuraEnabled public String transportTermsType;
    // 子レコード
    @AuraEnabled public List<RouteRequest> routes;
    @AuraEnabled public List<OfficeRequest> offices;
    @AuraEnabled public List<VehicleRequest> vehicles;
    // 削除対象ID
    @AuraEnabled public List<Id> deletedRouteIds;
    @AuraEnabled public List<Id> deletedOfficeIds;
    @AuraEnabled public List<Id> deletedVehicleIds;
    @AuraEnabled public List<Id> deletedGarageIds;

    public class RouteRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public Integer routeNumber;
        @AuraEnabled public String origin;
        @AuraEnabled public String destination;
        @AuraEnabled public Decimal distance;
        @AuraEnabled public String roadManager;
        @AuraEnabled public Integer sortOrder;
    }

    public class OfficeRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String address;
        @AuraEnabled public String phone;
        @AuraEnabled public String fax;
        @AuraEnabled public String ownership;
        @AuraEnabled public Boolean sameAsMainOffice;
        @AuraEnabled public Integer sortOrder;
        @AuraEnabled public List<GarageRequest> garages;
    }

    public class GarageRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public String address;
        @AuraEnabled public Boolean sameAsOffice;
        @AuraEnabled public Decimal capacity;
        @AuraEnabled public Decimal distanceFromOffice;
        @AuraEnabled public Boolean adjacentToOffice;
        @AuraEnabled public String ownership;
        @AuraEnabled public String coverType;
        @AuraEnabled public Integer sortOrder;
    }

    public class VehicleRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public String registrationNumber;
        @AuraEnabled public String chassisNumber;
        @AuraEnabled public String carModel;
        @AuraEnabled public String modelYear;
        @AuraEnabled public Integer passengerCapacity;
        @AuraEnabled public Decimal length;
        @AuraEnabled public Decimal width;
        @AuraEnabled public Decimal height;
        @AuraEnabled public Decimal weight;
        @AuraEnabled public String ownershipType;
        @AuraEnabled public Integer sortOrder;
    }
}
```

## LWCコンポーネント設計

### 共通コンポーネント

#### formTabContainer

**ファイル構成**:
```
formTabContainer/
├── formTabContainer.html
├── formTabContainer.js
├── formTabContainer.css
└── formTabContainer.js-meta.xml
```

**配置先**: 他のLWCから利用（isExposed=false）

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| tabs | Array | タブ定義配列 [{label, name, iconName, status}] | [] |
| activeTabName | String | アクティブタブ名 | 最初のタブ |

**イベント**:

| イベント名 | detail | 説明 |
|-----------|--------|------|
| tabchange | { tabName } | タブ切り替え時 |

**タブステータスアイコン**:

| status | アイコン | 色 | 意味 |
|--------|---------|-----|------|
| incomplete | utility:routing | グレー | 未入力 |
| error | utility:error | 赤 | バリデーションエラー |
| complete | utility:check | 緑 | 入力完了 |

#### formSection

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| title | String | セクションタイトル | |
| collapsible | Boolean | 折り畳み可能か | false |
| isExpanded | Boolean | 展開状態 | true |

**説明**: lightning-cardベースのセクションコンポーネント。タイトルバー+コンテンツエリアのカードレイアウト。

#### formField

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| label | String | 項目ラベル | |
| required | Boolean | 必須かどうか | false |
| errorMessage | String | エラーメッセージ | |
| helpText | String | ヘルプテキスト | |

**説明**: lightning-layout-item内で統一されたレイアウトを提供。必須マーク（*）の表示、エラーメッセージの配置を統一。実際の入力コンポーネント（lightning-input等）はslotで受け取る。

#### childRecordList

**ファイル構成**:
```
childRecordList/
├── childRecordList.html
├── childRecordList.js
├── childRecordList.css
└── childRecordList.js-meta.xml
```

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| title | String | セクションタイトル | |
| columns | Array | カラム定義 [{label, fieldName, type}] | [] |
| records | Array | レコード配列（key付き） | [] |
| addLabel | String | 追加ボタンラベル | '追加' |
| maxRecords | Number | 最大レコード数 | 99 |

**イベント**:

| イベント名 | detail | 説明 |
|-----------|--------|------|
| add | {} | 追加ボタン押下 |
| edit | { key } | 編集ボタン押下 |
| remove | { key } | 削除ボタン押下（確認ダイアログ後） |
| reorder | { records } | 並び替え完了 |

**画面レイアウト**:
```
┌─────────────────────────────────────────────────┐
│ [タイトル]                          [＋ 追加]    │
├──────┬────────┬────────┬──────┬──────────────────┤
│ [列1] │ [列2]  │ [列3]  │ [列4] │ アクション      │
├──────┼────────┼────────┼──────┼──────────────────┤
│ [値]  │ [値]   │ [値]   │ [値]  │ [編集] [削除]   │
│ [値]  │ [値]   │ [値]   │ [値]  │ [編集] [削除]   │
├──────┴────────┴────────┴──────┴──────────────────┤
│ レコードがありません（0件時の空状態表示）            │
└─────────────────────────────────────────────────┘
```

#### childRecordEditModal

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| title | String | モーダルタイトル | |
| isOpen | Boolean | 表示状態 | false |
| size | String | モーダルサイズ | 'medium' |

**イベント**:

| イベント名 | detail | 説明 |
|-----------|--------|------|
| close | {} | 閉じるボタン押下 |
| save | {} | 保存ボタン押下 |

**説明**: slotベースのモーダル。フォーム内容は呼び出し側がslotに配置する。

#### checkboxRadioGroup

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| label | String | ラベル | |
| options | Array | 選択肢 [{label, value}] | [] |
| value | String | 選択値 | |
| required | Boolean | 必須 | false |

**イベント**:

| イベント名 | detail | 説明 |
|-----------|--------|------|
| change | { value } | 選択変更時 |

**説明**: lightning-radio-groupのラッパー。排他選択（所有/借入等）を統一的に扱う。

### 帳票固有コンポーネント

#### applicationList

**ファイル構成**:
```
applicationList/
├── applicationList.html
├── applicationList.js
├── applicationList.css
├── applicationList.js-meta.xml
└── __tests__/
    └── applicationList.test.js
```

**配置先**: lightning__AppPage

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| statusFilter | String | ステータスフィルタ | '' (全件) |

**メソッド**:

| メソッド名 | トリガー | 説明 |
|-----------|---------|------|
| connectedCallback | ライフサイクル | 一覧データ読み込み |
| handleFilterChange | フィルタ変更 | フィルタ適用してデータ再取得 |
| handleNewClick | 新規ボタン押下 | 入力フォーム画面に遷移 |
| handleRowClick | 行クリック | 既存申請の編集画面に遷移 |

**Wire/Imperative呼び出し**:

| Apexメソッド | 呼び出し方式 | パラメータ | 説明 |
|-------------|------------|-----------|------|
| getApplications | imperative | statusFilter | フィルタ変更時に再取得するためimperative |

**画面レイアウト**:
```
┌─────────────────────────────────────────────────┐
│ 申請書一覧                          [＋ 新規作成] │
├─────────────────────────────────────────────────┤
│ ステータス: [全て ▼]                               │
├──────┬──────────┬──────────┬────────┬────────────┤
│ 番号  │ 申請者名称 │ 申請年月日 │宛先運輸局│ ステータス  │
├──────┼──────────┼──────────┼────────┼────────────┤
│APP-01│ ○○交通   │2026-03-30│北海道   │ 作成中     │
│APP-02│ △△バス   │2026-03-28│東北     │ 申請中     │
└──────┴──────────┴──────────┴────────┴────────────┘
```

**メタデータ設定**:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<LightningComponentBundle xmlns="http://soap.sforce.com/2006/04/metadata">
    <apiVersion>66.0</apiVersion>
    <isExposed>true</isExposed>
    <targets>
        <target>lightning__AppPage</target>
    </targets>
</LightningComponentBundle>
```

#### applicationEntry

**ファイル構成**:
```
applicationEntry/
├── applicationEntry.html
├── applicationEntry.js
├── applicationEntry.css
├── applicationEntry.js-meta.xml
└── __tests__/
    └── applicationEntry.test.js
```

**配置先**: lightning__AppPage

**プロパティ**:

| プロパティ名 | 型 | 説明 | デフォルト |
|-------------|-----|------|-----------|
| applicationId | String (api) | 申請書ID（編集時） | null |
| activeTab | String | アクティブタブ | 'applicant' |
| isLoading | Boolean | ローディング状態 | false |
| isSaving | Boolean | 保存中状態 | false |

**状態管理（@track）**:

| プロパティ名 | 型 | 説明 |
|-------------|-----|------|
| routes | Array | 路線一覧（key付き） |
| offices | Array | 営業所一覧（key付き、各営業所にgarages配列を保持） |
| vehicles | Array | 車両一覧（key付き） |
| deletedRouteIds | Array | 削除した路線のID |
| deletedOfficeIds | Array | 削除した営業所のID |
| deletedVehicleIds | Array | 削除した車両のID |
| deletedGarageIds | Array | 削除した車庫のID |
| tabStatuses | Object | 各タブのバリデーション状態 |

**メソッド**:

| メソッド名 | トリガー | 説明 |
|-----------|---------|------|
| connectedCallback | ライフサイクル | applicationIdがあれば詳細読み込み |
| loadDetail | connectedCallback | Apex呼び出しでデータ取得 |
| handleTabChange | formTabContainer tabchange | activeTab更新 |
| handleFieldChange | 各入力フィールド変更 | 親レコード項目値の更新 |
| handleAddRoute | childRecordList add | 路線追加（key採番） |
| handleEditRoute | childRecordList edit | 路線編集モーダル表示 |
| handleRemoveRoute | childRecordList remove | 路線削除（ID保持→deletedRouteIds） |
| handleAddOffice | 営業所追加ボタン | 営業所追加（garages: []付き） |
| handleToggleGarages | 営業所行クリック | 車庫アコーディオン展開/折り畳み |
| handleAddGarage | 車庫追加ボタン | 指定営業所に車庫追加 |
| handleAddVehicle | childRecordList add | 車両追加 |
| validateForm | 保存前 | 全タブのバリデーション実行 |
| validateTab | validateForm内 | 個別タブのバリデーション |
| buildSaveRequest | handleSave内 | 保存リクエストJSON構築 |
| handleSave | 保存ボタン押下 | バリデーション→Apex呼び出し→結果通知 |
| handleCancel | キャンセルボタン | 一覧画面に戻る |
| showToast | 各種操作後 | トースト通知表示 |

**Wire/Imperative呼び出し**:

| Apexメソッド | 呼び出し方式 | パラメータ | 説明 |
|-------------|------------|-----------|------|
| getApplicationDetail | imperative | applicationId | 初期読み込み |
| saveApplication | imperative | requestJson | 保存 |

**タブ構成**:
```
┌──────────┬──────────┬──────────┬──────┬──────┬──────────┐
│●申請者情報│●路線情報  │●事務所    │●車両  │●賠償  │●その他    │
└──────────┴──────────┴──────────┴──────┴──────┴──────────┘
 ●=ステータスアイコン（incomplete/error/complete）
```

**画面レイアウト（申請者情報タブ）**:
```
┌─────────────────────────────────────────────────┐
│ [タブバー]                                        │
├─────────────────────────────────────────────────┤
│ ■ 申請基本情報                                    │
│ ┌──────────────┬──────────────────────────────┐  │
│ │ 申請年月日 *  │ [     2026-03-30      ]     │  │
│ │ 宛先運輸局 *  │ [     北海道運輸局長   ]     │  │
│ └──────────────┴──────────────────────────────┘  │
│                                                   │
│ ■ 申請者情報                                      │
│ ┌──────────────┬──────────────────────────────┐  │
│ │ 郵便番号 *    │ [     000-0000         ]     │  │
│ │ 住所 *        │ [                      ]     │  │
│ │ フリガナ *    │ [                      ]     │  │
│ │ 名称 *        │ [                      ]     │  │
│ │ 代表者フリガナ*│ [                      ]     │  │
│ │ 代表者名 *    │ [                      ]     │  │
│ └──────────────┴──────────────────────────────┘  │
│                                                   │
│ ■ 連絡担当者                                      │
│ ┌──────────────┬──────────────────────────────┐  │
│ │ フリガナ      │ [                      ]     │  │
│ │ 氏名 *        │ [                      ]     │  │
│ │ 所属          │ [                      ]     │  │
│ │ TEL *         │ [                      ]     │  │
│ │ FAX           │ [                      ]     │  │
│ │ Eメール       │ [                      ]     │  │
│ └──────────────┴──────────────────────────────┘  │
├─────────────────────────────────────────────────┤
│                   [キャンセル]  [保存]              │
└─────────────────────────────────────────────────┘
```

**画面レイアウト（事務所・営業所タブ）**:
```
┌─────────────────────────────────────────────────┐
│ [タブバー]                                        │
├─────────────────────────────────────────────────┤
│ ■ 主たる事務所                                    │
│ ┌──────────────┬──────────────────────────────┐  │
│ │ 名称 *        │ [                      ]     │  │
│ │ ☐ 申請者住所と同じ                            │  │
│ │ 位置 *        │ [                      ]     │  │
│ │ TEL *         │ [                      ]     │  │
│ │ 所有区分 *    │ ○所有  ○借入                │  │
│ └──────────────┴──────────────────────────────┘  │
│                                                   │
│ ■ 営業所                                [＋ 追加] │
│ ┌──────┬──────────┬────────┬──────┬────────────┐ │
│ │ 名称  │ 位置      │ TEL    │所有   │アクション  │ │
│ ├──────┼──────────┼────────┼──────┼────────────┤ │
│ │▼本社  │ 札幌市... │011-... │所有   │[編集][削除]│ │
│ │ ┌────────────────────────────────────────┐   │ │
│ │ │ 車庫                        [＋ 追加]  │   │ │
│ │ │ ┌────────┬──────┬──────┬──────┬──────┐│   │ │
│ │ │ │ 位置    │収容能力│距離  │所有  │屋根 ││   │ │
│ │ │ │ 札幌... │500㎡  │併設  │所有  │有蓋 ││   │ │
│ │ │ └────────┴──────┴──────┴──────┴──────┘│   │ │
│ │ └────────────────────────────────────────┘   │ │
│ │►支社  │ 旭川市... │0166-..│借入   │[編集][削除]│ │
│ └──────┴──────────┴────────┴──────┴────────────┘ │
├─────────────────────────────────────────────────┤
│                   [キャンセル]  [保存]              │
└─────────────────────────────────────────────────┘
 ▼=展開中  ►=折り畳み中
```

## ユースケース図

### UC-1: 申請書の新規作成・保存

```mermaid
sequenceDiagram
    participant User as 入力担当者
    participant List as applicationList
    participant Entry as applicationEntry
    participant Apex as ApplicationController
    participant DB as Salesforce DB

    User->>List: 新規作成ボタンクリック
    List->>Entry: 画面遷移（applicationId=null）
    Entry->>Entry: 空フォーム表示

    User->>Entry: 各タブでデータ入力
    User->>Entry: 保存ボタンクリック

    Entry->>Entry: validateForm()
    alt バリデーションエラー
        Entry-->>User: エラータブにアイコン表示、項目にエラーメッセージ
    else バリデーションOK
        Entry->>Entry: buildSaveRequest()
        Entry->>Apex: saveApplication(requestJson)
        Apex->>Apex: JSON.deserialize → ApplicationSaveRequest
        Apex->>DB: INSERT Application__c
        DB-->>Apex: applicationId
        Apex->>DB: INSERT Route__c[] (Application__c = applicationId)
        Apex->>DB: INSERT Office__c[] (Application__c = applicationId)
        DB-->>Apex: officeIds
        Apex->>DB: INSERT Garage__c[] (Office__c = officeId)
        Apex->>DB: INSERT Vehicle__c[] (Application__c = applicationId)
        Apex-->>Entry: applicationId
        Entry-->>User: トースト「保存しました」
        Entry->>Apex: getApplicationDetail(applicationId)
        Apex-->>Entry: 最新データ
        Entry-->>User: 画面更新
    end
```

### UC-2: 既存申請書の編集・保存

```mermaid
sequenceDiagram
    participant User as 入力担当者
    participant List as applicationList
    participant Entry as applicationEntry
    participant Apex as ApplicationController
    participant DB as Salesforce DB

    User->>List: 行クリック
    List->>Entry: 画面遷移（applicationId=xxx）
    Entry->>Apex: getApplicationDetail(applicationId)
    Apex->>DB: SELECT Application__c + 子レコード
    DB-->>Apex: データ
    Apex-->>Entry: ApplicationDetailWrapper
    Entry->>Entry: フォームにデータ展開
    Entry-->>User: フォーム表示

    User->>Entry: データ編集（子レコード追加/削除含む）
    User->>Entry: 保存ボタンクリック

    Entry->>Entry: buildSaveRequest()（deletedIds含む）
    Entry->>Apex: saveApplication(requestJson)
    Apex->>DB: UPSERT Application__c
    Apex->>DB: DELETE Route__c WHERE Id IN :deletedRouteIds
    Apex->>DB: UPSERT Route__c[]
    Apex->>DB: DELETE Office__c WHERE Id IN :deletedOfficeIds
    Apex->>DB: DELETE Garage__c WHERE Id IN :deletedGarageIds
    Apex->>DB: UPSERT Office__c[]
    Apex->>DB: UPSERT Garage__c[]
    Apex->>DB: DELETE Vehicle__c WHERE Id IN :deletedVehicleIds
    Apex->>DB: UPSERT Vehicle__c[]
    Apex-->>Entry: applicationId
    Entry-->>User: トースト「保存しました」
```

## SOQLクエリ設計

### Q-1: 申請書一覧取得

```sql
SELECT Id, Name, ApplicantName__c, ApplicationDate__c,
       Status__c, TransportBureau__c
FROM Application__c
WHERE Status__c = :statusFilter  -- statusFilterが空の場合はWHERE句なし
ORDER BY ApplicationDate__c DESC
LIMIT 200
```

**ガバナ制限への考慮**:
- SOQLクエリ1回で一覧取得完了
- LIMIT 200で取得件数を制限

### Q-2: 申請書詳細+子レコード一括取得

```sql
SELECT Id, Name, ApplicationDate__c, TransportBureau__c, Status__c,
       ApplicantPostalCode__c, ApplicantAddress__c, ApplicantName__c,
       ApplicantFurigana__c, RepresentativeName__c, RepresentativeFurigana__c,
       ContactName__c, ContactFurigana__c, ContactDepartment__c,
       ContactPhone__c, ContactFax__c, ContactEmail__c,
       MainOfficeName__c, MainOfficeAddress__c, MainOfficePhone__c,
       MainOfficeOwnership__c, MainOfficeSameAsApplicant__c,
       PersonalLiabilityType__c, PersonalLiabilityAmount__c,
       PropertyLiabilityType__c, PropertyLiabilityAmount__c,
       TransportTermsType__c,
       (SELECT Id, RouteNumber__c, Origin__c, Destination__c,
               Distance__c, RoadManager__c, SortOrder__c
        FROM Routes__r ORDER BY SortOrder__c),
       (SELECT Id, Name, Address__c, Phone__c, Fax__c,
               Ownership__c, SameAsMainOffice__c, SortOrder__c
        FROM Offices__r ORDER BY SortOrder__c),
       (SELECT Id, RegistrationNumber__c, ChassisNumber__c, CarModel__c,
               ModelYear__c, PassengerCapacity__c, Length__c, Width__c,
               Height__c, Weight__c, OwnershipType__c, SortOrder__c
        FROM Vehicles__r ORDER BY SortOrder__c)
FROM Application__c
WHERE Id = :applicationId
```

```sql
-- 車庫は営業所経由で別クエリ取得（サブクエリのネストはSFDCで不可）
SELECT Id, Office__c, Name, Address__c, SameAsOffice__c, Capacity__c,
       DistanceFromOffice__c, AdjacentToOffice__c, Ownership__c,
       CoverType__c, SortOrder__c
FROM Garage__c
WHERE Office__c IN :officeIds
ORDER BY Office__c, SortOrder__c
```

**ガバナ制限への考慮**:
- 親+子レコードをリレーションクエリ1回で取得（SOQLクエリ数を節約）
- 車庫は孫レコードのためリレーションサブクエリのネストが使えず、別クエリ（計2回）
- Apex側でofficeIdをキーにMapでマッピング

## エラーハンドリング

### Apex側

| エラー種別 | 例外クラス | 処理 | LWCへの伝達 |
|-----------|-----------|------|------------|
| データ取得失敗 | QueryException | try-catchでキャッチ | AuraHandledException: 「データの取得に失敗しました」 |
| 保存失敗（DML） | DmlException | try-catchでキャッチ、ロールバック | AuraHandledException: 「保存に失敗しました: {詳細}」 |
| バリデーションエラー | カスタム検証 | ビジネスルール違反 | AuraHandledException: 「{具体的なエラー内容}」 |
| 削除失敗 | DmlException | try-catchでキャッチ | AuraHandledException: 「削除に失敗しました」 |
| 権限不足 | SecurityException | try-catchでキャッチ | AuraHandledException: 「権限が不足しています」 |

### LWC側

| エラー種別 | 表示方法 | メッセージ |
|-----------|---------|-----------|
| データ読み込みエラー | トースト通知(error) | 「データの読み込みに失敗しました」 |
| バリデーションエラー | タブアイコン+項目エラー | 該当項目にインラインエラー表示 |
| 保存エラー | トースト通知(error) | Apexからのエラーメッセージをそのまま表示 |
| 削除エラー | トースト通知(error) | 「削除に失敗しました」 |

### 成功通知

| 操作 | 表示方法 | メッセージ |
|------|---------|-----------|
| 保存成功 | トースト通知(success) | 「保存しました」 |
| 削除成功 | トースト通知(success) | 「削除しました」 |

## セキュリティ考慮事項

### Apexセキュリティ

| クラス名 | 共有モデル | 理由 |
|---------|-----------|------|
| ApplicationController | with sharing | ユーザーの共有ルールを尊重 |

### FLS/CRUD確認

- `@AuraEnabled` メソッドはLightning Lockerにより自動的にFLS/CRUDが適用される
- SOQLクエリの項目はユーザーのFLS設定に準拠
- DML操作はwith sharingによりCRUD権限をチェック

### データアクセス制御

- 入力担当者: 自分が所有者のApplication__cのみ編集可能
- 業務管理者: 全Application__cを参照可能（共有ルールで設定）
- 子レコードはApplication__c経由のアクセス制御に従う

## パフォーマンス最適化

### ガバナ制限対応

| 制限項目 | 上限 | 本設計での使用量 | 対策 |
|---------|------|----------------|------|
| SOQLクエリ数 | 100/トランザクション | 読み込み: 2回、保存: 0回 | リレーションクエリで最小化 |
| DML操作数 | 150/トランザクション | 保存: 最大10回（5upsert+5delete） | オブジェクト単位のバルクDML |
| SOQLクエリ行数 | 50,000/トランザクション | 1申請あたり数十件 | 十分余裕あり |

### その他の最適化

- **LWCキャッシュ**: getApplicationsはcacheable=trueでクライアントキャッシュ活用
- **子レコード管理**: key採番でリストの効率的な再レンダリング（nextKey++パターン）
- **遅延読み込み**: タブ切り替え時のDOM表示はif:trueではなくclass="slds-show/slds-hide"で制御し、入力データを維持

## テスト戦略

### Apexテスト

#### ApplicationControllerTest

| テストメソッド | テスト種別 | テスト内容 |
|--------------|-----------|-----------|
| testGetApplications_all | 正常系 | フィルタなしで全件取得 |
| testGetApplications_withFilter | 正常系 | ステータスフィルタで絞り込み |
| testGetApplications_empty | 正常系 | 0件の場合に空リスト返却 |
| testGetApplicationDetail | 正常系 | 親+全子レコード取得 |
| testGetApplicationDetail_noChildren | 正常系 | 子レコードなしの場合 |
| testSaveApplication_new | 正常系 | 新規作成（親+全子レコード） |
| testSaveApplication_update | 正常系 | 既存更新（項目変更） |
| testSaveApplication_addChildren | 正常系 | 子レコード追加 |
| testSaveApplication_removeChildren | 正常系 | 子レコード削除 |
| testSaveApplication_nestedGarages | 正常系 | 営業所+車庫の入れ子保存 |
| testSaveApplication_validationError | 異常系 | バリデーションエラー時の例外 |
| testDeleteApplication | 正常系 | 申請書削除 |
| testDeleteApplication_withChildren | 正常系 | 子レコードごと削除 |

**テストデータ作成方針**:
- `@TestSetup`で申請書+子レコードを作成
- テストデータはTestDataFactory的なヘルパーメソッドで生成
- 各テストメソッドは独立して実行可能

**カバレッジ目標**: 85%以上

### LWCテスト（Jest）

#### applicationList.test.js

| テストケース | テスト内容 |
|-------------|-----------|
| 一覧データが正しく表示される | Apexモックから返されたデータがテーブルに表示 |
| フィルタ変更でデータが再取得される | フィルタ変更イベントでApexが再呼び出し |
| 新規作成ボタンでナビゲーションが発火 | NavigationMixinの呼び出し確認 |
| 行クリックでナビゲーションが発火 | 正しいapplicationIdでナビゲーション |

#### applicationEntry.test.js

| テストケース | テスト内容 |
|-------------|-----------|
| 新規モードで空フォームが表示される | applicationId=nullで空フォーム |
| 編集モードでデータが表示される | Apexモックから返されたデータがフォームに展開 |
| タブ切り替えが正しく動作する | タブクリックでアクティブタブが変更 |
| 子レコード追加で行が増える | 追加ボタンで新規行が追加 |
| 保存時にバリデーションが実行される | 必須項目未入力でエラー表示 |
| 保存成功時にトーストが表示される | Apexモック成功時にsuccessトースト |
