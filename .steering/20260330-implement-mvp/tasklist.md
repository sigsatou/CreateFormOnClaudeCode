# MVP実装タスクリスト (FormBridge)

## フェーズ1: メタデータ・データ基盤

### カスタムオブジェクト定義
- [x] Application__c オブジェクト定義（object-meta.xml + 自動採番Name）
- [x] Application__c 項目定義（25項目: ApplicationDate__c, TransportBureau__c, Status__c, ApplicantPostalCode__c, ApplicantAddress__c, ApplicantName__c, ApplicantFurigana__c, RepresentativeName__c, RepresentativeFurigana__c, ContactName__c, ContactFurigana__c, ContactDepartment__c, ContactPhone__c, ContactFax__c, ContactEmail__c, MainOfficeName__c, MainOfficeAddress__c, MainOfficePhone__c, MainOfficeOwnership__c, MainOfficeSameAsApplicant__c, PersonalLiabilityType__c, PersonalLiabilityAmount__c, PropertyLiabilityType__c, PropertyLiabilityAmount__c, TransportTermsType__c）
- [x] Route__c オブジェクト+項目定義（Application__c, RouteNumber__c, Origin__c, Destination__c, Distance__c, RoadManager__c, SortOrder__c）
- [x] Office__c オブジェクト+項目定義（Application__c, Address__c, Phone__c, Fax__c, Ownership__c, SameAsMainOffice__c, SortOrder__c）
- [x] Garage__c オブジェクト+項目定義（Office__c, Address__c, SameAsOffice__c, Capacity__c, DistanceFromOffice__c, AdjacentToOffice__c, Ownership__c, CoverType__c, SortOrder__c）
- [x] Vehicle__c オブジェクト+項目定義（Application__c, RegistrationNumber__c, ChassisNumber__c, CarModel__c, ModelYear__c, PassengerCapacity__c, Length__c, Width__c, Height__c, Weight__c, OwnershipType__c, SortOrder__c）

### デプロイ検証
- [x] フェーズ1 Dry Runデプロイ検証（sf project deploy start --dry-run）

## フェーズ2: Apexバックエンド実装

### Wrapper/SaveRequestクラス
- [x] ApplicationWrapper.cls（一覧用DTO: id, name, applicantName, applicationDate, status, transportBureau）
- [x] RouteWrapper.cls（路線DTO）
- [x] OfficeWrapper.cls（営業所DTO: garages[]含む）
- [x] GarageWrapper.cls（車庫DTO）
- [x] VehicleWrapper.cls（車両DTO）
- [x] ApplicationDetailWrapper.cls（詳細DTO: 全親項目 + routes[], offices[], vehicles[]）
- [x] ApplicationSaveRequest.cls（保存リクエスト: 全親項目 + RouteRequest, OfficeRequest(GarageRequest含む), VehicleRequest + deletedXxxIds）

### Controllerクラス
- [x] ApplicationController.cls: getApplications（一覧取得、ステータスフィルタ）
- [x] ApplicationController.cls: getApplicationDetail（詳細取得、リレーションクエリ+車庫別クエリ+Map変換）
- [x] ApplicationController.cls: saveApplication（JSON→デシリアライズ→親upsert→削除→子upsert→孫upsert）
- [x] ApplicationController.cls: deleteApplication（子レコード削除→親レコード削除）

## フェーズ3: Apexテスト実装

- [x] ApplicationControllerTest.cls: @TestSetup（申請書+全子レコードのテストデータ）
- [x] ApplicationControllerTest.cls: testGetApplications_all（フィルタなし全件取得）
- [x] ApplicationControllerTest.cls: testGetApplications_withFilter（ステータスフィルタ）
- [x] ApplicationControllerTest.cls: testGetApplications_empty（0件）
- [x] ApplicationControllerTest.cls: testGetApplicationDetail（親+全子レコード）
- [x] ApplicationControllerTest.cls: testGetApplicationDetail_noChildren（子レコードなし）
- [x] ApplicationControllerTest.cls: testSaveApplication_new（新規作成）
- [x] ApplicationControllerTest.cls: testSaveApplication_update（既存更新）
- [x] ApplicationControllerTest.cls: testSaveApplication_addChildren（子レコード追加）
- [x] ApplicationControllerTest.cls: testSaveApplication_removeChildren（子レコード削除）
- [x] ApplicationControllerTest.cls: testSaveApplication_nestedGarages（営業所+車庫）
- [x] ApplicationControllerTest.cls: testSaveApplication_validationError（バリデーションエラー）
- [x] ApplicationControllerTest.cls: testDeleteApplication（削除）
- [x] ApplicationControllerTest.cls: testDeleteApplication_withChildren（子レコードごと削除）
- [x] フェーズ2-3 Dry Runデプロイ検証

## フェーズ4: LWC共通コンポーネント実装

- [x] formTabContainer（タブコンテナ: tabs, activeTabName, tabchangeイベント, ステータスアイコン）
- [x] formSection（セクション: title, collapsible, isExpanded, lightning-cardベース）
- [x] formField（フィールド: label, required, errorMessage, helpText, slot）
- [x] childRecordList（子レコード一覧: columns, records, add/edit/remove/reorderイベント）
- [x] childRecordEditModal（編集モーダル: title, isOpen, size, close/saveイベント, slot）
- [x] checkboxRadioGroup（排他選択: label, options, value, required, changeイベント）

