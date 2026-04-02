# リポジトリ構造定義書 (Repository Structure Document)

## プロジェクト全体構造

```
project-root/
├── Salesforce/        # Salesforce DXプロジェクト
│   ├── force-app/             # メインソースディレクトリ
│   │   └── main/
│   │       └── default/
│   │           ├── classes/           # Apexクラス
│   │           ├── triggers/          # Apexトリガー
│   │           ├── lwc/               # Lightning Web Components
│   │           ├── aura/              # Auraコンポーネント
│   │           ├── objects/           # オブジェクト定義
│   │           ├── customMetadata/    # カスタムメタデータ
│   │           ├── layouts/           # ページレイアウト
│   │           ├── flexipages/        # Lightningページ
│   │           ├── permissionsets/    # 権限セット
│   │           ├── applications/      # アプリケーション定義
│   │           ├── tabs/              # カスタムタブ
│   │           ├── staticresources/   # 静的リソース
│   │           └── contentassets/     # コンテンツアセット
│   ├── config/                # Org設定
│   │   └── project-scratch-def.json
│   ├── scripts/               # 開発補助スクリプト
│   │   ├── apex/              # Apexスクリプト
│   │   └── soql/              # SOQLクエリ
│   ├── manifest/              # デプロイマニフェスト
│   │   └── package.xml
│   ├── .vscode/               # VS Code設定
│   ├── sfdx-project.json      # SFDX設定
│   ├── package.json           # npm設定
│   ├── jest.config.js         # Jestテスト設定
│   └── eslint.config.js       # ESLint設定
├── docs/                      # プロジェクトドキュメント
│   ├── ideas/                 # アイデア・下書き
│   ├── product-requirements.md
│   ├── functional-design.md
│   ├── architecture.md
│   ├── repository-structure.md
│   ├── development-guidelines.md
│   └── glossary.md
├── .steering/                 # ステアリングファイル（作業単位）
├── .claude/                   # Claude Code設定
└── CLAUDE.md                  # プロジェクトメモリ
```

## Salesforceメタデータ詳細

### classes/ (Apexクラス)

**役割**: サーバーサイドビジネスロジック、コントローラー、データアクセス

**配置ファイル**:
- `[ClassName].cls`: Apexクラス本体
- `[ClassName].cls-meta.xml`: メタデータ定義

**命名規則**:
- PascalCase + 役割サフィックス

| サフィックス | 役割 | 例 |
|------------|------|-----|
| `*Controller` | LWC/VFコントローラー | `[Feature]Controller.cls` |
| `*Service` | ビジネスロジック | `[Feature]Service.cls` |
| `*Selector` | SOQLクエリ（データアクセス） | `[Feature]Selector.cls` |
| `*Domain` | ドメインロジック | `[Object]Domain.cls` |
| `*TriggerHandler` | トリガーハンドラー | `[Object]TriggerHandler.cls` |
| `*Batch` | バッチ処理 | `[Feature]Batch.cls` |
| `*Schedule` | スケジュール処理 | `[Feature]Schedule.cls` |
| `*Queueable` | 非同期処理 | `[Feature]Queueable.cls` |
| `*Test` | テストクラス | `[対象クラス名]Test.cls` |

**レイヤー依存ルール**:
```
Controller → Service → Selector / Domain
```

**例**:
```
classes/
├── [Feature]Controller.cls
├── [Feature]Controller.cls-meta.xml
├── [Feature]Service.cls
├── [Feature]Service.cls-meta.xml
├── [Feature]Selector.cls
├── [Feature]Selector.cls-meta.xml
├── [Feature]ControllerTest.cls
├── [Feature]ControllerTest.cls-meta.xml
├── [Feature]ServiceTest.cls
└── [Feature]ServiceTest.cls-meta.xml
```

### triggers/ (Apexトリガー)

**役割**: DMLイベントに応じたロジック実行

**設計方針**: 1オブジェクト1トリガー。ロジックはTriggerHandlerクラスに委譲。

**命名規則**: `[ObjectName]Trigger`

