# リポジトリ構造定義書作成ガイド（Salesforce DXプロジェクト向け）

## 基本原則

### 1. Salesforce DXプロジェクトの標準構造を尊重する

Salesforce DXはメタデータ駆動の開発モデルを採用しており、`force-app/main/default/` 配下にメタデータタイプごとのディレクトリが自動生成されます。この標準構造を維持し、カスタマイズは最小限にします。

### 2. メタデータタイプごとの分類

Salesforceのメタデータは種類ごとに固定のディレクトリに配置されます:

```
force-app/main/default/
├── classes/              # Apexクラス
├── triggers/             # Apexトリガー
├── lwc/                  # Lightning Web Components
├── aura/                 # Auraコンポーネント（レガシー）
├── objects/              # カスタム/標準オブジェクト定義
├── layouts/              # ページレイアウト
├── flexipages/           # Lightningページ
├── permissionsets/       # 権限セット
├── applications/         # アプリケーション定義
├── tabs/                 # カスタムタブ
├── staticresources/      # 静的リソース
├── contentassets/        # コンテンツアセット
└── customMetadata/       # カスタムメタデータレコード
```

### 3. スペック駆動開発との統合

リポジトリ構造は、永続ドキュメント(`docs/`)とステアリングファイル(`.steering/`)を含むスペック駆動開発のワークフローを反映します。

## Salesforceメタデータ詳細

### Apexクラス (`classes/`)

**役割**: サーバーサイドロジックの実装

**配置ファイル**:
- `[ClassName].cls`: Apexクラス本体
- `[ClassName].cls-meta.xml`: メタデータ定義（APIバージョン等）

**命名規則**:
- PascalCase
- 役割を示すサフィックスを付与:
  - `*Controller`: LWCやVisualforceのコントローラー
  - `*Service`: ビジネスロジック
  - `*Selector`: SOQLクエリ（データアクセス層）
  - `*Domain`: ドメインロジック（トリガーハンドラー等）
  - `*TriggerHandler`: トリガーハンドラー
  - `*Helper`: ヘルパークラス
  - `*Batch`: バッチApex
  - `*Schedule`: スケジュールApex
  - `*Queueable`: Queueable Apex
  - `*Test`: テストクラス（`@isTest`アノテーション付き）

**例**:
```
classes/
├── OpportunityStagnantController.cls
├── OpportunityStagnantController.cls-meta.xml
├── OpportunityStagnantService.cls
├── OpportunityStagnantService.cls-meta.xml
├── OpportunityStagnantSelector.cls
├── OpportunityStagnantSelector.cls-meta.xml
├── OpportunityStagnantControllerTest.cls
├── OpportunityStagnantControllerTest.cls-meta.xml
├── OpportunityStagnantServiceTest.cls
└── OpportunityStagnantServiceTest.cls-meta.xml
```

**レイヤー構造**:
```
Controller（UIレイヤー）
    ↓ 呼び出し可能
Service（ビジネスロジック層）
    ↓ 呼び出し可能
Selector / Domain（データアクセス層）
```

**依存ルール**:
- Controller → Service: OK
- Controller → Selector: NG（Serviceを経由する）
- Service → Selector / Domain: OK
- Selector → Service: NG（循環依存）

### Apexトリガー (`triggers/`)

**役割**: DMLイベントに応じたロジック実行

**配置ファイル**:
- `[ObjectName]Trigger.trigger`: トリガー本体
- `[ObjectName]Trigger.trigger-meta.xml`: メタデータ

**命名規則**: `[オブジェクト名]Trigger`

**設計方針**: 1オブジェクト1トリガー。ロジックはTriggerHandlerクラスに委譲する。

**例**:
```
triggers/
├── OpportunityTrigger.trigger
└── OpportunityTrigger.trigger-meta.xml
```

### Lightning Web Components (`lwc/`)

**役割**: UIコンポーネント実装

**配置ファイル**:
- `[componentName]/[componentName].html`: テンプレート
- `[componentName]/[componentName].js`: ロジック
- `[componentName]/[componentName].css`: スタイル
- `[componentName]/[componentName].js-meta.xml`: メタデータ（公開設定等）
- `[componentName]/__tests__/[componentName].test.js`: Jestテスト

**命名規則**:
- ディレクトリ名・ファイル名: camelCase
- HTMLタグでの使用時: kebab-case（`c-my-component`）
- 機能プレフィックスによるグルーピングを推奨:
  - `stagnantAlert*`: 停滞商談アラート関連
  - `common*`: 共通UIコンポーネント

