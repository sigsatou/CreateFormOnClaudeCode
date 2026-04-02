# Salesforce-ClaudeCode

Salesforceプロジェクトのスペック駆動開発テンプレート。Claude Codeのcommands/skills/agentsを活用し、ドキュメント作成から実装・テスト・デプロイ・Git管理までを自動化します。

## 開発環境

- 開発環境: devcontainer
- Salesforce CLI: salesforce/cli linux-arm64
- パッケージマネージャー: npm
- バージョン管理: Git + GitHub CLI (`gh`)

## クイックスタート

```bash
# 1. 初回セットアップ（永続ドキュメント6つを対話的に作成）
/setup-project

# 2. MVP実装（ドキュメントに基づいて一括実装）
/implement-project

# 3. 機能追加（既存パターンに従って実装）
/add-feature ユーザープロフィール編集

# 4. ユーザ操作マニュアル生成
/create-user-manual

# 5. ドキュメントレビュー
/review-docs docs/product-requirements.md
```

## ディレクトリ構造

```
.
├── CLAUDE.md                         # プロジェクト設定（Claude Code用）
├── Salesforce/                       # Salesforceソースコード
│   └── force-app/main/default/       #   メタデータ・Apex・LWC
├── docs/                             # 永続ドキュメント
│   ├── ideas/                        #   下書き・アイデア
│   ├── product-requirements.md       #   プロダクト要求定義書
│   ├── functional-design.md          #   機能設計書
│   ├── architecture.md               #   技術仕様書
│   ├── repository-structure.md       #   リポジトリ構造定義書
│   ├── development-guidelines.md     #   開発ガイドライン
│   ├── glossary.md                   #   用語集
│   ├── setup-guide.md               #   Salesforceセットアップ手順書
│   └── user-manual.md              #   ユーザ操作マニュアル
├── .steering/                        # 作業単位のドキュメント
│   └── YYYYMMDD-タスク名/
│       ├── requirements.md           #   要求内容
│       ├── design.md                 #   設計
│       └── tasklist.md               #   タスクリスト・進捗
└── .claude/                          # Claude Code設定
    ├── commands/                     #   ワークフローコマンド
    ├── skills/                       #   プロセススキル
    ├── agents/                       #   サブエージェント
    └── settings.json                 #   権限設定
```

---

## 指示系統の全体像

Claude Codeへの指示は **Commands → Skills → Agents** の3層で構成されています。

```
ユーザー
  │
  ├── /setup-project              ─┐
  ├── /implement-project           │  Commands（ワークフロー）
  ├── /add-feature [名前]         │  全体の流れを定義
  ├── /create-user-manual [名前]  │
  ├── /test-end-to-end [シナリオ] │
  └── /review-docs [パス]         ─┘
        │
        ├── Skill('steering')          ─┐
        ├── Skill('git-ops')            │  Skills（プロセススキル）
        ├── Skill('e2e-testing')        │  各工程の詳細手順を提供
        ├── Skill('prd-writing')        │
        ├── Skill('functional-design')  │
        ├── Skill('architecture-design')│
        ├── ...                        ─┘
        │
        ├── implementation-validator   ─┐  Agents（サブエージェント）
        └── doc-reviewer               ─┘  独立コンテキストで検証
```

---

## Commands（ワークフローコマンド）

`.claude/commands/` に配置。ユーザーが `/コマンド名` で直接呼び出す。各コマンドはプロジェクト全体のワークフロー（開始→計画→実装→検証→完了）を定義します。

### `/setup-project` - 初回セットアップ

プロジェクトの永続ドキュメント6つを対話的に作成します。

| ステップ | 内容 | 使用スキル |
|---|---|---|
| 0 | 環境確認（SF CLI、既存メタデータ、`docs/ideas/` 読み込み） | - |
| 1 | プロダクト要求定義書の作成 → **ユーザー承認** | `prd-writing` |
| 2 | 機能設計書の作成 → **ユーザー承認** | `functional-design` |
| 3 | アーキテクチャ設計書の作成 → **ユーザー承認** | `architecture-design` |
| 4 | リポジトリ構造定義書の作成 → **ユーザー承認** | `repository-structure` |
| 5 | 開発ガイドラインの作成 → **ユーザー承認** | `development-guidelines` |
| 6 | 用語集の作成 → **ユーザー承認** | `glossary-creation` |

