# リポジトリ構造定義書 (Repository Structure Document)

## プロジェクト全体構造

```
project-root/
├── Salesforce/                    # Salesforce DXプロジェクト
│   ├── force-app/                         # メインソースディレクトリ
│   │   └── main/
│   │       └── default/
│   │           ├── classes/               # Apexクラス
│   │           ├── triggers/              # Apexトリガー
│   │           ├── lwc/                   # Lightning Web Components
│   │           ├── aura/                  # Auraコンポーネント
│   │           ├── objects/               # オブジェクト定義
│   │           ├── layouts/               # ページレイアウト
│   │           ├── flexipages/            # Lightningページ
│   │           ├── permissionsets/        # 権限セット
│   │           ├── applications/          # アプリケーション定義
│   │           ├── tabs/                  # カスタムタブ
│   │           ├── staticresources/       # 静的リソース
│   │           ├── contentassets/         # コンテンツアセット
│   │           ├── notificationtypes/     # 通知種別
│   │           ├── bots/                  # Einsteinボット
│   │           ├── genAiPromptTemplates/  # AIプロンプトテンプレート
│   │           ├── genAiPlannerBundles/   # AIプランナーバンドル
│   │           ├── agentDefinitions/      # エージェント定義
│   │           └── aiAuthoringBundles/    # AIオーサリングバンドル
│   ├── config/                    # Org設定
│   │   └── project-scratch-def.json
│   ├── scripts/                   # 開発補助スクリプト
│   │   ├── apex/                  # Apexスクリプト
│   │   └── soql/                  # SOQLクエリ
│   ├── manifest/                  # デプロイマニフェスト
│   │   └── package.xml
│   ├── sfdx-project.json          # SFDX設定
│   ├── package.json               # npm設定
│   ├── jest.config.js             # Jestテスト設定
│   └── eslint.config.js           # ESLint設定
├── docs/                          # プロジェクトドキュメント
│   ├── ideas/                     # アイデア・下書き
│   ├── product-requirements.md
│   ├── functional-design.md
│   ├── architecture.md
│   ├── repository-structure.md
│   ├── development-guidelines.md
│   ├── glossary.md
│   ├── setup-guide.md
│   └── user-manual.md
├── .steering/                     # ステアリングファイル（作業単位）
├── .claude/                       # Claude Code設定
└── CLAUDE.md                      # プロジェクトメモリ
```

## Salesforceメタデータ詳細

### classes/ (Apexクラス)

**役割**: サーバーサイドビジネスロジック、コントローラー、データアクセス

**配置ファイル**:
- `[ClassName].cls`: Apexクラス本体
- `[ClassName].cls-meta.xml`: メタデータ定義

**命名規則**: PascalCase + 役割サフィックス

| サフィックス | 役割 | 例 |
|------------|------|-----|
| `*Controller` | LWCコントローラー | `ApplicationController.cls` |
| `*Service` | ビジネスロジック（必要時） | `ApplicationService.cls` |
| `*Wrapper` | データ転送オブジェクト | `ApplicationWrapper.cls` |
| `*DetailWrapper` | 詳細データ転送（親+子） | `ApplicationDetailWrapper.cls` |
| `*SaveRequest` | 保存リクエスト構造 | `ApplicationSaveRequest.cls` |
| `*Test` | テストクラス | `ApplicationControllerTest.cls` |
| `*Batch` | バッチ処理 | `ApplicationExportBatch.cls` |
| `*Schedule` | スケジュール処理 | `ApplicationCleanupSchedule.cls` |

