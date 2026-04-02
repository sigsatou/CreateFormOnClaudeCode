---
description: ドキュメント(docs/)に基づいてSalesforceプロジェクト全体のMVPを実装する
---

# プロジェクト実装 (MVP全体の一括実装)

**重要:** このワークフローは、`docs/`配下の永続ドキュメント（PRD、機能設計書、アーキテクチャ設計書等）に基づいて、MVP全体を一括で実装します。各ステップは完了後、ただちに次のステップへ移行してください。

**前提条件:**
- `/setup-project` が完了済みで、以下の6つのドキュメントが存在すること
  - `docs/product-requirements.md`
  - `docs/functional-design.md`
  - `docs/architecture.md`
  - `docs/repository-structure.md`
  - `docs/development-guidelines.md`
  - `docs/glossary.md`

---

## ステップ0: Salesforce Org認証

最初に以下のコマンドを実行し、Salesforce Orgにログインする:

```bash
sf org login sfdx-url --sfdx-url-file MyAgentforce1_auth_url.txt --alias MyAgentforce1 --set-default
```

## ステップ1: 準備とコンテキスト確立

### 1-1: ドキュメントの存在確認

```bash
ls docs/product-requirements.md docs/functional-design.md docs/architecture.md docs/repository-structure.md docs/development-guidelines.md docs/glossary.md
```

6ファイル全てが存在しない場合はエラーとし、`/setup-project`の実行を案内して終了する。

### 1-2: Salesforce環境の確認

```bash
sf version
sf org display 2>/dev/null
```

Org接続が確認できない場合は警告を表示するが、ローカル実装は続行可能とする。

### 1-3: Gitブランチの準備

`Skill('git-ops')`を**Syncモード**で実行し、mainブランチを最新化する。
`Skill('git-ops')`を**Branchモード**で実行し、`mvp/[日付]`ブランチを作成する。

### 1-4: ステアリングディレクトリの作成

- 日付: `[現在の日付をYYYYMMDD形式で取得]`
- ステアリングディレクトリパス: `.steering/[日付]-implement-mvp/`

以下の3つの空ファイルを作成する:
- `.steering/[日付]-implement-mvp/requirements.md`
- `.steering/[日付]-implement-mvp/design.md`
- `.steering/[日付]-implement-mvp/tasklist.md`

## ステップ2: 全ドキュメントの精読と実装スコープの確定

### 2-1: 永続ドキュメントの全読み込み

以下の全ドキュメントを読み込み、プロジェクト全体像を把握する:

1. `docs/product-requirements.md` → MVP機能一覧（P0の機能を特定）
2. `docs/functional-design.md` → Agent Script設計、Apexクラス設計、LWC設計、データモデル、ユースケース
3. `docs/architecture.md` → レイヤー構造、技術選定、ガバナリミット計画、セキュリティ方針
4. `docs/repository-structure.md` → ファイル配置規則、命名規則
5. `docs/development-guidelines.md` → コーディング規約、テスト戦略
6. `docs/glossary.md` → 用語定義

**注意**: PRDの技術スタックに応じて、実装対象はAgent Script（.agentファイル）、Apex、LWC、またはこれらの組み合わせとなる。Agent Scriptが実装対象に含まれる場合は、`Skill('agent-script')`を参照して構文・規約を確認すること。

### 2-2: 実装スコープの確定

PRDから **P0（必須）の機能のみ** を実装対象として抽出する。

**スコープ確定ルール:**
- P0の機能: 実装する
- P1/P2の機能: 実装しない（Post-MVP）
- PRDの「スコープ外」に記載された項目: 実装しない

### 2-3: 既存実装の確認

```bash
# 既存のAgent Script定義（aiAuthoringBundles）
ls Salesforce/force-app/main/default/aiAuthoringBundles/*/*.agent 2>/dev/null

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

既存メタデータを把握し、重複や競合を防ぐ。

### 2-4: ユーザーへの実装スコープ確認

抽出した実装スコープをユーザーに提示し、**承認を得てから次へ進む**:

```
「以下のスコープでMVP実装を開始します。確認してください。

