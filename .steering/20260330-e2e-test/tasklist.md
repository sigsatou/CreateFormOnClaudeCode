# E2Eテスト — FormBridge テストシナリオ

## テスト完全実行の原則

**このファイルの全シナリオを実行（またはSKIP判定）するまで作業を継続すること**

### 必須ルール
- **全てのシナリオに PASS / FAIL / SKIP いずれかの判定を付けること**
- 「時間の都合により未実行」は禁止
- 未判定シナリオを残したまま作業を終了しない

### SKIPが許可されるケース
- 前提データ不足（SOQLクエリで必要データが0件）
- 依存シナリオがFAILした（連鎖SKIPルールに該当）

SKIP時は必ず理由を備考に明記する。

---

## シナリオ一覧

| # | シナリオ名 | ロール | ページ | 検証トースト |
|---|-----------|--------|--------|-------------|
| 1 | 申請書一覧の表示 | データ入力担当者 | Application_List | （一覧テーブル表示を確認） |
| 2 | ステータスフィルタ | データ入力担当者 | Application_List | （フィルタ結果を確認） |
| 3 | 申請書の新規作成・保存 | データ入力担当者 | Application_List | 申請書を保存しました |
| 4 | 申請書の編集・再保存 | データ入力担当者 | Application_List | 申請書を保存しました |
| 5 | 子レコード管理（路線追加） | データ入力担当者 | Application_List | 申請書を保存しました |
| 6 | キャンセルで一覧に戻る | データ入力担当者 | Application_List | （一覧画面表示を確認） |

---

## シナリオ間の依存関係

```
シナリオ1（一覧表示） → シナリオ2（フィルタ）
シナリオ1（一覧表示） → シナリオ3（新規作成・保存）
シナリオ3（新規作成・保存） → シナリオ4（編集・再保存）
シナリオ3（新規作成・保存） → シナリオ5（子レコード管理）
シナリオ1（一覧表示） → シナリオ6（キャンセル）
```

**連鎖SKIPルール（`全フロー`実行時）:**
- シナリオ1 FAIL → シナリオ2, 3, 4, 5, 6 すべて SKIP
- シナリオ3 FAIL → シナリオ4, 5 SKIP

**`全フロー`実行時のシナリオ順序:**
1. シナリオ1: 申請書一覧の表示
2. シナリオ2: ステータスフィルタ
3. シナリオ3: 申請書の新規作成・保存
4. シナリオ4: 申請書の編集・再保存
5. シナリオ5: 子レコード管理（路線追加）
6. シナリオ6: キャンセルで一覧に戻る

---

## 前提データ確認

テスト実行前に以下のSOQLクエリで前提データの存在を検証する:

```bash
cd /workspaces/CreateFormOnClaudeCode/Salesforce
sf data query --query "SELECT COUNT() FROM Application__c" --json
```

| データ | 必要件数 | 用途 |
|--------|---------|------|
| Application__c | 0件以上（不要） | シナリオ1-2は0件でも「申請書がありません」表示で確認可 |

シナリオ1-3は前提データ不要（新規作成するため）。シナリオ4-5はシナリオ3で作成したレコードを使用する。

---

## シナリオ1: 申請書一覧の表示

**目的:** 申請書一覧ページにアクセスし、画面が正しく表示されることを確認する

**前提:** なし

**ページ遷移:** 申請書一覧（Application_List FlexiPage）を開く

1. ナビゲーション:
   - `browser_navigate(url=[ベースURL]/lightning/n/Application_List)` で直接遷移
   - `browser_wait_for(time=5)` → `browser_snapshot()` で画面を確認

2. **画面要素確認**:
   - 「申請書一覧」タイトルが表示されていること
   - 「新規作成」ボタンが表示されていること
   - 「ステータス」ドロップダウンが表示されていること
   - データがある場合はテーブル表示、ない場合は「申請書がありません」メッセージ

3. **検証**: 画面要素が揃っていれば PASS

---

## シナリオ2: ステータスフィルタ

