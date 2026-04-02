# タスクリスト

## 🚨 タスク完全完了の原則

**このファイルの全タスクが完了するまで作業を継続すること**

### 必須ルール
- **全てのタスクを`[x]`にすること**
- 「時間の都合により別タスクとして実施予定」は禁止
- 「実装が複雑すぎるため後回し」は禁止
- 未完了タスク（`[ ]`）を残したまま作業を終了しない

### 実装可能なタスクのみを計画
- 計画段階で「実装可能なタスク」のみをリストアップ
- 「将来やるかもしれないタスク」は含めない
- 「検討中のタスク」は含めない

### タスクスキップが許可される唯一のケース
以下の技術的理由に該当する場合のみスキップ可能:
- 実装方針の変更により、機能自体が不要になった
- アーキテクチャ変更により、別の実装方法に置き換わった
- 依存関係の変更により、タスクが実行不可能になった

スキップ時は必ず理由を明記:
```markdown
- [x] ~~タスク名~~（実装方針変更により不要: 具体的な技術的理由）
```

### タスクが大きすぎる場合
- タスクを小さなサブタスクに分割
- 分割したサブタスクをこのファイルに追加
- サブタスクを1つずつ完了させる

---

## フェーズ1: メタデータ・データ基盤

- [ ] カスタムオブジェクト/カスタムメタデータ型の作成（該当する場合）
  - [ ] {ObjectName__c / TypeName__mdt} のobject-meta.xmlを作成
  - [ ] カスタムフィールドのfield-meta.xmlを作成
- [ ] 標準オブジェクトへのカスタムフィールド追加（該当する場合）
  - [ ] {Object}.{FieldName__c} のfield-meta.xmlを作成
- [ ] Orgへデプロイして動作確認
  - [ ] `sf project deploy start --source-dir force-app/main/default/objects/`

## フェーズ2: Apexバックエンド実装

- [ ] Selectorクラスの実装（データアクセス層）
  - [ ] {FeatureName}Selector.cls を作成
  - [ ] SOQLクエリメソッドを実装
  - [ ] FLS/CRUD権限チェックを実装
- [ ] Serviceクラスの実装（ビジネスロジック層）
  - [ ] {FeatureName}Service.cls を作成
  - [ ] ビジネスロジックメソッドを実装
- [ ] Controllerクラスの実装（UIアダプター層）
  - [ ] {FeatureName}Controller.cls を作成
  - [ ] @AuraEnabledメソッドを実装
  - [ ] エラーハンドリング（AuraHandledException）を実装
- [ ] Apexトリガーの実装（該当する場合）
  - [ ] {ObjectName}Trigger.trigger を作成
  - [ ] {ObjectName}TriggerHandler.cls を作成

## フェーズ3: Apexテスト実装

- [ ] テストデータファクトリの作成（共通テストデータが必要な場合）
  - [ ] TestDataFactory.cls を作成/更新
- [ ] Selectorテストの実装
  - [ ] {FeatureName}SelectorTest.cls を作成
  - [ ] 正常系/異常系のテストケースを実装
- [ ] Serviceテストの実装
  - [ ] {FeatureName}ServiceTest.cls を作成
  - [ ] 正常系/異常系/バルクのテストケースを実装
- [ ] Controllerテストの実装
  - [ ] {FeatureName}ControllerTest.cls を作成
  - [ ] @AuraEnabledメソッドのテストケースを実装
- [ ] トリガーテストの実装（該当する場合）
  - [ ] {ObjectName}TriggerHandlerTest.cls を作成
- [ ] テストカバレッジ確認
  - [ ] `sf apex run test --code-coverage --result-format human`
  - [ ] 75%以上のカバレッジを確認

## フェーズ4: LWCコンポーネント実装

- [ ] メインコンポーネントの実装
  - [ ] {componentName}.html を作成
  - [ ] {componentName}.js を作成（@wire / imperative呼び出し）
  - [ ] {componentName}.css を作成（該当する場合）
  - [ ] {componentName}.js-meta.xml を作成（targets設定）