■ 実装対象（P0機能）:
  - [機能ID]: [機能名] - [概要]
  - [機能ID]: [機能名] - [概要]
  - ...

■ 作成予定のメタデータ:
  - Agent Script: [.agentファイル一覧]（該当する場合）
  - Apexクラス: [クラス一覧]（該当する場合）
  - LWCコンポーネント: [コンポーネント一覧]（該当する場合）
  - カスタムメタデータ: [CMDT一覧]（該当する場合）
  - 権限セット: [権限セット一覧]

■ スコープ外（今回実装しない）:
  - [P1/P2機能やスコープ外項目]

承認いただけたら実装を開始します。」
```

**承認されるまでステップ3に進まないこと。**

## ステップ3: ステアリングファイルの生成

### 3-1: requirements.md の作成

`Skill('steering')`を**計画モード**で使用し、MVPの全P0機能を包含するrequirements.mdを作成する。

**requirements.mdに含める内容:**
- PRDのP0機能を全て列挙
- 各機能の受け入れ条件をPRDから転記
- 対象オブジェクト・メタデータを機能設計書から転記
- 非機能要件（ガバナリミット、テストカバレッジ、セキュリティ）をアーキテクチャ設計書から転記

### 3-2: design.md の作成

機能設計書とアーキテクチャ設計書を統合し、実装レベルのdesign.mdを作成する。

**design.mdに含める内容:**
- アーキテクチャ概要（レイヤー構造図）
- Agent Script設計（トピック構成、対話フロー、変数設計、遷移/委任パターン）※該当する場合
- Apexクラス設計（全Controller/Service/Selector/Wrapperの詳細）※該当する場合
- LWCコンポーネント設計（プロパティ、メソッド、Apex呼び出し）※該当する場合
- オブジェクト/メタデータ設計（フィールド定義、CMDT定義）※該当する場合
- データフロー（全ユースケースのシーケンス）
- エラーハンドリング戦略
- テスト戦略（Agent Script構文バリデーション + 対話シナリオテスト + Apexテスト + LWC Jest）
- セキュリティ考慮事項
- ガバナリミット考慮事項

### 3-3: tasklist.md の作成

**最重要**: ドキュメントの内容に基づき、以下の8フェーズ構成で詳細なtasklist.mdを作成する。

**タスク作成ルール:**
- 機能設計書の全Agent Script・全Apexクラス・全LWCコンポーネントをタスク化する
- Agent Scriptは.agentファイル単位でタスク化し、トピックごとにサブタスクとする
- 各Apexクラスの全メソッドを個別タスクまたはサブタスクとして記載する
- テストクラスは対象クラスごとに個別タスクとする
- メタデータ（オブジェクト、CMDT、権限セット、Flexipage）を個別タスクとする
- **実装順序はレイヤー依存を厳守**: メタデータ → Agent Script → Selector → Service → Controller → LWC

**フェーズ構成（該当するフェーズのみ使用）:**
1. **フェーズ1: メタデータ・データ基盤** - カスタムメタデータ型、カスタムフィールド、Orgデプロイ
2. **フェーズ2: Agent Script実装** - aiAuthoringBundles配下に.agentファイルとbundle-meta.xmlを作成（config → variables → system → start_agent → topics）。`Skill('agent-script')`の構文ガイド（デプロイ手順含む）に従って実装し、`Skill('agent-script-docs')`でREADME・フロー図を作成する
3. **フェーズ3: Apexバックエンド実装** - Selector → Service → Controller → Wrapper（依存順）
4. **フェーズ4: Apexテスト実装** - 各クラスのテスト + カバレッジ確認
5. **フェーズ5: LWCコンポーネント実装** - メインコンポーネント + Jestテスト
6. **フェーズ6: 配置・権限設定** - Flexipage、権限セット
7. **フェーズ7: 品質チェック** - Agent Script構文バリデーション、LWCテスト、ESLint、Dry Runデプロイ検証
8. **フェーズ8: Orgデプロイ・検証** - 本番デプロイ（RunLocalTests）、Apexテスト+カバレッジ確認、権限セット割り当て
9. **フェーズ9: ドキュメント更新** - 永続ドキュメントの更新、振り返り

**このステップが正常に完了したら、決して停止せず、ただちにステップ3.5に進むこと。**

## ステップ3.5: 計画ファイルのcommit

`Skill('git-ops')`を**Checkpointモード**で実行し、steering filesをcommitする。
- コミットメッセージ: `[plan] implement-mvp: steering files作成`
- 対象: `.steering/[日付]-implement-mvp/` 配下の全ファイル

**このステップが正常に完了したら、決して停止せず、ただちにステップ4に進むこと。**

## ステップ4: 実装ループ (tasklist.mdの完全消化)

**このステップは、`tasklist.md`の全タスクが `[x]` になるまで自動で繰り返されるループ処理です。**

**ループ開始:**

1. タスクリストの読み込み:
  - `.steering/[日付]-implement-mvp/tasklist.md`ファイルを読み込む。

2. 進捗の確認:
  - ファイル内に未完了タスク (`[ ]`) が存在するか確認する。
  - **もし未完了タスクが存在しない場合:** この実装ループは完了とみなし、ただちに**ステップ5**へ進む。
  - **もし未完了タスクが存在する場合:** 次の処理（3. タスクの実行）に進む。

3. タスクの実行:
  - `tasklist.md`の**先頭にある未完了タスク**を1つ特定する。
  - そのタスクを完了させるために必要な実装作業を実行する。
  - `Skill('steering')`を**実装モード**で使用する。
  - `Skill('development-guidelines')`のコーディング規約を常に遵守する。
  - **機能設計書 (`docs/functional-design.md`) のクラス設計・メソッド設計に忠実に実装する。**
  - **アーキテクチャ設計書 (`docs/architecture.md`) のレイヤー構造・セキュリティ方針を遵守する。**

  **Agent Script実装ルール（.agentファイルが対象の場合）:**
  - `Skill('agent-script')`をロードし、構文リファレンスに従って実装する
  - ブロック順序を厳守: config → variables → system → connections → knowledge → language → start_agent → topics
  - `AgentforceServiceAgent`タイプの場合、configに`default_agent_user`を必ず設定する（OrgのEinsteinServiceAgent Userを指定）
  - `.agent`ファイルは`aiAuthoringBundles/<BundleName>/`に配置し、`bundle-meta.xml`（`<bundleType>AGENT</bundleType>`のみ）を併設する
  - `Skill('agent-script')`のValidation Checklistで構文バリデーションを実施する
  - `Skill('agent-script-docs')`に従ってREADMEとMermaidフロー図を作成する
  - 機能設計書のトピック設計・対話フロー・変数設計に忠実に実装する

  **Salesforce固有の実装ルール（Apex/LWCが対象の場合）:**
  - Apexクラスには必ず`.cls-meta.xml`を作成する
  - LWCコンポーネントには必ず`.js-meta.xml`を作成する（targets設定含む）
  - SOQLクエリには`WITH SECURITY_ENFORCED`を付与する
  - 全Apexクラスは`with sharing`で宣言する（明示的な理由がある場合のみ`without sharing`）
  - @AuraEnabledメソッドでは例外をAuraHandledExceptionに変換する
  - SOQLはSelectorクラスに集約し、ループ内SOQLを禁止する
  - DMLはリストに貯めて一括実行する
  - ConnectApiの呼び出しはTest.isRunningTest()でテスト時にスキップする

4. タスクリストの更新:
  - 実行したタスクが完了したら、`Edit`ツールを使用して`tasklist.md`を更新し、該当タスクを `[ ]` から `[x]` に変更する。

5. ループ継続:
  - **ステップ4の先頭 (1. タスクリストの読み込み) に戻り、処理を繰り返す。**

---
### ※ 実装ループ内の例外処理ルール ※

- **ルールA: タスクが大きすぎる場合**
  - **対処法:** 現在のタスクをより小さな複数のサブタスクに分割する。`Edit`ツールを使い、元のタスクを削除し、その場所に新しいサブタスク（`[ ]`付き）を挿入する。その後、ループを継続する。

- **ルールB: 技術的理由でタスクが不要になった場合**
  - **条件:** 実装方針の変更、アーキテクチャの変更、依存関係の変更など、明確な技術的理由がある場合にのみ適用。
  - **対処法:** `Edit`ツールを使い、該当タスクを `[x] ~~タスク名~~ (理由: [具体的な技術的理由を簡潔に記述])` の形式で更新する。その後、ループを継続する。

- **ルールC: Salesforceメタデータのデプロイエラーが発生した場合**
  - **対処法:** エラーメッセージを分析し、メタデータ定義（XML）またはApexコードを修正する。よくあるエラー:
    - API名の重複 → 名前を変更
    - 依存メタデータの不足 → 必要なメタデータを先に作成
    - APIバージョンの不整合 → `-meta.xml`のバージョンを統一（sfdx-project.jsonのsourceApiVersionに合わせる）
    - ConnectApiのテストエラー → `Test.isRunningTest()`による分岐を追加
  - 修正後、ループを継続する。

- **ルールD: フェーズ間のデプロイ検証**
  - フェーズ1（メタデータ）完了後: `sf project deploy start --source-dir force-app/ --dry-run`で検証
  - フェーズ2（Agent Script）完了後: `sf agent validate authoring-bundle`で構文バリデーション実施
  - フェーズ3-4（Apex）完了後: `sf apex run test --code-coverage --result-format human`で検証
  - フェーズ7（品質チェック）: Agent Script構文バリデーション、LWCテスト、ESLint、Dry Runデプロイ検証をtasklist.md内で実行
  - フェーズ8（Orgデプロイ・検証）: 本番デプロイ、Apexテスト+カバレッジ確認をtasklist.md内で実行
  - 検証でエラーが出た場合はその場で修正してからループを継続する。

- **ルールE: フェーズ完了時のGit commit**
  - 各フェーズの全タスクが`[x]`になったら、`Skill('git-ops')`を**Checkpointモード**で実行する。
  - コミットメッセージ: `[impl] implement-mvp/phase[N]: [フェーズ名]完了`
  - 例: `[impl] implement-mvp/phase1: メタデータ・データ基盤完了`
  - commitはフェーズ間のデプロイ検証（ルールD）の**後**に実行する。

- **❌ 絶対禁止の行為:**
  - 未完了タスクを「後でやる」「別タスクにする」などの理由で意図的にスキップすること。
  - 理由なく未完了タスクを放置してループを終了させること。
  - ドキュメントの設計を無視して独自の実装方針で進めること。
  - ユーザーに判断を仰ぐこと（例外処理ルールで対応する）。

---

## ステップ5: 実装検証 (サブエージェント起動)

1. `tasklist.md`の全タスクが完了したことを最終確認する。
2. `Task`ツールを使用し、`implementation-validator`サブエージェントを起動して品質を検証する。
  - `subagent_type`: "implementation-validator"
  - `description`: "MVP implementation quality validation"
  - `prompt`:
    ```
    MVPの全実装の品質を検証してください。

    ## 実装対象
    Salesforce/force-app/main/default/ 配下の全ての変更ファイル

    ## 検証の参照ドキュメント
    - docs/functional-design.md（設計との整合性）
    - docs/architecture.md（アーキテクチャとの整合性）
    - docs/development-guidelines.md（コーディング規約との整合性）
    - docs/repository-structure.md（命名規則・配置規則との整合性）

    ## 重点検証項目
    1. Agent Script構文バリデーション（ブロック順序、命名規則、変数定義、トランジション構文）※該当する場合
    2. Agent Scriptの機能設計書との一致（トピック設計、対話フロー、変数設計）※該当する場合
    3. Apexレイヤー構造（Controller→Service→Selector）の依存ルール遵守 ※該当する場合
    4. 命名規則（Agent Script: snake_case、Apex: PascalCase+サフィックス、LWC: camelCase+プレフィックス）
    5. FLS/CRUDセキュリティ（WITH SECURITY_ENFORCED、with sharing）※該当する場合
    6. ガバナリミット対策（ループ内SOQL/DML禁止、LIMIT句）※該当する場合
    7. バルク処理対応（200件以上のレコード処理）※該当する場合
    8. テストカバレッジ（全クラスのテストクラス存在確認）※該当する場合
    9. 機能設計書のクラス設計・メソッド設計との一致
    ```

3. サブエージェントの指摘事項がある場合は修正を実施する。

**このステップが正常に完了したら、決して停止せず、ただちにステップ6に進むこと。**

## ステップ6: 自動テストとデプロイ検証

以下のテストを順番に実行し、全てパスすることを確認する。

### 6-1: Agent Script構文バリデーション（該当する場合）

Agent Script（.agentファイル）が実装対象に含まれる場合、以下を実施する:

**CLIバリデーション（必須）:**
```bash
sf agent validate authoring-bundle --api-name <BundleName> --target-org <OrgAlias>
```

**手動チェックリスト（`Skill('agent-script')`のValidation Checklistに従う）:**
- ブロック順序（config → variables → system → start_agent → topics）
- 必須要素の存在（config, system, start_agent, 1つ以上のtopic）
- `AgentforceServiceAgent`タイプの場合、configに`default_agent_user`が設定されている
- 変数定義（mutableにデフォルト値、Booleanの大文字True/False）
- 命名規則（snake_case、英字始まり、最大80文字）
- トランジション構文の使い分け（reasoning.actions内は`@utils.transition to`、directive内は`transition to`）
- スロットフィリング構文（LLMスロットは`...`、変数バインドは`@variables.xxx`）

### 6-2: Apexテスト実行（該当する場合）
```bash
cd Salesforce && sf apex run test --code-coverage --result-format human --wait 10
```
- 全テストがパスすることを確認
- カバレッジが75%以上であることを確認
- カバレッジ不足の場合はテストケースを追加

### 6-3: LWC Jestテスト実行（該当する場合）
```bash
cd Salesforce && npm test
```
- 全テストがパスすることを確認
- 失敗した場合はテストまたは実装を修正

### 6-4: ESLintチェック（該当する場合）
```bash
cd Salesforce && npm run lint
```
- エラーがないことを確認
- エラーがある場合は修正

### 6-5: Orgへのデプロイ検証（Dry Run）
```bash
cd Salesforce && sf project deploy start --dry-run --source-dir force-app/ --wait 10
```
- デプロイ検証が成功することを確認
- 失敗した場合はエラーを分析し修正

### エラー発生時の対処
いずれかのステップでエラーが発生した場合は、問題を分析し、修正コードを生成・適用してから、再度該当ステップから実行する。全てのステップがパスするまで繰り返す。

## ステップ6.5: テスト通過のcommit

`Skill('git-ops')`を**Checkpointモード**で実行し、テスト通過状態をcommitする。
- コミットメッセージ: `[test] implement-mvp: 全テスト通過`

**このステップが正常に完了したら、決して停止せず、ただちにステップ7に進むこと。**

## ステップ7: Orgデプロイと動作確認

### 7-1: 本番デプロイ

Org接続が確認できている場合のみ実行:

**標準メタデータのデプロイ（Apex、LWC、権限セット等）:**
```bash
cd Salesforce && sf project deploy start --source-dir force-app/ --test-level RunLocalTests --wait 10
```

**Agent Scriptのデプロイ（該当する場合）:**
Agent Script（.agentファイル）は`sf project deploy`ではデプロイされないため、別途実行する:
```bash
# 各aiAuthoringBundleに対して実行
sf agent publish authoring-bundle --api-name <BundleName> --target-org <OrgAlias>
sf agent activate --api-name <BundleName> --target-org <OrgAlias>
```

### 7-2: 権限セットの割り当て

デプロイ成功後、必要な権限セットを割り当てる:

```bash
sf org assign permset --name [権限セット名] --target-org [Orgエイリアス]
```

### 7-3: ユーザーへの動作確認依頼

```
「Orgへのデプロイが完了しました。以下の動作確認をお願いします:

