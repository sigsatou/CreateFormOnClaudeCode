# Salesforceセットアップ手順書

FormBridge MVP のメタデータデプロイ後に必要な画面設定手順を記載する。

## 1. 前提条件

以下が完了していること:

- **Salesforce CLI** がインストール済み（v2.122.6 以上）
- **対象組織にログイン済み**: `sf org login web --alias [alias]`
- **FormBridge メタデータがデプロイ済み**: `sf project deploy start --source-dir Salesforce/force-app --target-org [alias]`

デプロイにより以下が組織に反映される:

| 種別 | メタデータ |
|------|----------|
| カスタムオブジェクト | Application__c, Route__c, Office__c, Garage__c, Vehicle__c |
| Apexクラス | ApplicationController, 各種Wrapper/SaveRequest |
| LWCコンポーネント | applicationList, applicationEntry, 共通コンポーネント群 |
| 権限セット | FormBridge_User, FormBridge_Manager |
| Lightningページ | Application_List（申請書一覧）, Application_Entry（申請書入力） |

## 2. 権限セット割り当て

### FormBridge_User（入力担当者向け）

申請書の作成・編集・参照・削除が可能。対象オブジェクト全てに CRUD 権限を付与する。

| オブジェクト | Create | Read | Update | Delete |
|-------------|--------|------|--------|--------|
| Application__c | o | o | o | o |
| Route__c | o | o | o | o |
| Office__c | o | o | o | o |
| Garage__c | o | o | o | o |
| Vehicle__c | o | o | o | o |

**割り当てコマンド**:

```bash
sf org assign permset --name FormBridge_User --target-org [alias]
```

特定ユーザーに割り当てる場合:

```bash
sf org assign permset --name FormBridge_User --on-behalf-of user@example.com --target-org [alias]
```

### FormBridge_Manager（業務管理者向け）

全申請書の参照のみ可能（Read Only）。レポート閲覧用途。

| オブジェクト | Create | Read | Update | Delete |
|-------------|--------|------|--------|--------|
| Application__c | - | o | - | - |
| Route__c | - | o | - | - |
| Office__c | - | o | - | - |
| Garage__c | - | o | - | - |
| Vehicle__c | - | o | - | - |

**割り当てコマンド**:

```bash
sf org assign permset --name FormBridge_Manager --target-org [alias]
```

## 3. Lightningページの有効化

デプロイされた2つの FlexiPage を有効化する。

### 3-1. 申請書一覧ページ（Application_List）

1. **設定** を開く（歯車アイコン → 設定）
2. クイック検索で「**Lightning アプリケーションビルダー**」を検索して開く
3. 一覧から「**申請書一覧**」（Application_List）を見つけてクリック
4. 右上の「**有効化**」ボタンをクリック
5. 有効化設定で以下を選択:
   - **アプリケーション、レコードタイプ、プロファイル別**タブを選択
   - 組織のデフォルトとして設定、または対象アプリケーションに割り当て
6. 「**保存**」をクリック

**ページ情報**:
- テンプレート: `flexipage:defaultAppHomeTemplate`
- 配置コンポーネント: `c:applicationList`

### 3-2. 申請書入力ページ（Application_Entry）

1. 同じく「**Lightning アプリケーションビルダー**」を開く
2. 一覧から「**申請書入力**」（Application_Entry）を見つけてクリック
3. 右上の「**有効化**」ボタンをクリック
4. 有効化設定を行い、「**保存**」をクリック

**ページ情報**:
- テンプレート: `flexipage:defaultAppHomeTemplate`
- 配置コンポーネント: `c:applicationEntry`

## 4. Lightningアプリケーションへの追加

### 4-1. Lightningアプリケーションの作成または編集

1. **設定** → クイック検索で「**アプリケーションマネージャ**」を開く
2. 既存アプリを編集する場合は対象アプリの右端メニューから「**編集**」を選択。新規作成の場合は「**新規 Lightning アプリケーション**」をクリック
3. 新規作成時のアプリ設定:
   - アプリ名: `FormBridge`（任意）
   - デベロッパー名: `FormBridge`
   - ナビゲーションスタイル: 標準ナビゲーション

### 4-2. ナビゲーション項目の追加

1. アプリケーション編集画面の「**ナビゲーション項目**」ステップに進む
2. 以下を「選択済み項目」に追加:
   - **Application__c**（申請書タブ）
   - **申請書一覧**（Application_List FlexiPage）
   - **申請書入力**（Application_Entry FlexiPage）
3. 「**保存して終了**」をクリック

### 4-3. プロファイル割り当て

1. アプリケーション編集画面の「**ユーザープロファイル**」ステップに進む
2. FormBridge を使用するプロファイルを選択:
   - Standard Platform User（入力担当者・業務管理者）
   - System Administrator（システム管理者）
3. 「**保存して終了**」をクリック

## 5. 確認チェックリスト

デプロイ・設定完了後に以下を確認する。

### 権限

- [ ] FormBridge_User 権限セットが対象ユーザーに割り当てられている
- [ ] FormBridge_Manager 権限セットが管理者ユーザーに割り当てられている

### Lightningページ

- [ ] Application_List（申請書一覧）が有効化されている
- [ ] Application_Entry（申請書入力）が有効化されている
- [ ] Lightningアプリケーションのナビゲーションに各ページが表示されている

### 動作確認

- [ ] 申請書一覧ページにアクセスできる
- [ ] 「新規作成」ボタンから申請書入力ページに遷移できる
- [ ] 6つのタブが全て表示される:
  - [ ] 申請者情報
  - [ ] 路線
  - [ ] 事務所・営業所
  - [ ] 車両
  - [ ] 賠償
  - [ ] その他
- [ ] 各タブで項目入力ができる
- [ ] 子レコード（路線・営業所・車庫・車両）の追加・編集・削除ができる
- [ ] 保存ボタンでデータが保存される
- [ ] 保存後、一覧画面に申請書が表示される
- [ ] 一覧から申請書を選択して再度開くと、保存したデータが正しく表示される（保存/読み込みの往復確認）

## 6. トラブルシューティング

### 権限セットが割り当てられない

```
Error: Permission set not found: FormBridge_User
```

メタデータが正しくデプロイされていない可能性がある。以下を確認:

```bash
sf project deploy start --source-dir Salesforce/force-app/main/default/permissionsets --target-org [alias]
```

### Lightningページが見つからない

Lightning アプリケーションビルダーの一覧に「申請書一覧」「申請書入力」が表示されない場合、FlexiPage のデプロイを確認:

```bash
sf project deploy start --source-dir Salesforce/force-app/main/default/flexipages --target-org [alias]
```

### LWCコンポーネントが表示されない

ページを開いた際にコンポーネントが空白の場合:

1. ブラウザのキャッシュをクリアする
2. Apexクラスのデプロイ状況を確認する
3. 開発者コンソールでエラーログを確認する

## 更新履歴

| 日付 | 内容 |
|------|------|
| 2026-03-30 | 初版作成（MVP） |