**例**:
```
lwc/
├── stagnantAlertCard/
│   ├── stagnantAlertCard.html
│   ├── stagnantAlertCard.js
│   ├── stagnantAlertCard.css
│   ├── stagnantAlertCard.js-meta.xml
│   └── __tests__/
│       └── stagnantAlertCard.test.js
├── stagnantAlertSettings/
│   ├── stagnantAlertSettings.html
│   ├── stagnantAlertSettings.js
│   ├── stagnantAlertSettings.js-meta.xml
│   └── __tests__/
│       └── stagnantAlertSettings.test.js
└── commonDataTable/
    ├── commonDataTable.html
    ├── commonDataTable.js
    └── commonDataTable.js-meta.xml
```

### オブジェクト定義 (`objects/`)

**役割**: 標準/カスタムオブジェクトのメタデータ管理

**構造**:
```
objects/
├── [ObjectName]/
│   ├── [ObjectName].object-meta.xml   # オブジェクト設定
│   ├── fields/                        # フィールド定義
│   │   └── [FieldName].field-meta.xml
│   ├── listViews/                     # リストビュー
│   │   └── [ViewName].listView-meta.xml
│   ├── validationRules/               # 入力規則
│   │   └── [RuleName].validationRule-meta.xml
│   ├── webLinks/                      # Webリンク
│   │   └── [LinkName].webLink-meta.xml
│   └── recordTypes/                   # レコードタイプ
│       └── [TypeName].recordType-meta.xml
```

**命名規則**:
- カスタムオブジェクト: `[ObjectName]__c`
- カスタムフィールド: `[FieldName]__c`
- 標準オブジェクト: そのまま（例: `Account`, `Opportunity`）

### カスタムメタデータ (`customMetadata/`)

**役割**: アプリケーション設定値の管理

**配置ファイル**:
- `[TypeName].[RecordName].md-meta.xml`

**例**:
```
customMetadata/
└── StagnantAlertSetting.Default.md-meta.xml
```

### 権限セット (`permissionsets/`)

**役割**: 機能へのアクセス権限定義

**配置ファイル**:
- `[PermissionSetName].permissionset-meta.xml`

### ページレイアウト (`layouts/`)

**配置ファイル**:
- `[ObjectName]-[LayoutName].layout-meta.xml`

### Lightningページ (`flexipages/`)

**配置ファイル**:
- `[PageName].flexipage-meta.xml`

## テストの配置

### Apexテスト

Salesforceの慣例に従い、テストクラスは`classes/`ディレクトリに本番コードと同居させます。

**命名規則**: `[テスト対象クラス名]Test.cls`

**例**:
```
classes/
├── OpportunityStagnantService.cls          # 本番コード
├── OpportunityStagnantService.cls-meta.xml
├── OpportunityStagnantServiceTest.cls      # テストコード
└── OpportunityStagnantServiceTest.cls-meta.xml
```

**テストクラスの必須要件**:
- `@isTest` アノテーション
- テストメソッドは `@isTest` または `testMethod` キーワード
- 75%以上のコードカバレッジ（Salesforce要件）

### LWC Jestテスト

LWCのテストはコンポーネントディレクトリ内の`__tests__/`に配置します。

**命名規則**: `[コンポーネント名].test.js`

**例**:
```
lwc/
└── stagnantAlertCard/
    ├── stagnantAlertCard.js
    └── __tests__/
        └── stagnantAlertCard.test.js
```

## プロジェクトルートの構成

### 設定ファイル

```
Salesforce/
├── sfdx-project.json        # Salesforce DXプロジェクト設定（必須）
├── package.json              # npm依存関係（LWCテスト等）
├── jest.config.js            # Jest設定（LWCテスト用）
├── eslint.config.js          # ESLint設定
├── .prettierrc               # Prettier設定
├── .prettierignore           # Prettierの除外設定
├── .gitignore                # Git除外設定
├── .forceignore              # Salesforce CLI除外設定
└── README.md                 # プロジェクト説明
```

### sfdx-project.json

パッケージディレクトリの定義。`force-app/` がデフォルトのソースディレクトリ:
```json
{
  "packageDirectories": [
    { "path": "force-app", "default": true }
  ],
  "sourceApiVersion": "65.0"
}
```

### .forceignore

Salesforce CLIのメタデータ取得・デプロイ時に除外するファイルを定義:
```
# 例
**/jsconfig.json
**/.eslintrc.json
**/__tests__/**
```

### 補助ディレクトリ

```
Salesforce/
├── config/
│   └── project-scratch-def.json   # スクラッチOrg定義
├── scripts/
│   ├── apex/                       # 実行用Apexスクリプト
│   │   └── hello.apex
│   └── soql/                       # SOQLクエリスクリプト
│       └── account.soql
├── manifest/
│   └── package.xml                 # デプロイ用パッケージマニフェスト
└── .vscode/
    ├── settings.json               # VS Code設定
    ├── extensions.json             # 推奨拡張機能
    └── launch.json                 # デバッグ設定
```