- [ ] 子コンポーネントの実装（該当する場合）
  - [ ] {childComponentName} を作成
  - [ ] 親子間のデータ連携（属性バインディング / CustomEvent）を実装
- [ ] LWC Jestテストの実装
  - [ ] {componentName}.test.js を作成
  - [ ] Apexメソッドのモックを設定
  - [ ] 主要な表示/操作のテストケースを実装
  - [ ] `npm test` で全テストがパスすることを確認

## フェーズ5: 配置・権限設定

- [ ] Lightningページへのコンポーネント配置
  - [ ] flexipage-meta.xml を作成/更新
- [ ] 権限セットの設定（該当する場合）
  - [ ] permissionset-meta.xml を作成/更新
  - [ ] オブジェクト/フィールドへのアクセス権限を設定

## フェーズ6: 品質チェック

- [ ] LWCテストの全件実行
  - [ ] `npm test`（Salesforce/ディレクトリで実行）
- [ ] ESLintチェック
  - [ ] `npm run lint`（Salesforce/ディレクトリで実行）
- [ ] Orgへのデプロイ検証（Dry Run）
  - [ ] `sf project deploy start --dry-run --source-dir force-app/ --wait 10`
  - [ ] デプロイ検証が成功することを確認

## フェーズ7: Orgデプロイ・検証

- [ ] Orgへの本番デプロイ
  - [ ] `sf project deploy start --source-dir force-app/ --test-level RunLocalTests --wait 10`
  - [ ] デプロイ成功を確認
- [ ] Apexテスト実行 + カバレッジ確認
  - [ ] `sf apex run test --code-coverage --result-format human --wait 10`
  - [ ] 全テストがパスすることを確認
  - [ ] カバレッジ75%以上を確認
- [ ] 権限セットの割り当て（該当する場合）
  - [ ] `sf org assign permset --name {PermissionSetName} --target-org {OrgAlias}`

## フェーズ8: ドキュメント更新

- [ ] セットアップ手順書の更新
  - [ ] 今回の実装で必要なSalesforce画面設定を洗い出す
  - [ ] `docs/setup-guide.md` に手順を追記する（権限セット、Lightningページ有効化、フィールド履歴管理、マスタデータ等）
  - [ ] 確認チェックリストに項目を追加する
- [ ] 永続ドキュメントの更新（必要に応じて）
  - [ ] `docs/functional-design.md` の該当セクション更新
  - [ ] `docs/architecture.md` の該当セクション更新
- [ ] 実装後の振り返り（このファイルの下部に記録）

---

## 実装後の振り返り

### 実装完了日
{YYYY-MM-DD}

### 計画と実績の差分

**計画と異なった点**:
- {計画時には想定していなかった技術的な変更点}
- {実装方針の変更とその理由}

**新たに必要になったタスク**:
- {実装中に追加したタスク}
- {なぜ追加が必要だったか}

**技術的理由でスキップしたタスク**（該当する場合のみ）:
- {タスク名}
  - スキップ理由: {具体的な技術的理由}
  - 代替実装: {何に置き換わったか}

**⚠️ 注意**: 「時間の都合」「難しい」などの理由でスキップしたタスクはここに記載しないこと。全タスク完了が原則。

### Salesforce固有の学び

**ガバナリミット関連**:
- {SOQLクエリ数、DML数に関する知見}

**セキュリティ関連**:
- {FLS、CRUD、Sharing設定に関する知見}

**テスト関連**:
- {テストデータ作成、カバレッジに関する知見}

### 学んだこと

**技術的な学び**:
- {実装を通じて学んだ技術的な知見}
- {新しく使った技術やパターン}

**プロセス上の改善点**:
- {タスク管理で良かった点}
- {ステアリングファイルの活用方法}

### 次回への改善提案
- {次回の機能追加で気をつけること}
- {より効率的な実装方法}
- {タスク計画の改善点}