- 1ファイルずつ作成し、承認を得てから次へ進む
- 既存ドキュメントは自動スキップ

### `/implement-project` - MVP一括実装

`docs/` のドキュメントに基づき、P0機能を一括実装します。

| ステップ | 内容 | 使用スキル/エージェント |
|---|---|---|
| 0 | Salesforce Org認証 | - |
| 1 | ドキュメント確認、Git branch作成 | `git-ops` (Sync, Branch) |
| 2 | 全docs精読、P0スコープ確定 → **ユーザー承認** | - |
| 3 | steering files生成（requirements, design, tasklist） | `steering` (計画モード) |
| 3.5 | 計画ファイルのcommit | `git-ops` (Checkpoint) |
| 4 | 実装ループ（全タスク完了まで繰り返し） | `steering` (実装モード), `git-ops` (Checkpoint) |
| 5 | 品質検証 | `implementation-validator` |
| 6 | テスト実行（Apex, Jest, ESLint, Dry Run） | - |
| 6.5 | テスト通過のcommit | `git-ops` (Checkpoint) |
| 7 | Orgデプロイ + 動作確認 | - |
| 8 | 振り返り、push + PR作成 | `steering` (振り返り), `git-ops` (Checkpoint, Publish) |

- tasklist.mdの8フェーズ: メタデータ → Apex → テスト → LWC → 権限 → 品質 → デプロイ → ドキュメント
- フェーズ完了ごとに自動commit、全完了後にpush + PR

### `/add-feature [機能名]` - 機能追加

既存パターンに従い、単一機能を完全自動で実装します。

| ステップ | 内容 | 使用スキル/エージェント |
|---|---|---|
| 1 | コンテキスト設定、Git branch作成 | `git-ops` (Sync, Branch) |
| 2 | CLAUDE.md + 全docs読み込み | - |
| 3 | 既存パターン調査（Grep, Glob） | - |
| 4 | steering files自動生成 | `steering` (計画モード) |
| 4.5 | 計画ファイルのcommit | `git-ops` (Checkpoint) |
| 5 | 実装ループ（全タスク完了まで） | `steering` (実装モード), `git-ops` (Checkpoint) |
| 6 | 品質検証 | `implementation-validator` |
| 7 | テスト実行（Apex, Jest, ESLint, Dry Run） | - |
| 7.5 | テスト通過のcommit | `git-ops` (Checkpoint) |
| 8 | 振り返り、push + PR作成 | `steering` (振り返り), `git-ops` (Checkpoint, Publish) |

- ユーザー介入なしの完全自動実行
- 例外処理ルール内蔵（タスク分割、技術的スキップ、デプロイエラー対応）

### `/create-user-manual [機能名]` - ユーザ操作マニュアル生成

実装済み機能のエンドユーザー向け操作マニュアルを生成・更新します。

| ステップ | 内容 |
|---|---|
| 1 | モード判定（全体生成 or 差分更新） |
| 2 | 情報収集（PRD, 機能設計書, セットアップ手順書, 用語集, 実装コード） |
| 3 | ロール×機能マトリクス作成 → **ユーザー承認** |
| 4 | マニュアル生成・更新 |
| 5 | ユーザーへの確認依頼 |

- 引数なし: 全機能を対象にマニュアルを新規作成（`docs/user-manual.md`）
- 引数あり: 指定機能のセクションのみ差分追加
- `/implement-project` `/add-feature` の完了時にも自動で呼び出される
- `setup-guide.md`（管理者向け初期設定）と役割分担: `user-manual.md` はエンドユーザー向け日常操作

### `/test-end-to-end [シナリオ名]` - E2Eブラウザテスト

`docs/user-manual.md` に基づき、Playwright MCPでSalesforce画面を自動操作してE2Eテストを実行します。テスト技法は `e2e-testing` スキルから、プロジェクト固有のシナリオは実行時に動的生成される `tasklist.md` から取得する3層構成です。