**目的:** ステータスドロップダウンでフィルタを変更し、一覧が更新されることを確認する

**前提:** シナリオ1が PASS であること

**ページ遷移:** シナリオ1から継続（Application_List）

1. **フィルタ変更**:
   - `browser_snapshot()` → 「ステータス」ドロップダウンの `ref` を特定
   - `browser_click(ref=...)` でドロップダウンを開く
   - `browser_snapshot()` → 「作成中」オプションの `ref` を特定
   - `browser_click(ref=...)` で「作成中」を選択
   - `browser_wait_for(time=2)` → `browser_snapshot()` で結果を確認

2. **フィルタを「全て」に戻す**:
   - `browser_snapshot()` → 「ステータス」ドロップダウンの `ref` を特定
   - `browser_click(ref=...)` → 「全て」を選択
   - `browser_wait_for(time=2)` → `browser_snapshot()` で結果を確認

3. **検証**: フィルタ変更後に一覧が更新されれば PASS

---

## シナリオ3: 申請書の新規作成・保存

**目的:** 新規作成ボタンから申請書入力画面に遷移し、全必須項目を入力して保存する

**前提:** シナリオ1が PASS であること

**ページ遷移:** Application_List → 新規作成ボタンクリック → 申請書入力画面（SPA遷移）

1. **新規作成画面を開く**:
   - `browser_snapshot()` → 「新規作成」ボタンの `ref` を特定
   - `browser_click(ref=...)` → 入力画面に遷移
   - `browser_wait_for(time=3)` → `browser_snapshot()` で「申請書 新規作成」画面を確認

2. **申請者情報タブ — 申請基本情報**:
   - 申請年月日: 初期値（当日）のまま
   - 宛先運輸局: `browser_type(ref=..., text="関東運輸局")`

3. **申請者情報タブ — 申請者情報**:
   - 郵便番号: `browser_type(ref=..., text="100-0001")`
   - 住所: `browser_type(ref=..., text="東京都千代田区千代田1-1")`
   - フリガナ: `browser_type(ref=..., text="テストカブシキガイシャ")`
   - 名称: `browser_type(ref=..., text="テスト株式会社")`
   - 代表者フリガナ: `browser_type(ref=..., text="ヤマダタロウ")`
   - 代表者名: `browser_type(ref=..., text="山田太郎")`

4. **申請者情報タブ — 連絡担当者**:
   - 氏名: `browser_type(ref=..., text="鈴木一郎")`
   - TEL: `browser_type(ref=..., text="03-1234-5678")`

5. **事務所・営業所タブに切替**:
   - `browser_snapshot()` → 「事務所・営業所」タブの `ref` を特定
   - `browser_click(ref=...)` → タブ切替
   - `browser_wait_for(time=2)`

6. **主たる事務所**:
   - 名称: `browser_type(ref=..., text="本社事務所")`
   - 位置: `browser_type(ref=..., text="東京都千代田区千代田1-1")`
   - TEL: `browser_type(ref=..., text="03-1234-5678")`
   - 所有区分: 初期値「所有」のまま

7. **保存**: `browser_snapshot()` → 「保存」ボタンの `ref` を特定 → `browser_click(ref=...)`

8. **検証**: `browser_wait_for(text="申請書を保存しました")` でトースト確認
   - 成功 → PASS
   - タイムアウト → `browser_snapshot()` で画面を確認し FAIL

---

## シナリオ4: 申請書の編集・再保存

**目的:** 保存した申請書を一覧から選択して編集画面を開き、データが正しく読み込まれていることを確認し、変更して再保存する

**前提:** シナリオ3が PASS であること

**ページ遷移:** Application_List → ペンアイコンクリック → 申請書編集画面（SPA遷移）

1. **一覧に戻る**:
   - 「キャンセル」ボタンをクリックして一覧に戻る
   - `browser_wait_for(time=3)` → `browser_snapshot()` で一覧画面を確認

