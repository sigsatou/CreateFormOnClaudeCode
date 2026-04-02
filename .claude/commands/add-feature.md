---
description: 新機能を既存パターンに従って、完全に無停止で実装する
---

# 新機能の追加 (完全自動実行モード)

**重要:** このワークフローは、ユーザーの介入なしに、開始から完了まで完全に自動で実行されるように設計されています。各ステップは完了後、ただちに次のステップへ移行してください。思考の途中でユーザーに確認を求めたり、作業を中断したりしないでください。

**引数:** 機能名 (例: `/add-feature 停滞商談アラート`)

---

## ステップ1: 準備とコンテキスト設定

1. 現在のタスクコンテキストを確立する:
  - 機能名: `[引数で与えられた機能名]`
  - 日付: `[現在の日付をYYYYMMDD形式で取得]`
  - ステアリングディレクトリパス: `.steering/[日付]-[機能名]/`
2. `Skill('git-ops')`を**Syncモード**で実行し、mainブランチを最新化する。
3. `Skill('git-ops')`を**Branchモード**で実行し、`feature/[日付]-[機能名]`ブランチを作成する。
4. 上記ステアリングディレクトリを作成する。
5. 以下の3つの空ファイルを作成する:
  - `[ステアリングディレクトリパス]/requirements.md`
  - `[ステアリングディレクトリパス]/design.md`
  - `[ステアリングディレクトリパス]/tasklist.md`

## ステップ2: プロジェクト理解

1. `CLAUDE.md`を読み、プロジェクトの全体像を把握する。
2. `docs/`ディレクトリ内の永続ドキュメントを確認し、関連する設計思想やアーキテクチャを理解する:
   - `docs/product-requirements.md` - PRD
   - `docs/functional-design.md` - 機能設計書
   - `docs/architecture.md` - アーキテクチャ設計書
   - `docs/repository-structure.md` - リポジトリ構造定義書
   - `docs/development-guidelines.md` - 開発ガイドライン
   - `docs/glossary.md` - 用語集

## ステップ3: 既存パターンの調査

1. Grepツールを使用し、機能名に関連するキーワードでSalesforceソースコードを検索する。
  ```
  Grep('[機能に関連するキーワード]', 'Salesforce/force-app/')
  ```
2. 既存のAgent Script、Apexクラス、LWCコンポーネント、トリガー、オブジェクト定義のパターンを確認する:
  ```
  Glob('Salesforce/force-app/main/default/aiAuthoringBundles/*/*.agent')
  Glob('Salesforce/force-app/main/default/classes/*.cls')
  Glob('Salesforce/force-app/main/default/lwc/*/*.js')
  Glob('Salesforce/force-app/main/default/triggers/*.trigger')
  Glob('Salesforce/force-app/main/default/objects/*')
  ```
3. 検索結果を分析し、既存の実装パターン、命名規則（Agent Script: snake_case、Apexサフィックス、LWCプレフィックス等）を特定する。

## ステップ4: 計画フェーズ (ステアリングファイルの自動生成)

1. `Skill('steering')`を**計画モード**で実行し、ステップ1で作成した3つのファイル (`requirements.md`, `design.md`, `tasklist.md`) の内容を生成する。
2. 計画時に以下のSalesforce固有の観点を必ず含める:
   - Agent Script設計（トピック構成、対話フロー、変数設計、遷移/委任パターン）※該当する場合
   - Apexレイヤー構造（Controller → Service → Selector/Domain）
   - LWCコンポーネント構成（親子関係、イベント通信）
   - オブジェクト/メタデータ定義（カスタムオブジェクト__c、カスタムメタデータ__mdt、カスタムフィールド__c）
   - セキュリティ（FLS、CRUD、with sharing）
   - ガバナリミット考慮（SOQL/DML制限）
   - テスト戦略（Agent Script CLIバリデーション、Apexテスト75%カバレッジ、LWC Jestテスト）