**現在のクラス構成**:
```
classes/
├── ApplicationController.cls           # 申請書コントローラー
├── ApplicationControllerTest.cls       # テスト
├── ApplicationWrapper.cls              # 一覧用Wrapper
├── ApplicationDetailWrapper.cls        # 詳細用Wrapper（親+全子）
├── RouteWrapper.cls                    # 路線Wrapper
├── OfficeWrapper.cls                   # 営業所Wrapper（garages含む）
├── GarageWrapper.cls                   # 車庫Wrapper
├── VehicleWrapper.cls                  # 車両Wrapper
├── ApplicationSaveRequest.cls          # 保存リクエスト（ネスト構造）
│
├── BidSubmissionController.cls         # 既存: 入札申請コントローラー
├── BidSubmissionControllerTest.cls
├── BidSubmissionWrapper.cls
├── BidSubmissionDetailWrapper.cls
├── BidSubmissionSaveRequest.cls
├── BidCompanyExperienceWrapper.cls
├── BidEngineerAssignmentWrapper.cls
├── BidEngineerExperienceWrapper.cls
│
├── OrderController.cls                 # 既存: 受注コントローラー
├── OrderControllerTest.cls
├── OrderWrapper.cls
├── OrderDetailWrapper.cls
├── OrderSaveRequest.cls
├── OrderItemSaveRequest.cls
├── OrderItemUpdateRequest.cls
├── OrderItemWrapper.cls
├── OrderService.cls
├── OrderServiceTest.cls
│
├── CompanyInfoController.cls           # 既存: 企業情報コントローラー
├── CompanyInfoControllerTest.cls
├── PriceService.cls                    # 既存: 価格サービス
├── PriceServiceTest.cls
├── PurchaseController.cls              # 既存: 購買コントローラー
├── PurchaseControllerTest.cls
├── ApprovalController.cls              # 既存: 承認コントローラー
├── ApprovalControllerTest.cls
├── NotificationService.cls             # 既存: 通知サービス
└── NotificationServiceTest.cls
```

### lwc/ (Lightning Web Components)

**役割**: UIコンポーネント

**配置ファイル**:
- `[componentName]/[componentName].html`: テンプレート
- `[componentName]/[componentName].js`: ロジック
- `[componentName]/[componentName].css`: スタイル（任意）
- `[componentName]/[componentName].js-meta.xml`: メタデータ
- `[componentName]/__tests__/[componentName].test.js`: Jestテスト

**命名規則**: camelCase、機能プレフィックスでグルーピング

| プレフィックス | 機能領域 | 例 |
|-------------|---------|-----|
| `application*` | 申請書入力（新規） | `applicationList`, `applicationEntry` |
| `bidSubmission*` | 入札申請（既存） | `bidSubmissionList`, `bidSubmissionEntry` |
| `order*` | 受注管理（既存） | `orderList`, `orderEntry`, `orderDetail` |
| `approval*` | 承認管理（既存） | `approvalList` |
| `purchase*` | 購買管理（既存） | `purchaseManagement` |
| `form*` | 共通フォーム部品（新規） | `formTabContainer`, `formSection`, `formField` |
| `childRecord*` | 共通子レコード部品（新規） | `childRecordList`, `childRecordEditModal` |
| `checkbox*` | 共通選択部品（新規） | `checkboxRadioGroup` |

**コンポーネント一覧**:
```
lwc/
├── applicationList/                    # 新規: 申請書一覧
│   ├── applicationList.html
│   ├── applicationList.js
│   ├── applicationList.css
│   ├── applicationList.js-meta.xml
│   └── __tests__/
│       └── applicationList.test.js
├── applicationEntry/                   # 新規: 申請書入力フォーム
│   ├── applicationEntry.html
│   ├── applicationEntry.js
│   ├── applicationEntry.css
│   ├── applicationEntry.js-meta.xml
│   └── __tests__/
│       └── applicationEntry.test.js
│
├── formTabContainer/                   # 新規: 共通タブコンテナ
│   ├── formTabContainer.html
│   ├── formTabContainer.js
│   ├── formTabContainer.css
│   └── formTabContainer.js-meta.xml
├── formSection/                        # 新規: 共通セクション
│   ├── formSection.html
│   ├── formSection.js
│   ├── formSection.css
│   └── formSection.js-meta.xml
├── formField/                          # 新規: 共通フィールド
│   ├── formField.html
│   ├── formField.js
│   └── formField.js-meta.xml
├── childRecordList/                    # 新規: 共通子レコード一覧
│   ├── childRecordList.html
│   ├── childRecordList.js
│   ├── childRecordList.css
│   └── childRecordList.js-meta.xml
├── childRecordEditModal/               # 新規: 共通編集モーダル
│   ├── childRecordEditModal.html
│   ├── childRecordEditModal.js
│   └── childRecordEditModal.js-meta.xml
├── checkboxRadioGroup/                 # 新規: 共通排他選択
│   ├── checkboxRadioGroup.html
│   ├── checkboxRadioGroup.js
│   └── checkboxRadioGroup.js-meta.xml
│
├── bidSubmissionList/                  # 既存
├── bidSubmissionEntry/                 # 既存
├── orderList/                          # 既存
├── orderEntry/                         # 既存
├── orderDetail/                        # 既存
├── approvalList/                       # 既存
└── purchaseManagement/                 # 既存
```