■ 確認手順:
  1. [LWCコンポーネントの配置先ページ]を開く
  2. [主要ユースケース1の操作手順]
  3. [主要ユースケース2の操作手順]

■ 確認ポイント:
  - [ ] [確認項目1]
  - [ ] [確認項目2]
  - [ ] [確認項目3]

問題があればお知らせください。」
```

**デプロイできない場合（Org未接続等）はスキップし、ステップ8に進む。**

## ステップ8: 振り返りとドキュメント更新

### 8-1: 振り返り

`Skill('steering')`を**振り返りモード**で実行し、`tasklist.md`に申し送り事項を記載する:
- 実装完了日
- 計画と実績の差分
- Salesforce固有の学び（ガバナリミット、セキュリティ、テスト関連）
- 次回への改善提案

### 8-2: セットアップ手順書の更新

`docs/setup-guide.md`を更新する:
- 今回の実装で必要なSalesforce画面設定（権限セット割り当て、Lightningページ有効化、フィールド履歴管理、カスタムメタデータ確認、マスタデータ投入等）を追記する
- 確認チェックリストに項目を追加する
- 更新履歴に記録を追加する

### 8-3: ユーザ操作マニュアルの生成

`Skill('user-manual')` を**モード1（全体生成）**で使用し、`docs/user-manual.md` を作成する:
- PRDのP0機能を全てカバーする操作マニュアルを生成
- ロール別クイックスタート、機能別操作ガイド、FAQ、用語集を含む
- 操作手順は機能設計書のユースケースおよび実装コードに基づいて記述
- ユーザーに構成を提示し、承認を得てから生成する

### 8-4: 永続ドキュメントの更新

実装中に設計と異なった点や新たに判明した事項がある場合、`docs/`内の関連する永続ドキュメントを更新する:
- 機能設計書: 実装と設計の差分を反映
- アーキテクチャ設計書: ガバナリミットの実測値等を反映
- 用語集: 新たに追加された概念があれば追加

### 8-5: Git commit + push手順案内

1. `Skill('git-ops')`を**Checkpointモード**で実行し、振り返りをcommitする。
   - コミットメッセージ: `[retro] implement-mvp: 振り返り記録`
2. `Skill('git-ops')`を**Notifyモード**で実行し、push手順をユーザーに案内する。
   - **pushは自動実行しない。** ユーザーが手動で行う。

### 8-6: 完了報告

```
「MVP実装が完了しました!