3. **このステップが正常に完了したら、決して停止せず、ただちにステップ4.5に進むこと。**

## ステップ4.5: 計画ファイルのcommit

`Skill('git-ops')`を**Checkpointモード**で実行し、steering filesをcommitする。
- コミットメッセージ: `[plan] [機能名]: steering files作成`
- 対象: `.steering/[日付]-[機能名]/` 配下の全ファイル

**このステップが正常に完了したら、決して停止せず、ただちにステップ5に進むこと。**

## ステップ5: 実装ループ (tasklist.mdの完全消化)

**このステップは、`tasklist.md`の全タスクが `[x]` になるまで自動で繰り返されるループ処理です。**
**このステップが正常に完了したら、決して停止せず、ただちにステップ6に進むこと。**

**ループ開始:**

1. タスクリストの読み込み:
  - `[ステアリングディレクトリパス]/tasklist.md`ファイルを読み込む。

2. 進捗の確認:
  - ファイル内に未完了タスク (`[ ]`) が存在するか確認する。
  - **もし未完了タスクが存在しない場合:** この実装ループは完了とみなし、ただちに**ステップ6**へ進む。
  - **もし未完了タスクが存在する場合:** 次の処理（3. タスクの実行）に進む。

3. タスクの実行:
  - `tasklist.md`の**先頭にある未完了タスク**を1つ特定する。
  - そのタスクを完了させるために必要な実装作業を実行する。
  - `Skill('steering')`を**実装モード**で使用する。
  - `Skill('development-guidelines')`のコーディング規約を常に遵守する。
  - **Agent Script実装ルール（.agentファイルが対象の場合）:**
    - `Skill('agent-script')`をロードし、構文リファレンス（デプロイ手順含む）に従って実装する
    - ブロック順序を厳守: config → variables → system → connections → knowledge → language → start_agent → topics
    - `AgentforceServiceAgent`タイプの場合、configに`default_agent_user`を必ず設定する（OrgのEinsteinServiceAgent Userを指定）
    - `.agent`ファイルは`aiAuthoringBundles/<BundleName>/`に配置し、`bundle-meta.xml`（`<bundleType>AGENT</bundleType>`のみ）を併設する
    - `Skill('agent-script')`のValidation Checklistで構文バリデーションを実施する
    - `Skill('agent-script-docs')`に従ってREADMEとMermaidフロー図を作成する
    - 機能設計書のトピック設計・対話フロー・変数設計に忠実に実装する
  - **Salesforce固有の実装注意事項（Apex/LWCが対象の場合）:**
    - Apexクラスには必ず`.cls-meta.xml`を作成する
    - LWCコンポーネントには必ず`.js-meta.xml`を作成する（targets設定含む）
    - SOQLクエリには`WITH SECURITY_ENFORCED`を付与する
    - Controllerクラスは`with sharing`で宣言する
    - @AuraEnabledメソッドでは例外をAuraHandledExceptionに変換する

4. タスクリストの更新:
  - 実行したタスクが完了したら、`Edit`ツールを使用して`tasklist.md`を更新し、該当タスクを `[ ]` から `[x]` に変更する。

5. ループ継続:
  - **ステップ5の先頭 (1. タスクリストの読み込み) に戻り、処理を繰り返す。**

---
### ※ 実装ループ内の例外処理ルール ※

実装ループの実行中に以下の状況が発生した場合は、このルールに従って自律的に対処し、ループを継続すること。

- **ルールA: タスクが大きすぎる場合**
  - **対処法:** 現在のタスクをより小さな複数のサブタスクに分割する。`Edit`ツールを使い、元のタスクを削除し、その場所に新しいサブタスク（`[ ]`付き）を挿入する。その後、ループを継続する。