### objects/ (オブジェクト定義)

**役割**: 標準/カスタムオブジェクトのメタデータ

**構造**:
```
objects/
├── Application__c/                     # 新規: 申請書
│   ├── Application__c.object-meta.xml
│   └── fields/
│       ├── ApplicationDate__c.field-meta.xml
│       ├── TransportBureau__c.field-meta.xml
│       ├── Status__c.field-meta.xml
│       ├── ApplicantPostalCode__c.field-meta.xml
│       ├── ApplicantAddress__c.field-meta.xml
│       ├── ApplicantName__c.field-meta.xml
│       ├── ApplicantFurigana__c.field-meta.xml
│       ├── RepresentativeName__c.field-meta.xml
│       ├── RepresentativeFurigana__c.field-meta.xml
│       ├── ContactName__c.field-meta.xml
│       ├── ContactFurigana__c.field-meta.xml
│       ├── ContactDepartment__c.field-meta.xml
│       ├── ContactPhone__c.field-meta.xml
│       ├── ContactFax__c.field-meta.xml
│       ├── ContactEmail__c.field-meta.xml
│       ├── MainOfficeName__c.field-meta.xml
│       ├── MainOfficeAddress__c.field-meta.xml
│       ├── MainOfficePhone__c.field-meta.xml
│       ├── MainOfficeOwnership__c.field-meta.xml
│       ├── MainOfficeSameAsApplicant__c.field-meta.xml
│       ├── PersonalLiabilityType__c.field-meta.xml
│       ├── PersonalLiabilityAmount__c.field-meta.xml
│       ├── PropertyLiabilityType__c.field-meta.xml
│       ├── PropertyLiabilityAmount__c.field-meta.xml
│       └── TransportTermsType__c.field-meta.xml
├── Route__c/                           # 新規: 路線
│   ├── Route__c.object-meta.xml
│   └── fields/
│       ├── Application__c.field-meta.xml
│       ├── RouteNumber__c.field-meta.xml
│       ├── Origin__c.field-meta.xml
│       ├── Destination__c.field-meta.xml
│       ├── Distance__c.field-meta.xml
│       ├── RoadManager__c.field-meta.xml
│       └── SortOrder__c.field-meta.xml
├── Office__c/                          # 新規: 営業所
│   ├── Office__c.object-meta.xml
│   └── fields/
│       ├── Application__c.field-meta.xml
│       ├── Address__c.field-meta.xml
│       ├── Phone__c.field-meta.xml
│       ├── Fax__c.field-meta.xml
│       ├── Ownership__c.field-meta.xml
│       ├── SameAsMainOffice__c.field-meta.xml
│       └── SortOrder__c.field-meta.xml
├── Garage__c/                          # 新規: 車庫
│   ├── Garage__c.object-meta.xml
│   └── fields/
│       ├── Office__c.field-meta.xml
│       ├── Address__c.field-meta.xml
│       ├── SameAsOffice__c.field-meta.xml
│       ├── Capacity__c.field-meta.xml
│       ├── DistanceFromOffice__c.field-meta.xml
│       ├── AdjacentToOffice__c.field-meta.xml
│       ├── Ownership__c.field-meta.xml
│       ├── CoverType__c.field-meta.xml
│       └── SortOrder__c.field-meta.xml
├── Vehicle__c/                         # 新規: 車両
│   ├── Vehicle__c.object-meta.xml
│   └── fields/
│       ├── Application__c.field-meta.xml
│       ├── RegistrationNumber__c.field-meta.xml
│       ├── ChassisNumber__c.field-meta.xml
│       ├── CarModel__c.field-meta.xml
│       ├── ModelYear__c.field-meta.xml
│       ├── PassengerCapacity__c.field-meta.xml
│       ├── Length__c.field-meta.xml
│       ├── Width__c.field-meta.xml
│       ├── Height__c.field-meta.xml
│       ├── Weight__c.field-meta.xml
│       ├── OwnershipType__c.field-meta.xml
│       └── SortOrder__c.field-meta.xml
│
├── BidSubmission__c/                   # 既存
├── BidCompanyExperience__c/            # 既存
├── BidEngineerAssignment__c/           # 既存
├── BidEngineerExperience__c/           # 既存
├── Order__c/                           # 既存
├── OrderItem__c/                       # 既存
├── PriceTable__c/                      # 既存
└── Product__c/                         # 既存
```

