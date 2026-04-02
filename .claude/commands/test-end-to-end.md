---
description: ユーザーマニュアルに基づくE2Eブラウザテストを実行する
---

# E2Eブラウザテスト

**重要:** このワークフローは、ユーザーの介入なしに、開始から完了まで完全に自動で実行されるように設計されています。各ステップは完了後、ただちに次のステップへ移行してください。

**引数:** シナリオ名（任意）
- 引数なし（デフォルト）: 全シナリオを依存順に一気通貫で実行
- シナリオ名指定: 該当シナリオのみ実行

---

## ステップ0: Salesforce Orgログイン

最初に以下のコマンドを実行し、Salesforce Orgにログインする:

```bash
sf org login sfdx-url --sfdx-url-file MyAgentforce1_auth_url.txt --alias MyAgentforce1 --set-default
```

---

## ステップ1: ナレッジ読込

### 1-1. E2Eテスト技法の読込

`Skill('e2e-testing')` を読み込み、以下を把握する:
- テスト設計の方法論（シナリオ抽出、依存関係設計、前提データ検証）
- Playwright MCP操作の基本パターン
- Salesforce Lightning固有の操作ワークアラウンド（record-picker, checkbox, date-picker, toast）
- エラーハンドリングとリトライ戦略
- レポートフォーマット

### 1-2. テスト対象の操作仕様確認

`docs/user-manual.md` を読み、テストで再現する操作フローを確認する。

---

## ステップ2: テスト計画の作成（tasklist.md生成）

SKILL.md セクション1「テスト設計」の方法論に従い、`docs/user-manual.md` の内容からプロジェクト固有のテスト計画を `.steering/[YYYYMMDD]-e2e-test/tasklist.md` に作成する。

**テンプレート:** `.claude/skills/steering/templates/e2e-tasklist.md` を雛形として使用する。

**生成手順:**

1. **シナリオ抽出**（SKILL.md 1-1）: user-manual.md のロール別操作フローからテストシナリオを一覧化する
2. **依存関係設計**（SKILL.md 1-2）: 業務フロー上の依存チェーンとSKIPルールを定義する
3. **前提データ特定**（SKILL.md 1-3）: 各シナリオに必要なオブジェクト・レコードをSOQLクエリとして定義する
4. **シナリオ詳細手順**: テンプレートのシナリオセクションに従い、各シナリオについて以下を記載する
   - 目的、前提条件
   - ページ遷移先（FlexiPage API名）
   - フォーム入力手順（フィールドごとの操作方法、使用するSKILL.mdセクション番号）
   - 検証トーストメッセージ
5. **判定ルール**: シナリオ別の検証トースト→PASS判定マッピング

---

## ステップ3: シナリオ選択

引数が指定されている場合はそのシナリオのみ実行する。引数なしの場合は tasklist.md に定義された依存順序で全シナリオを実行する。

---

## ステップ4: 前提データ確認

tasklist.md の「前提データ確認」セクションに記載されたSOQLクエリを実行し、テストに必要なデータの存在を確認する。

不足データがある場合、そのシナリオを「SKIP（前提データ不足）」としてレポートに記録し、実行可能なシナリオのみ進める。

---

## ステップ5: 環境準備（ログイン）

SKILL.md セクション2「Salesforce環境準備」に従い、以下を実行する:

1. `mcp__playwright__browser_install()` でブラウザ確認
2. `sf org open --url-only` でログインURL取得
3. `browser_navigate` でSalesforceにアクセス
4. `browser_snapshot()` でホーム画面を確認

---

## ステップ6: シナリオ実行

tasklist.md の各シナリオ手順に従い、SKILL.md の技法を適用して実行する。

**操作ルール（SKILL.mdより）:**
- 各操作後に `browser_wait_for(time=2)` を挟み、非同期レンダリングに対応する
- 操作対象の要素は必ず `browser_snapshot()` で `ref` を取得してから操作する
- `lightning-record-picker` の操作: SKILL.md セクション4-1に従う
- **SLDSチェックボックス** の操作: SKILL.md セクション4-2に従い、`browser_run_code` で `[part="input-checkbox"]` セレクタを使用する
- トースト通知の検証: SKILL.md セクション4-4に従う
- エラーハンドリング: SKILL.md セクション5に従う

**シナリオ間依存:**
- `全フロー`実行時、前のシナリオがFAILした場合、tasklist.md の依存関係定義に基づき後続シナリオをSKIPとする

---

## ステップ7: ブラウザクローズ・結果レポート

1. `mcp__playwright__browser_close()` でブラウザを閉じる
2. SKILL.md セクション6のレポートフォーマットに従い、tasklist.md のシナリオ名・検証メッセージを使用して結果を出力する