- **ルールB: 技術的理由でタスクが不要になった場合**
  - **条件:** 実装方針の変更、アーキテクチャの変更、依存関係の変更など、明確な技術的理由がある場合にのみ適用。
  - **対処法:** `Edit`ツールを使い、該当タスクを `[x] ~~タスク名~~ (理由: [具体的な技術的理由を簡潔に記述])` の形式で更新する。その後、ループを継続する。

- **ルールC: Salesforceメタデータのデプロイエラーが発生した場合**
  - **対処法:** エラーメッセージを分析し、メタデータ定義（XML）またはApexコードを修正する。よくあるエラー:
    - API名の重複 → 名前を変更
    - 依存メタデータの不足 → 必要なメタデータを先に作成
    - APIバージョンの不整合 → `-meta.xml`のバージョンを統一
  - 修正後、ループを継続する。

- **ルールC2: Agent Scriptのバリデーション/デプロイエラーが発生した場合**
  - **対処法:** `sf agent validate authoring-bundle`のエラーメッセージを分析し、.agentファイルを修正する。よくあるエラー:
    - `default_agent_user is required` → configに`default_agent_user`を追加
    - `値を入力してください: [BundleType]` → `bundle-meta.xml`を`<bundleType>AGENT</bundleType>`のみの最小構成にする
    - ブロック順序エラー → config → variables → system → start_agent → topicsの順に修正
  - 修正後、ループを継続する。

- **ルールD: フェーズ完了時のGit commit**
  - 各フェーズの全タスクが`[x]`になったら、`Skill('git-ops')`を**Checkpointモード**で実行する。
  - コミットメッセージ: `[impl] [機能名]/phase[N]: [フェーズ名]完了`
  - 例: `[impl] add-user-profile/phase2: Apexバックエンド完了`

- **❌ 絶対禁止の行為:**
  - 未完了タスクを「後でやる」「別タスクにする」などの理由で意図的にスキップすること。
  - 理由なく未完了タスクを放置してループを終了させること。
  - ユーザーに判断を仰ぐこと。

---

## ステップ6: 実装検証 (サブエージェント起動)

1. `tasklist.md`の全タスクが完了したことを最終確認する。
2. `Task`ツールを使用し、`implementation-validator`サブエージェントを起動して品質を検証する。
  - `subagent_type`: "implementation-validator"
  - `description`: "Implementation quality validation"
  - `prompt`: "今回実装した `[機能名]` に関する全ての変更点の品質を検証してください。対象ファイルは `[実装したファイルのパスリスト]` です。Agent Script構文バリデーション（ブロック順序、命名規則、変数定義、トランジション構文、default_agent_user設定）、Apexレイヤー構造、命名規則、FLS/CRUDセキュリティ、ガバナリミット対策、バルク処理対応、テストカバレッジを重点的に確認してください。"

**このステップが正常に完了したら、決して停止せず、ただちにステップ7に進むこと。**

## ステップ7: 自動テストとデプロイ検証

以下のテストを順番に実行し、全てパスすることを確認する。該当しないステップはスキップする。

### 7-1: Agent Script構文バリデーション（該当する場合）

Agent Script（.agentファイル）が実装対象に含まれる場合、以下を実施する:

**CLIバリデーション（必須）:**
```bash
sf agent validate authoring-bundle --api-name <BundleName> --target-org <OrgAlias>
```

**手動チェックリスト（`Skill('agent-script')`のValidation Checklistに従う）:**
- ブロック順序（config → variables → system → start_agent → topics）
- `AgentforceServiceAgent`タイプの場合、configに`default_agent_user`が設定されている
- 変数定義（mutableにデフォルト値、Booleanの大文字True/False）
- トランジション構文の使い分け（reasoning.actions内は`@utils.transition to`、directive内は`transition to`）

### 7-2: Apexテスト実行（該当する場合）
```bash
cd Salesforce && sf apex run test --code-coverage --result-format human --wait 10
```
- 全テストがパスすることを確認
- カバレッジが75%以上であることを確認
- カバレッジ不足の場合はテストケースを追加

