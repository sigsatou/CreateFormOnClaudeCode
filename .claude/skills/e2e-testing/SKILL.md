---
name: e2e-testing
description: Salesforce Lightning E2Eテストの設計・実行に必要なナレッジベース。テストシナリオ設計、Playwright MCP操作、LWCコンポーネント操作のワークアラウンド、エラーハンドリングを包括的にカバーする。
---

# E2E Testing スキル

Salesforce Lightning上のE2Eブラウザテストを設計・実行するための汎用ナレッジベースです。`/e2e-test`コマンドから参照されます。

本スキルは**技法とパターン**のみを提供します。プロジェクト固有のテストシナリオ（対象ページ、操作手順、検証メッセージ等）は、`/e2e-test` コマンド実行時に `docs/user-manual.md` の内容と本スキルの方法論に基づいて `.steering/` 配下の tasklist.md として動的に生成されます。

---

## 1. テスト設計 — 操作マニュアルからシナリオへの変換

### 1-1. シナリオ抽出の方法論

`docs/user-manual.md` のロール別クイックスタートセクションをシナリオの起点とする。

**変換手順:**
1. ユーザーマニュアルからロール一覧を抽出する
2. 各ロールの主要操作フローを特定する
3. ロール×操作フローの組み合わせをテストシナリオとして定義する
4. 各シナリオに対して、操作手順・入力値・期待結果（トーストメッセージ等）を明記する

### 1-2. シナリオ間の依存関係設計

業務フロー上、前工程の出力が次工程の入力になるケースでは、シナリオ間に依存関係を定義する。

**設計の考え方:**
- 依存チェーンを明示する（例: `シナリオA → シナリオB → シナリオC`）
- 前のシナリオがFAILした場合、依存する後続シナリオはSKIPとする
- 依存関係のないシナリオは独立実行可能にする
- `全フロー`実行時と個別実行時で依存の扱いを区別する

### 1-3. 前提データ検証のパターン

テスト実行前にSOQLクエリで前提データの存在を検証する。

**方法論:**
```bash
cd $WORKSPACE_ROOT/Salesforce
sf data query --query "SELECT Id, Name FROM [オブジェクト名] [WHERE条件] LIMIT 1" --json
```

- テストシナリオごとに必要なオブジェクト・レコード件数を定義する
- 不足データがある場合、そのシナリオを「SKIP（前提データ不足）」としてレポートに記録する

### 1-4. PASS/FAIL/SKIP 判定基準

| 判定 | 条件 |
|------|------|
| PASS | トースト通知で期待メッセージを確認できた |
| FAIL | エラーが発生、または3回リトライ後も操作完了できなかった |
| SKIP | 前提データ不足、または依存シナリオがFAILした |

---

## 2. Salesforce環境準備

### 2-1. ブラウザのインストール確認

```
mcp__playwright__browser_install()
```

### 2-2. ログインURL取得

```bash
cd $WORKSPACE_ROOT/Salesforce && sf org open --url-only 2>&1
```

出力されたURLを取得する。

### 2-3. ブラウザでSalesforceにアクセス

```
mcp__playwright__browser_navigate(url=[取得したURL])
mcp__playwright__browser_wait_for(time=5)
```

### 2-4. ホーム画面確認

```
mcp__playwright__browser_snapshot()
```

Salesforceのホーム画面が表示されていることを確認する。ログイン画面が表示された場合はエラーとして報告する。

---

## 3. Playwright MCP操作の基本パターン

### 3-1. 基本ループ: snapshot → ref取得 → 操作 → 検証

すべての操作は以下のサイクルで行う:

1. `browser_snapshot()` で現在のページ状態を取得し、操作対象の `ref` を特定
2. `browser_click(ref=...)` / `browser_type(ref=..., text=...)` で操作を実行
3. `browser_wait_for(time=2)` で非同期レンダリングを待機
4. `browser_snapshot()` または `browser_wait_for(text=...)` で結果を検証

### 3-2. 非同期レンダリング対応

Salesforce Lightningは非同期レンダリングが多いため、操作後に適切な待機が必要:

| 操作 | 推奨待機時間 |
|------|-------------|
| ページ遷移後 | `wait_for(time=5)` |
| ボタンクリック後 | `wait_for(time=2)` |
| 検索テキスト入力後 | `wait_for(time=3)` |
| フォーム保存後 | `wait_for(text="期待メッセージ")` |

### 3-3. ページ遷移パターン

**タブクリックによる遷移:**
```
browser_snapshot() → タブの ref を特定 → browser_click(ref=...)
```

**URL直接遷移:**
```
browser_navigate(url=[ベースURL]/lightning/n/[ページAPI名])
```

遷移先のページAPI名はプロジェクト固有のtasklist.mdに定義する。

---

## 4. Salesforce Lightning固有の操作

### 4-1. lightning-record-picker の操作

`lightning-record-picker` はcomboboxとして認識される。検索結果の非同期ロードに必ず待機が必要。

**手順:**