## フェーズ5: LWC帳票固有コンポーネント実装

- [x] applicationList（申請書一覧: getApplications呼び出し、ステータスフィルタ、NavigationMixin、新規・編集遷移）
- [x] applicationEntry: 基本構造（タブ構成、ローディング状態、保存/キャンセルボタン）
- [x] applicationEntry: 申請者情報タブ（申請基本情報セクション、申請者情報セクション、連絡担当者セクション）
- [x] applicationEntry: 路線情報タブ（childRecordList+childRecordEditModal、路線CRUD、key管理）
- [x] applicationEntry: 事務所・営業所タブ（主たる事務所フォーム、営業所一覧+アコーディオン車庫展開）
- [x] applicationEntry: 車両タブ（childRecordList+childRecordEditModal、車両CRUD、key管理）
- [x] applicationEntry: 賠償タブ（対人/対物の種別選択+金額入力）
- [x] applicationEntry: その他タブ（運送約款の種別選択）
- [x] applicationEntry: データ読み込み（getApplicationDetail→フォーム展開、Wrapper→内部状態変換）
- [x] applicationEntry: 保存処理（validateForm→buildSaveRequest→saveApplication→リロード）
- [x] applicationEntry: バリデーション（全タブ必須チェック、形式チェック、タブステータス更新）

## フェーズ6: 配置・権限設定

- [x] FormBridge_User.permissionset-meta.xml（全5オブジェクトCRUD + 全項目FLS）
- [x] FormBridge_Manager.permissionset-meta.xml（全5オブジェクト参照 + 全項目FLS参照）
- [x] Application__c タブ定義（tab-meta.xml）
- [x] 申請書一覧Flexipage（applicationListを配置）
- [x] 申請書入力Flexipage（applicationEntryを配置、recordIdパラメータ対応）

## フェーズ7: 品質チェック

- [x] LWC Jestテスト: applicationList.test.js
- [x] LWC Jestテスト: applicationEntry.test.js
- [x] ESLintチェック実行
- [x] Dry Runデプロイ検証（全メタデータ）

## フェーズ8: Orgデプロイ・検証

- [x] 本番デプロイ（sf project deploy start --test-level RunLocalTests）
- [x] Apexテスト実行+カバレッジ確認（ApplicationController 92%）
- [x] 権限セット割り当て（FormBridge_User）
- [x] 動作確認依頼

## フェーズ9: ドキュメント更新

- [x] setup-guide.md 作成（Salesforce画面設定手順）
- [x] 永続ドキュメント更新（設計差分の反映）
- [x] tasklist.md 振り返り記載

---

## 振り返り

### 実装完了日
2026-03-30

### 実装結果サマリー
- **Apexクラス**: 8件（ApplicationController + 7 Wrapper/SaveRequest）
- **Apexテストクラス**: 1件（14テストメソッド、カバレッジ92%）
- **LWCコンポーネント**: 8件（共通6 + 帳票固有2）
- **カスタムオブジェクト**: 5件（Application__c, Route__c, Office__c, Garage__c, Vehicle__c）
- **権限セット**: 2件（FormBridge_User, FormBridge_Manager）
- **Flexipage**: 2件（申請書一覧, 申請書入力）
- **タブ**: 1件（Application__c）

### 計画と実績の差分
- 計画通り9フェーズで完了
- フェーズ8のOrgデプロイで7テスト失敗 → 2つの原因を特定・修正
- 全体の作業はほぼ計画通りに進行

### Salesforce固有の学び

#### 必須項目とCheckbox型のDML
- **Checkbox型フィールドにnullは設定不可**: JSON deserializeでBoolean値がnullになる場合、`== true` パターンで false にデフォルト変換する必要がある
- **必須項目のFLS**: permission setのfieldPermissionsに必須項目(required=true)を含めるとデプロイエラー。必須項目は自動的にアクセス可能

#### AuraHandledException
- **constructor messageは不可視**: `new AuraHandledException(msg)` のmsgはテスト時に `getMessage()` で取得不可。`setMessage()` を別途呼ぶ必要がある

#### LWC HTML制約
- **属性値にternary不可**: `icon-name={cond ? 'a' : 'b'}` は LWC1058 エラー。`lwc:if`/`lwc:else` でテンプレート分岐する

#### FlexiPage メタデータ
- **テンプレート名**: `flexipage:defaultAppFullWidthTemplate` は存在しない。`flexipage:defaultAppHomeTemplate` を使用
- **identifier必須**: componentInstanceには `<identifier>` 要素が必須

#### デプロイ戦略
- 既存メタデータにエラーがある場合、`--source-dir` で対象を限定してデプロイ可能
- `RunLocalTests` は全ローカルテストを実行するため、既存テスト失敗があると全体がFailedになる

### 次回への改善提案
1. テストデータ作成時は、Org上の全必須項目を事前に確認する（field-meta.xmlのrequired設定だけでなく、Org側のバリデーションルールも確認）
2. Boolean型フィールドは常にnull-safe変換（`== true`）を適用する
3. AuraHandledExceptionは最初から`setMessage()`パターンで実装する
4. デプロイ前にDry Runで既存メタデータとの競合を確認する