### その他のメタデータ

| ディレクトリ | 役割 | 新規追加ファイル |
|------------|------|----------------|
| `permissionsets/` | 権限セット | `FormBridge_User.permissionset-meta.xml`, `FormBridge_Manager.permissionset-meta.xml` |
| `flexipages/` | Lightningページ | 申請書一覧ページ、申請書入力ページ |
| `tabs/` | カスタムタブ | `Application__c.tab-meta.xml` |
| `applications/` | アプリケーション | 既存アプリケーションに追加、または新規アプリ作成 |
| `layouts/` | ページレイアウト | LWC中心のためページレイアウトは最小限 |

## テスト配置規則

### Apexテスト

| テスト種別 | 配置先 | 命名規則 | 例 |
|-----------|--------|---------|-----|
| ユニットテスト | `classes/` | `[対象]Test.cls` | `ApplicationControllerTest.cls` |

**備考**: Apexテストは本番コードと同じ `classes/` ディレクトリに配置（Salesforce標準慣例）

### LWC Jestテスト

| テスト種別 | 配置先 | 命名規則 | 例 |
|-----------|--------|---------|-----|
| ユニットテスト | `lwc/[component]/__tests__/` | `[component].test.js` | `applicationEntry.test.js` |

## 設定ファイル一覧

| ファイル | 役割 | 配置先 |
|---------|------|--------|
| `sfdx-project.json` | SFDX設定（パッケージ、APIバージョン66.0） | `Salesforce/` |
| `package.json` | npm依存関係 | `Salesforce/` |
| `jest.config.js` | LWC Jestテスト設定 | `Salesforce/` |
| `eslint.config.js` | ESLint設定 | `Salesforce/` |
| `.forceignore` | SFDX除外設定 | `Salesforce/` |
| `.gitignore` | Git除外設定 | プロジェクトルート |
| `CLAUDE.md` | プロジェクトメモリ | プロジェクトルート |

## 依存関係のルール

### Apexレイヤー間

```
LWC (UIコンポーネント)
    ↓ imperative call
Controller (Apex)
    ↓ (将来: Service抽出時)
Service (ビジネスロジック)
    ↓
SOQL / DML (データアクセス)
    ↓
SObject (標準/カスタムオブジェクト)
```

**現行設計**: ControllerにSOQL/DML/ビジネスロジックを直接記述（既存パターン踏襲）。複雑化した場合にServiceクラスに抽出。

**禁止される依存**:
- 下位レイヤーから上位レイヤーへの依存
- LWCからの直接DML（必ずApex経由）

### LWCコンポーネント間

```
applicationEntry (帳票固有)
    ↓ コンポジション
formTabContainer (共通)
    ↓
formSection (共通)
    ↓
formField / checkboxRadioGroup (共通)

applicationEntry (帳票固有)
    ↓ コンポジション
childRecordList (共通)
    ↓
childRecordEditModal (共通)
```

- 親 → 子: コンポジション（プロパティバインディング）
- 子 → 親: CustomEvent（bubbles: false）

## スケーリング戦略

### 新規帳票追加時の配置

1. **Apexクラス**: `[帳票名]Controller.cls` + Wrappers + SaveRequest + Test を `classes/` に追加
2. **LWC**: `[帳票名]List/` + `[帳票名]Entry/` を `lwc/` に追加。共通コンポーネントは再利用
3. **オブジェクト**: 帳票固有のカスタムオブジェクトを `objects/` に追加
4. **権限セット**: 既存の権限セットに新規オブジェクトのCRUD権限を追加

### パッケージ分割の目安

- 現時点では`force-app`単一パッケージで運用
- 帳票数が10以上、またはApexクラスが100以上になった場合にパッケージ分割を検討

## 除外設定

### .gitignore

```
node_modules/
.sf/
.sfdx/
.localdevserver/
deploy-options.json
.DS_Store
*.log
```

### .forceignore

```
**/jsconfig.json
**/.eslintrc.json
**/__tests__/**
```
