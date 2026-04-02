---
description: 初回プロジェクトセットアップ
---

# 初回プロジェクトセットアップ

このコマンドは、Salesforceプロジェクトの6つの永続ドキュメントを対話的に作成します。

## 実行方法

```bash
claude
> /setup-project
```

## 手順

### ステップ0: 環境確認とインプット読み込み

#### 0-1: Salesforce環境の確認

1. Salesforce CLIの存在を確認:
```bash
sf version
```

2. Salesforceプロジェクトの存在を確認:
```bash
ls Salesforce/sfdx-project.json
```

3. `sfdx-project.json`を読み、APIバージョンとパッケージディレクトリ構成を把握する。

4. Org接続状態を確認（接続されている場合のみ）:
```bash
sf org display 2>/dev/null
```

#### 0-2: 既存Salesforceメタデータの把握

既存の実装状況を把握し、ドキュメント作成の参考にする:

```bash
# 既存のApexクラス
ls Salesforce/force-app/main/default/classes/*.cls 2>/dev/null

# 既存のLWCコンポーネント
ls Salesforce/force-app/main/default/lwc/ 2>/dev/null

# 既存のオブジェクト定義
ls Salesforce/force-app/main/default/objects/ 2>/dev/null

# 既存のカスタムメタデータ
ls Salesforce/force-app/main/default/customMetadata/ 2>/dev/null

# 既存のトリガー
ls Salesforce/force-app/main/default/triggers/*.trigger 2>/dev/null
```

#### 0-3: アイデア・下書きの読み込み

1. `docs/ideas/` 内のマークダウンファイルを全て読む
2. 内容を理解し、PRD作成の参考にする

```
# ファイルが存在する場合
✅ docs/ideas/ 内のファイルを発見しました。この内容を元にPRDを作成します。

# ファイルが存在しない場合
⚠️ docs/ideas/ にファイルがありません。対話形式でPRDを作成します。
```

#### 0-4: 既存ドキュメントの確認

既に作成済みのドキュメントがある場合はスキップ対象とする:

```bash
ls docs/product-requirements.md docs/functional-design.md docs/architecture.md docs/repository-structure.md docs/development-guidelines.md docs/glossary.md 2>/dev/null
```

既に存在するドキュメントがある場合:
```
⚠️ 以下のドキュメントは既に存在します:
  - docs/product-requirements.md（作成済み → スキップ）

未作成のドキュメントのみ作成します。
```

### ステップ1: プロダクト要求定義書の作成

**スキップ条件**: `docs/product-requirements.md`が既に存在する場合はスキップ

1. **prd-writingスキル**をロード
2. `docs/ideas/`の内容を元に`docs/product-requirements.md`を作成
3. 壁打ちで出たアイデアをSalesforceプロジェクトとして具体化:
   - 対象ユーザー（Salesforceのロール/プロファイルで定義）
   - 詳細なユーザーストーリー
   - 受け入れ条件
   - 非機能要件（ガバナリミット内での動作、バルク処理対応等）
   - 成功指標
   - 前提条件（Salesforce Edition、ライセンス、有効化が必要な機能等）
4. ユーザーに確認を求め、**承認されるまで待機**

**以降のステップはプロダクト要求定義書の内容を元にするため、自動的に作成する**

### ステップ2: 機能設計書の作成

**スキップ条件**: `docs/functional-design.md`が既に存在する場合はスキップ

1. **functional-designスキル**をロード
2. `docs/product-requirements.md`を読む
3. ステップ0で把握した既存メタデータ構成を参考にする
4. スキルのテンプレートとガイドに従って`docs/functional-design.md`を作成
   - Salesforce固有の考慮: オブジェクトモデル（標準/カスタム）、画面設計（LWC配置先）、@AuraEnabled API設計、宣言的機能との役割分担

### ステップ3: アーキテクチャ設計書の作成

**スキップ条件**: `docs/architecture.md`が既に存在する場合はスキップ

1. **architecture-designスキル**をロード
2. 既存のドキュメントを読む
3. スキルのテンプレートとガイドに従って`docs/architecture.md`を作成
   - Salesforce固有の考慮: Apexレイヤー構造（Controller→Service→Selector/Domain）、LWCコンポーネント構成、ガバナリミット見積もり、セキュリティモデル（FLS/CRUD/Sharing）、非同期処理設計

### ステップ4: リポジトリ構造定義書の作成

**スキップ条件**: `docs/repository-structure.md`が既に存在する場合はスキップ

1. **repository-structureスキル**をロード
2. 既存のドキュメントを読む
3. ステップ0で把握した実際のプロジェクト構成(`Salesforce/`)を反映する
4. スキルのテンプレートに従って`docs/repository-structure.md`を作成
   - Salesforce固有の考慮: SFDX標準ディレクトリ構造、Apex命名規則（役割サフィックス）、LWC命名規則（camelCase + プレフィックス）、.forceignore設定

### ステップ5: 開発ガイドラインの作成

**スキップ条件**: `docs/development-guidelines.md`が既に存在する場合はスキップ

1. **development-guidelinesスキル**をロード
2. 既存のドキュメントを読む
3. 既存のプロジェクト設定（`eslint.config.js`、`jest.config.js`、`.prettierrc`）を参照する
4. スキルのテンプレートに従って`docs/development-guidelines.md`を作成
   - Salesforce固有の考慮: Apexコーディング規約、SOQLベストプラクティス、LWCコーディング規約、テスト戦略（Apex 75%カバレッジ、Jest）、デプロイプロセス（sf project deploy）、環境管理（スクラッチOrg/サンドボックス/本番）

### ステップ6: 用語集の作成

**スキップ条件**: `docs/glossary.md`が既に存在する場合はスキップ

1. **glossary-creationスキル**をロード
2. 既存のドキュメントを読む
3. スキルのテンプレートに従って`docs/glossary.md`を作成
   - Salesforce固有の考慮: Salesforce標準用語（SObject、Apex、LWC、SOQL等）、標準オブジェクトの日本語表記統一（取引先/Account等）、カスタムオブジェクト/フィールドのAPI名と表示ラベル対応

## 完了条件

- 6つの永続ドキュメントが全て作成されていること（既存ドキュメントはスキップ済みとしてカウント）

完了時のメッセージ:
```
「初回セットアップが完了しました!

作成したドキュメント:
✅ docs/product-requirements.md
✅ docs/functional-design.md
✅ docs/architecture.md
✅ docs/repository-structure.md
✅ docs/development-guidelines.md
✅ docs/glossary.md

Salesforceプロジェクト:
  プロジェクト: Salesforce/
  APIバージョン: [sfdx-project.jsonから取得した値]
  パッケージ: force-app/

これで開発を開始する準備が整いました。

今後の使い方:
- ドキュメントの編集: 普通に会話で依頼してください
  例: 「PRDに新機能を追加して」「architecture.mdを見直して」

- 機能の実装: /implemment-project を実行してください
  例: /implemment-project

- 機能の追加: /add-feature [機能名] を実行してください
  例: /add-feature 停滞商談アラート

- ドキュメントレビュー: /review-docs [パス] を実行してください
  例: /review-docs docs/product-requirements.md
」
```