### 7-3: LWC Jestテスト実行（該当する場合）
```bash
cd Salesforce && npm test
```
- 全テストがパスすることを確認
- 失敗した場合はテストまたは実装を修正

### 7-4: ESLintチェック（該当する場合）
```bash
cd Salesforce && npm run lint
```
- エラーがないことを確認
- エラーがある場合は修正

### 7-5: Orgへのデプロイ検証

**標準メタデータ（Dry Run）:**
```bash
cd Salesforce && sf project deploy start --dry-run --source-dir force-app/ --wait 10
```

**Agent Scriptのデプロイ（該当する場合）:**
Agent Script（.agentファイル）は`sf project deploy`ではデプロイされないため、別途実行する:
```bash
# 各aiAuthoringBundleに対して実行
sf agent publish authoring-bundle --api-name <BundleName> --target-org <OrgAlias>
sf agent activate --api-name <BundleName> --target-org <OrgAlias>
```

### エラー発生時の対処
いずれかのステップでエラーが発生した場合は、問題を分析し、修正コードを生成・適用してから、再度該当ステップから実行する。全てのステップがパスするまで繰り返す。

## ステップ7.5: テスト通過のcommit

`Skill('git-ops')`を**Checkpointモード**で実行し、テスト通過状態をcommitする。
- コミットメッセージ: `[test] [機能名]: 全テスト通過`

**このステップが正常に完了したら、決して停止せず、ただちにステップ8に進むこと。**

## ステップ8: 振り返りとドキュメント更新

1. `Skill('steering')`を**振り返りモード**で実行し、`tasklist.md`に申し送り事項を記載する。
  - 実装完了日
  - 計画と実績の差分
  - 学んだこと（ガバナリミット、セキュリティ、テスト関連の知見含む）
  - 次回への改善提案

2. `docs/setup-guide.md`を更新する:
   - 今回の実装で必要なSalesforce画面設定（権限セット、Lightningページ有効化、フィールド履歴管理、マスタデータ等）を追記する
   - 確認チェックリストに項目を追加する
   - 更新履歴に記録を追加する

3. `docs/user-manual.md`が存在する場合、`Skill('user-manual')`を**モード2（差分更新）**で使用し、今回の機能に関するセクションを追加する:
   - 「機能別操作ガイド」に新機能のセクションを追加
   - 「ロール別クイックスタート」に該当があれば更新
   - 用語集・更新履歴を更新

4. 今回の変更がプロジェクトの基本設計やアーキテクチャに影響を与えるか判断する。

5. 影響がある場合、`docs/`内の関連する永続ドキュメントを`Edit`ツールで更新する。

6. `Skill('git-ops')`を**Checkpointモード**で実行し、振り返りをcommitする。
   - コミットメッセージ: `[retro] [機能名]: 振り返り記録`

7. `Skill('git-ops')`を**Notifyモード**で実行し、push手順をユーザーに案内する。
   - **pushは自動実行しない。** ユーザーが手動で行う。

## 完了条件

このワークフローは、以下の全ての条件を満たした時点で自動的に完了となる。
- ステップ5: `tasklist.md`の全てのタスクが完了状態（`[x]`または正当な理由でスキップ）になっている。
- ステップ6: `implementation-validator`サブエージェントの検証をパスする。
- ステップ7-1: Agent Script構文バリデーション（`sf agent validate authoring-bundle`）をパスしている（該当する場合）。
- ステップ7-2: Apexテストが全件パスし、カバレッジ75%以上を達成している（該当する場合）。
- ステップ7-3: LWC Jestテストが全件パスしている（該当する場合）。
- ステップ7-4: ESLintエラーがない（該当する場合）。
- ステップ7-5: Orgへのデプロイ検証が成功している。
- ステップ8: `tasklist.md`に申し送り事項が記載されている。

この完了条件を満たすまで、自律的に思考し、問題解決を行い、作業を継続すること。