■ 実装結果サマリー:
  - 実装した機能: [P0機能の一覧]
  - 作成ファイル数: Apex [n]件、LWC [n]件、メタデータ [n]件、テスト [n]件
  - テストカバレッジ: [n]%
  - デプロイ状態: [成功 / 未デプロイ（Org未接続）]

■ ステアリングファイル:
  - .steering/[日付]-implement-mvp/requirements.md
  - .steering/[日付]-implement-mvp/design.md
  - .steering/[日付]-implement-mvp/tasklist.md

■ 次のステップ:
  - P1機能の追加: /add-feature [機能名]
  - ドキュメントレビュー: /review-docs [パス]
  - コードの修正: 普通に会話で依頼してください」
```

## 完了条件

このワークフローは、以下の全ての条件を満たした時点で完了となる:

- ステップ2: ユーザーが実装スコープを承認している
- ステップ4: `tasklist.md`の全てのタスクが完了状態（`[x]`または正当な理由でスキップ）になっている
- ステップ5: `implementation-validator`サブエージェントの検証をパスする
- ステップ6-1: Agent Script構文バリデーションをパスしている（該当する場合）
- ステップ6-2: Apexテストが全件パスし、カバレッジ75%以上を達成している（該当する場合）
- ステップ6-3: LWC Jestテストが全件パスしている（該当する場合）
- ステップ6-4: ESLintエラーがない（該当する場合）
- ステップ6-5: Orgへのデプロイ検証（Dry Run）が成功している
- ステップ8: `tasklist.md`に振り返りが記載されている

この完了条件を満たすまで、自律的に思考し、問題解決を行い、作業を継続すること。