**例**:
```
triggers/
├── [ObjectName]Trigger.trigger
└── [ObjectName]Trigger.trigger-meta.xml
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

**例**:
```
lwc/
├── [featurePrefix]MainComponent/
│   ├── [featurePrefix]MainComponent.html
│   ├── [featurePrefix]MainComponent.js
│   ├── [featurePrefix]MainComponent.css
│   ├── [featurePrefix]MainComponent.js-meta.xml
│   └── __tests__/
│       └── [featurePrefix]MainComponent.test.js
└── [featurePrefix]SubComponent/
    ├── [featurePrefix]SubComponent.html
    ├── [featurePrefix]SubComponent.js
    └── [featurePrefix]SubComponent.js-meta.xml
```

### objects/ (オブジェクト定義)

**役割**: 標準/カスタムオブジェクトのメタデータ

**構造**:
```
objects/
└── [ObjectName]/
    ├── [ObjectName].object-meta.xml
    ├── fields/
    │   └── [FieldName].field-meta.xml
    ├── listViews/
    │   └── [ViewName].listView-meta.xml
    ├── validationRules/
    │   └── [RuleName].validationRule-meta.xml
    ├── webLinks/
    │   └── [LinkName].webLink-meta.xml
    └── recordTypes/
        └── [TypeName].recordType-meta.xml
```

**命名規則**:
- カスタムオブジェクト: `[Name]__c`
- カスタムフィールド: `[Name]__c`
- カスタムメタデータ型: `[Name]__mdt`

### customMetadata/ (カスタムメタデータ)

**役割**: アプリケーション設定値

**命名規則**: `[TypeName].[RecordName].md-meta.xml`

### その他のメタデータ

| ディレクトリ | 役割 | ファイル命名 |
|------------|------|------------|
| `layouts/` | ページレイアウト | `[Object]-[LayoutName].layout-meta.xml` |
| `flexipages/` | Lightningページ | `[PageName].flexipage-meta.xml` |
| `permissionsets/` | 権限セット | `[Name].permissionset-meta.xml` |
| `applications/` | アプリケーション | `[Name].app-meta.xml` |
| `tabs/` | カスタムタブ | `[Name].tab-meta.xml` |
| `staticresources/` | 静的リソース | `[Name].resource-meta.xml` |

## テスト配置規則

### Apexテスト

| テスト種別 | 配置先 | 命名規則 | 例 |
|-----------|--------|---------|-----|
| ユニットテスト | `classes/` | `[対象]Test.cls` | `[Feature]ServiceTest.cls` |

**備考**: Apexテストは本番コードと同じ `classes/` ディレクトリに配置（Salesforce標準慣例）

### LWC Jestテスト

| テスト種別 | 配置先 | 命名規則 | 例 |
|-----------|--------|---------|-----|
| ユニットテスト | `lwc/[component]/__tests__/` | `[component].test.js` | `stagnantAlertCard.test.js` |

## 設定ファイル一覧

| ファイル | 役割 | 配置先 |
|---------|------|--------|
| `sfdx-project.json` | SFDX設定（パッケージ、APIバージョン） | プロジェクトルート |
| `package.json` | npm依存関係 | プロジェクトルート |
| `jest.config.js` | LWC Jestテスト設定 | プロジェクトルート |
| `eslint.config.js` | ESLint設定 | プロジェクトルート |
| `.prettierrc` | Prettier設定 | プロジェクトルート |
| `.forceignore` | SFDX除外設定 | プロジェクトルート |
| `.gitignore` | Git除外設定 | プロジェクトルート |
| `project-scratch-def.json` | スクラッチOrg定義 | `config/` |
| `package.xml` | デプロイマニフェスト | `manifest/` |

## 依存関係のルール

### Apexレイヤー間

```
LWC (UIコンポーネント)
    ↓ @wire / imperative call
Controller (Apex)
    ↓
Service (ビジネスロジック)
    ↓
Selector / Domain (データアクセス)
    ↓
SObject (標準/カスタムオブジェクト)
```

**禁止される依存**:
- 下位レイヤーから上位レイヤーへの依存
- Selector/Domain間の循環依存

### LWCコンポーネント間

- 親 → 子: コンポジション（属性バインディング）
- 子 → 親: CustomEvent
- 兄弟間: Lightning Message Service (LMS)

## スケーリング戦略

### 機能追加時の配置

1. 既存のメタデータディレクトリに追加
2. 命名プレフィックスで機能グルーピング
3. 大規模化時は`sfdx-project.json`でパッケージ分割を検討

### パッケージ分割の目安

- 1つのforce-app内のApexクラスが50以上
- 独立した機能モジュールが明確に存在
- チーム間でのコード分離が必要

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