| ステップ | 内容 | 使用スキル |
|---|---|---|
| 0 | Salesforce Org認証 | - |
| 1 | ナレッジ読込（テスト技法 + 操作仕様） | `e2e-testing`, `user-manual.md` |
| 2 | テスト計画作成（tasklist.md動的生成） | テンプレート: `e2e-tasklist.md` |
| 3 | シナリオ選択（引数 or 全フロー） | - |
| 4 | 前提データ確認（SOQLクエリ） | - |
| 5 | 環境準備（ブラウザ起動・Salesforceログイン） | - |
| 6 | シナリオ実行（画面操作・検証） | `e2e-testing` |
| 7 | ブラウザクローズ・結果レポート出力 | - |

- 引数なしの場合は `全フロー`（tasklist.mdの依存順で全シナリオ実行）
- 前のシナリオがFAILした場合、依存する後続シナリオは自動SKIP
- 結果はPASS/FAIL/SKIPの一覧レポートで出力
- テストシナリオは `user-manual.md` から自動抽出され `.steering/[YYYYMMDD]-e2e-test/tasklist.md` に生成される

### `/review-docs [パス]` - ドキュメントレビュー

指定ドキュメントの品質をサブエージェントで詳細レビューします。

| ステップ | 内容 |
|---|---|
| 1 | ドキュメント存在確認・種別判定 |
| 2 | 関連ドキュメント特定（整合性チェック用） |
| 3 | `doc-reviewer` サブエージェント起動 |
| 4 | レビュー結果の要約報告 |

- 6観点で評価: 完全性、明確性、一貫性、実装可能性、測定可能性、SF適合性
- 各観点を1-5でスコアリング

---

## Skills（プロセススキル）

`.claude/skills/` に配置。Commandsから `Skill('スキル名')` で呼び出される。各工程の詳細な手順・ルール・テンプレートを提供します。

### `steering` - 作業管理スキル

ステアリングファイルの作成・実装進捗管理・振り返りを行う中核スキル。

| モード | 用途 | トリガー |
|---|---|---|
| **モード1: 計画** | steering files（requirements, design, tasklist）を作成 | `/add-feature` Step 4, `/implement-project` Step 3 |
| **モード2: 実装** | tasklist.mdに従い実装、進捗をリアルタイム更新 | `/add-feature` Step 5, `/implement-project` Step 4 |
| **モード3: 振り返り** | 完了確認、retrospective記録 | `/add-feature` Step 8, `/implement-project` Step 8 |

**最重要ルール:**
- tasklist.mdが進捗管理の正式ドキュメント（TodoWriteは補助のみ）
- タスク開始/完了時に即座にEditツールで `[ ]` → `[x]` 更新
- 全タスク `[x]` になるまで作業継続（スキップは技術的理由のみ許可）
- 5タスクごとにセルフチェック

### `git-ops` - Git操作スキル

ワークフロー内でのGit操作（branch, commit, push, PR）を自動管理します。

| モード | 用途 | トリガー |
|---|---|---|
| **Branch** | feature branch作成 | 作業開始時 |
| **Checkpoint** | add + commit（ローカルのみ） | フェーズ完了時 |
| **Publish** | push + PR作成 | 全作業完了時 |
| **Sync** | mainの最新化（fetch + rebase） | 作業開始時 |

**コミットメッセージ規約:** `[phase] scope: description`

| phase | 意味 | 例 |
|---|---|---|
| `[plan]` | 計画ファイル | `[plan] implement-mvp: steering files作成` |
| `[impl]` | 実装フェーズ | `[impl] implement-mvp/phase2: Apexバックエンド完了` |
| `[test]` | テスト通過 | `[test] add-user-profile: 全テスト通過` |
| `[deploy]` | Orgデプロイ | `[deploy] implement-mvp: Org deploy完了` |
| `[retro]` | 振り返り | `[retro] add-user-profile: 振り返り記録` |

**安全ルール:**
- force-push禁止、main直接commit禁止
- pushはユーザー確認必須（commitは自動OK）
- 機密ファイル（`.env`, `*_auth_url.txt` 等）はステージング除外

### `e2e-testing` - E2Eテストスキル