1. `browser_click(ref=comboboxのref)` → フォーカス
2. `browser_type(ref=..., text="検索テキスト")` → 検索実行
3. `browser_wait_for(time=3)` → 検索結果の非同期ロードを待機（**重要**）
4. `browser_snapshot()` → `listbox` 内の `option` として候補が表示される
5. `browser_click(ref=optionのref)` → 候補を選択

**注意点:**
- `type()` 後すぐに snapshot を取ると検索結果がまだ表示されていないことがある。必ず `wait_for(time=3)` を挟む
- 検索テキストは部分一致で動作する（例: "Edge" で "Edge Communications" がヒット）

### 4-2. SLDSチェックボックスのクリック

#### 問題

`lightning-input[type="checkbox"]` のチェックボックスは、SLDS（Salesforce Lightning Design System）の構造上、実際の `<input>` 要素の上に `<span class="slds-checkbox" part="input-checkbox">` が重なっており、通常のクリック操作がブロックされる。

```
エラー: <span class="slds-checkbox" part="input-checkbox">…</span> intercepts pointer events
```

以下の方法はすべて失敗する:
- `browser_click(ref=...)` → span がポインターイベントを横取り
- `browser_fill_form(type="checkbox")` → 同上
- `browser_run_code` で `checkbox.check({ force: true })` → クリックは通るが状態が変わらない
- `document.querySelectorAll('input[type="checkbox"]')` → Locker Service により Shadow DOM 内の要素にアクセスできない（0件）

#### 解決策

`[part="input-checkbox"]` CSS セレクタで Shadow DOM を貫通してスパン要素を直接クリックする:

```javascript
// browser_run_code で実行
async (page) => {
  const span = page.locator('[part="input-checkbox"]').first();
  await span.click({ force: true });
}
```

複数のチェックボックスがある場合は `.nth(index)` で指定:

```javascript
async (page) => {
  const checkboxes = page.locator('[part="input-checkbox"]');
  const count = await checkboxes.count();
  for (let i = 0; i < count; i++) {
    await checkboxes.nth(i).click({ force: true });
    await new Promise(f => setTimeout(f, 500)); // 各クリック間に待機
  }
}
```

**ポイント:**
- `part` 属性は CSS Shadow Parts 仕様により、Shadow DOM 外部からアクセス可能
- `force: true` は要素の可視性チェックをスキップするために必要
- クリック後は `browser_wait_for(time=2)` + `browser_snapshot()` で状態変更を確認すること

### 4-3. 日付ピッカーの操作

日付フィールドをクリックするとカレンダーピッカーが開く。直接テキスト入力より、ピッカーから日付を選択するほうが確実。

**手順:**

1. `browser_click(ref=日付フィールドのref)` → ピッカーが開く
2. `browser_snapshot()` → カレンダー内のボタン `ref` を確認
3. `browser_click(ref=日付ボタンのref)` → 日付を選択

月を跨ぐ場合は「来月」/「先月」ボタンで移動してから選択する。

### 4-4. トースト通知の検証

```
browser_wait_for(text="期待するメッセージ")
```

タイムアウト時は `browser_snapshot()` で画面を確認して代替判定する。

---

## 5. エラーハンドリングとリトライ戦略

### 5-1. 要素不在時のリトライ

操作対象の要素が見つからない場合:

1. `browser_wait_for(time=3)` を挟んで画面ロードを待つ
2. `browser_snapshot()` を再取得
3. 最大3回リトライ
4. 3回リトライ後も見つからない場合: **FAIL** として次のシナリオに進む

### 5-2. トーストタイムアウト時の代替検証

1. `browser_snapshot()` で画面全体を確認
2. エラートーストが表示されている場合: **FAIL** としてエラー内容を備考に記録
3. 何も表示されていない場合: `browser_wait_for(time=5)` で追加待機後に再度 `browser_snapshot()`
4. 画面遷移が起きている（成功の可能性）場合: 画面内容を備考に記録して暫定 **PASS**

### 5-3. ページ遷移失敗時のリカバリ

1. `browser_snapshot()` で現在のページ状態を確認
2. Salesforceエラーページ/404の場合: `browser_navigate_back()` してリトライ（最大2回）
3. ログインセッション切れの場合: ログインURLの再取得からやり直す

### 5-4. シナリオ間依存と連鎖SKIP

`全フロー`実行時、前のシナリオがFAILした場合、依存する後続シナリオはSKIPとする（tasklist.mdの依存関係定義を参照）。

---

## 6. テスト結果レポート

### 6-1. レポートフォーマット

```
=== E2Eテスト結果レポート ===
実行日時: YYYY-MM-DD HH:MM
対象シナリオ: [全フロー / 個別シナリオ名]

| # | シナリオ | 結果 | 検証メッセージ | 備考 |
|---|---------|------|--------------|------|
| 1 | [シナリオ名] | PASS/FAIL/SKIP | [期待メッセージ] | |
| 2 | [シナリオ名] | PASS/FAIL/SKIP | [期待メッセージ] | |
| ... | ... | ... | ... | ... |

合計: X PASS / Y FAIL / Z SKIP
```

シナリオ名・検証メッセージはtasklist.mdの定義に従う。

### 6-2. テスト完了時

テスト終了後は必ず `mcp__playwright__browser_close()` でブラウザを閉じてからレポートを出力する。