2. **作成した申請書を編集画面で開く**:
   - `browser_snapshot()` → 「テスト株式会社」を含む行のペンアイコンの `ref` を特定
   - `browser_click(ref=...)` → 編集画面に遷移
   - `browser_wait_for(time=3)` → `browser_snapshot()` で「申請書 編集」画面を確認

3. **データ読み込みの確認**:
   - 申請者名称に「テスト株式会社」が表示されていること
   - 宛先運輸局に「関東運輸局」が表示されていること

4. **項目を変更**:
   - 宛先運輸局の値を変更: `browser_type(ref=..., text="近畿運輸局")`

5. **保存**: `browser_snapshot()` → 「保存」ボタンの `ref` を特定 → `browser_click(ref=...)`

6. **検証**: `browser_wait_for(text="申請書を保存しました")` でトースト確認
   - 成功 → PASS

---

## シナリオ5: 子レコード管理（路線追加）

**目的:** 路線情報タブで路線を追加し、保存後にデータが永続化されることを確認する

**前提:** シナリオ3が PASS であること（シナリオ4と独立実行可、ただし全フローでは4の後に実行）

**ページ遷移:** 編集中の申請書画面で操作

1. **路線情報タブに切替**:
   - `browser_snapshot()` → 「路線情報」タブの `ref` を特定
   - `browser_click(ref=...)` → タブ切替
   - `browser_wait_for(time=2)` → `browser_snapshot()`

2. **路線を追加**:
   - `browser_snapshot()` → 「路線追加」ボタンの `ref` を特定
   - `browser_click(ref=...)` → モーダルが開く
   - `browser_wait_for(time=2)` → `browser_snapshot()` でモーダルを確認

3. **路線編集モーダルで入力**:
   - 起点: `browser_type(ref=..., text="東京駅")`
   - 終点: `browser_type(ref=..., text="新宿駅")`
   - キロ程: `browser_type(ref=..., text="15.5")`

4. **モーダル保存**:
   - `browser_snapshot()` → モーダル内の「保存」ボタンの `ref` を特定
   - `browser_click(ref=...)` → モーダルが閉じる
   - `browser_wait_for(time=2)` → `browser_snapshot()` で路線一覧に追加されていることを確認

5. **申請書全体を保存**:
   - `browser_snapshot()` → 画面右上の「保存」ボタンの `ref` を特定
   - `browser_click(ref=...)`

6. **検証**: `browser_wait_for(text="申請書を保存しました")` でトースト確認
   - 成功 → PASS

---

## シナリオ6: キャンセルで一覧に戻る

**目的:** キャンセルボタンで申請書一覧に戻れることを確認する

**前提:** シナリオ1が PASS であること

**ページ遷移:** Application_List → 新規作成 → キャンセル → Application_List

1. **新規作成画面を開く**:
   - Application_List に遷移（現在地によっては `browser_navigate` で直接遷移）
   - `browser_wait_for(time=3)` → `browser_snapshot()`
   - 「新規作成」ボタンの `ref` を特定 → `browser_click(ref=...)`
   - `browser_wait_for(time=3)` → `browser_snapshot()` で入力画面を確認

2. **キャンセル**:
   - `browser_snapshot()` → 「キャンセル」ボタンの `ref` を特定
   - `browser_click(ref=...)` → 一覧に遷移
   - `browser_wait_for(time=3)` → `browser_snapshot()`

3. **検証**: 「申請書一覧」タイトルが表示されていれば PASS

---

## レポート用: シナリオ別判定ルール

| 検証トースト / 画面要素 | 判定 |
|------------------------|------|
| 「申請書一覧」タイトル+「新規作成」ボタン表示 | シナリオ1 PASS |
| フィルタ変更後に一覧更新 | シナリオ2 PASS |
| 「申請書を保存しました」トースト | シナリオ3 PASS |
| 「申請書を保存しました」トースト（編集後） | シナリオ4 PASS |
| 「申請書を保存しました」トースト（路線追加後） | シナリオ5 PASS |
| 「申請書一覧」タイトル表示（キャンセル後） | シナリオ6 PASS |