Salesforce Lightning上のE2Eブラウザテストを設計・実行するための汎用ナレッジベース。プロジェクト固有の情報は含まず、技法とパターンのみを提供します。

| セクション | 内容 |
|---|---|
| **テスト設計** | シナリオ抽出の方法論、依存関係設計、前提データ検証パターン、PASS/FAIL/SKIP判定基準 |
| **環境準備** | ブラウザインストール、ログインURL取得、Salesforceアクセス |
| **Playwright MCP操作** | snapshot→ref取得→操作→検証の基本ループ、非同期レンダリング対応 |
| **Lightning固有操作** | `lightning-record-picker`、SLDSチェックボックス、日付ピッカー、トースト通知 |
| **エラーハンドリング** | 要素不在リトライ、トーストタイムアウト代替検証、ページ遷移失敗リカバリ |
| **レポート** | テスト結果レポートフォーマット |

- `/test-end-to-end` コマンドから `Skill('e2e-testing')` で呼び出される
- プロジェクト固有のテストシナリオは実行時に `user-manual.md` から動的生成（テンプレート: `.claude/skills/steering/templates/e2e-tasklist.md`）

### ドキュメント作成スキル群

`/setup-project` から呼び出され、各ドキュメントのテンプレートとガイドを提供します。

| スキル | 出力ファイル | 主な内容 |
|---|---|---|
| `prd-writing` | `docs/product-requirements.md` | ユーザーストーリー、受け入れ条件、P0/P1/P2優先度 |
| `functional-design` | `docs/functional-design.md` | オブジェクトモデル、Apex/LWC設計、ユースケース |
| `architecture-design` | `docs/architecture.md` | レイヤー構造、ガバナリミット、セキュリティモデル |
| `repository-structure` | `docs/repository-structure.md` | ディレクトリ構成、命名規則、配置ルール |
| `development-guidelines` | `docs/development-guidelines.md` | コーディング規約、テスト戦略、デプロイプロセス |
| `glossary-creation` | `docs/glossary.md` | ドメイン用語、SF標準用語、API名対応 |
| `user-manual` | `docs/user-manual.md` | ロール別クイックスタート、機能別操作ガイド、FAQ |

---

## Agents（サブエージェント）

`.claude/agents/` に配置。Commandsから `Task` ツールで起動される。メインエージェントとは独立したコンテキストで動作し、専門的な検証を実行します。

### `implementation-validator` - 実装検証エージェント

実装コードの品質を6観点で検証し、スペックとの整合性を確認します。

| 検証観点 | 主なチェック項目 |
|---|---|
| **スペック準拠** | PRD・機能設計書・アーキテクチャとの一致 |
| **コード品質** | 命名規則、単一責務、レイヤー依存ルール |
| **テストカバレッジ** | Apex 75%以上、Jest作成、正常系/異常系/バルク |
| **セキュリティ** | FLS、CRUD、with sharing、SOQLインジェクション対策 |
| **ガバナリミット** | ループ内SOQL/DML禁止、Heap Size考慮 |
| **バルク処理** | 200件レコード対応、リスト一括DML |

- 各観点を1-5でスコアリング
- 問題検出時は修正コード付きで報告
- `/implement-project` Step 5、`/add-feature` Step 6 で自動起動

### `doc-reviewer` - ドキュメントレビューエージェント

ドキュメントの品質を6観点で評価し、改善提案を行います。

| 評価観点 | 主なチェック項目 |
|---|---|
| **完全性** | 必要セクションの網羅、前提条件の明記 |
| **明確性** | 用語の一貫性、具体例の有無 |
| **一貫性** | 他ドキュメントとの整合性 |
| **実装可能性** | SF上で実現可能か、依存関係の明確性 |
| **測定可能性** | 成功基準、パフォーマンス要件の具体性 |
| **SF適合性** | ガバナリミット、セキュリティ、バルク処理、宣言的機能活用 |

- ドキュメント種別ごとの追加チェック項目あり（PRD、機能設計書、アーキテクチャ等）
- `/review-docs` から起動

---

## ドキュメント体系

### 永続ドキュメント（`docs/`）

プロジェクト全体の「何を作るか」「どう作るか」を定義する北極星ドキュメント。`/setup-project` で作成し、基本的に安定。実装中に設計変更が生じた場合のみ更新。