## 命名規則まとめ

### ディレクトリ名

| 対象 | 規則 | 例 |
|------|------|-----|
| メタデータディレクトリ | Salesforce標準に従う | `classes/`, `lwc/`, `objects/` |
| LWCコンポーネント | camelCase | `stagnantAlertCard/` |
| オブジェクトディレクトリ | API名そのまま | `Account/`, `Opportunity/` |
| ステアリング | YYYYMMDD-kebab-case | `20250115-add-alert/` |

### ファイル名

| 対象 | 規則 | 例 |
|------|------|-----|
| Apexクラス | PascalCase + 役割サフィックス | `OpportunityStagnantService.cls` |
| Apexテスト | PascalCase + `Test` サフィックス | `OpportunityStagnantServiceTest.cls` |
| Apexトリガー | PascalCase + `Trigger` | `OpportunityTrigger.trigger` |
| LWCファイル | camelCase（ディレクトリ名と同一） | `stagnantAlertCard.js` |
| メタデータXML | 対応ファイル名 + `-meta.xml` | `*.cls-meta.xml`, `*.js-meta.xml` |
| カスタムオブジェクト | PascalCase + `__c` | `StagnantAlertSetting__mdt` |
| カスタムフィールド | PascalCase + `__c` | `DaysStagnant__c` |

## 依存関係の管理

### Apexレイヤー間の依存ルール

```
LWC (UI層)
    ↓ @wire / imperative call
Controller (Apex UIアダプター層)
    ↓
Service (ビジネスロジック層)
    ↓
Selector / Domain (データアクセス層)
    ↓
SObject (Salesforce標準/カスタムオブジェクト)
```

**禁止される依存**:
- Selector → Controller (NG)
- Selector → Service (NG)
- Service → Controller (NG)
- Domain → Controller (NG)

### LWCコンポーネント間の依存

- 親コンポーネント → 子コンポーネント: OK（コンポジション）
- 子コンポーネント → 親コンポーネント: イベント経由のみ（`CustomEvent`）
- 兄弟コンポーネント間: Lightning Message Service (LMS) 経由

## スケーリング戦略

### 機能追加時の配置

新しい機能を追加する際は、既存のメタデータタイプディレクトリに配置します:

1. **Apexクラス**: `classes/` に追加（プレフィックスで機能をグルーピング）
2. **LWCコンポーネント**: `lwc/` に追加（プレフィックスで機能をグルーピング）
3. **オブジェクト/フィールド**: `objects/[ObjectName]/fields/` に追加

### ファイル数が増えた場合

Salesforce DXの構造上、ディレクトリのネストによる整理はできません。代わりに:

- **命名プレフィックス**でグルーピング（例: `StagnantAlert*`, `DashboardWidget*`）
- **manifest/package.xml**で機能単位のデプロイセットを定義
- 大規模プロジェクトでは`sfdx-project.json`の`packageDirectories`で複数パッケージに分割

### 複数パッケージ分割の例

```json
{
  "packageDirectories": [
    { "path": "force-app", "default": true },
    { "path": "force-app-common", "default": false },
    { "path": "force-app-stagnant-alert", "default": false }
  ]
}
```

## 特殊ディレクトリ

### .steering/ (ステアリングファイル)

**役割**: 特定の開発作業における「今回何をするか」を定義

**構造**:
```
.steering/
└── [YYYYMMDD]-[task-name]/
    ├── requirements.md      # 今回の作業の要求内容
    ├── design.md            # 変更内容の設計
    └── tasklist.md          # タスクリスト
```

### .claude/ (Claude Code設定)

**役割**: Claude Code設定とカスタマイズ

**構造**:
```
.claude/
├── commands/                # スラッシュコマンド
├── skills/                  # タスクモード別スキル
└── agents/                  # サブエージェント定義
```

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
.gitignore
.prettierrc
.prettierignore
eslint.config.js
package.json
package-lock.json
```

## チェックリスト

- [ ] Salesforce DX標準のメタデータディレクトリ構造に従っている
- [ ] Apexクラスの命名規則（役割サフィックス）が一貫している
- [ ] LWCコンポーネントの命名規則（camelCase + プレフィックス）が一貫している
- [ ] テストコードの配置方針が決まっている（Apex: 同居、LWC: __tests__/）
- [ ] Apexレイヤー間の依存ルールが明確である
- [ ] カスタムオブジェクト/フィールドの命名規則が定義されている
- [ ] sfdx-project.jsonのパッケージディレクトリ構成が適切である
- [ ] .forceignoreの除外設定が適切である
- [ ] スケーリング戦略（命名プレフィックス、パッケージ分割）が考慮されている
- [ ] ドキュメント（docs/）の配置場所が明確である