| ドキュメント | 役割 | 参照タイミング |
|---|---|---|
| `product-requirements.md` | 要求定義。ユーザーストーリー、P0/P1/P2優先度 | 実装スコープ決定時 |
| `functional-design.md` | 機能設計。Apexクラス設計、LWC設計、データモデル | 実装時の設計参照 |
| `architecture.md` | 技術仕様。レイヤー構造、ガバナリミット、セキュリティ | 実装時のアーキテクチャ参照 |
| `repository-structure.md` | ファイル配置、命名規則 | ファイル作成時 |
| `development-guidelines.md` | コーディング規約、テスト戦略 | コード実装時 |
| `glossary.md` | 用語定義。API名と表示ラベルの対応 | ドキュメント・コード全般 |
| `setup-guide.md` | デプロイ後のSalesforce画面設定手順・チェックリスト | デプロイ後の有効化作業時 |
| `user-manual.md` | エンドユーザー向け日常操作ガイド | 実装完了後、ユーザートレーニング時 |

### 作業単位ドキュメント（`.steering/`）

特定の作業における「今回何をするか」を定義。作業ごとに新規作成し、履歴として保持。

```
.steering/20260301-add-user-profile/
├── requirements.md   # 今回の要求内容（P0機能の抽出、受け入れ条件）
├── design.md         # 実装設計（Apexクラス構成、LWC設計、データフロー）
└── tasklist.md       # タスクリスト + 進捗管理 + 振り返り
```

**tasklist.md の8フェーズ構成:**

| フェーズ | 内容 | 検証 |
|---|---|---|
| Phase 1 | メタデータ・データ基盤 | Dry Runデプロイ |
| Phase 2 | Apexバックエンド（Selector → Service → Controller） | - |
| Phase 3 | Apexテスト | カバレッジ確認 |
| Phase 4 | LWCコンポーネント + Jestテスト | - |
| Phase 5 | 配置・権限設定（Flexipage、権限セット） | - |
| Phase 6 | 品質チェック（Jest, ESLint, Dry Run） | 全テスト実行 |
| Phase 7 | Orgデプロイ・検証 | RunLocalTests |
| Phase 8 | ドキュメント更新・振り返り | - |

---

## Git運用

### ブランチ戦略

```
main（本番）
  ├── mvp/YYYYMMDD              ← /implement-project で自動作成
  └── feature/YYYYMMDD-機能名    ← /add-feature で自動作成
```

### コミットフロー

```
作業開始 → Sync(main最新化) + Branch作成
  │
  ├── commit [plan]   ← steering files作成後
  ├── commit [impl]   ← フェーズ完了ごと（Phase 1〜8）
  ├── commit [test]   ← 全テスト通過後
  ├── commit [retro]  ← 振り返り記録後
  │
  └── push + PR作成   ← ユーザー確認後、最後に1回
```

- commitはこまめに（ローカルのセーブポイント）
- pushは最後に1回（完成品だけリモートへ）
- PR作成は `gh pr create` で自動実行

---

## 環境変数の設定

### `WORKSPACE_ROOT`（自動設定）

devcontainerの `remoteEnv` で自動的に設定されます。スキルやコマンド定義ファイル内のパス参照に使用されます。

```jsonc
// .devcontainer/devcontainer.json
"remoteEnv": {
  "WORKSPACE_ROOT": "${containerWorkspaceFolder}"
}
```

手動での設定は不要です。`devcontainer.json` の `workspaceFolder` の値が自動的に反映されます。

### `GH_TOKEN`（手動設定）

GitHub CLIの認証に使用します。プロジェクトルートに `.env.local` を作成し、トークンを設定してください。

```bash
# .env.local（Git管理外）
GH_TOKEN=ghp_xxxxxxxxxxxxxxxxxxxx
```

`.env.local` はコンテナ起動時に `setup.sh` から自動的に読み込まれます。

**トークンの作成方法:**
1. GitHub → Settings → Developer settings → Personal access tokens → Generate new token
2. 必要なスコープ: `repo`

**注意:** `.env.local` は `.gitignore` に登録済みのため、リポジトリにはコミットされません。
