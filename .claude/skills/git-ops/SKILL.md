---
name: git-ops
description: Git操作（branch作成、commit）を管理するスキル。ワークフロー内で自動的に呼び出される。pushは手動で行う。
allowed-tools: Bash
---

# Git Ops スキル

ワークフロー（`/implement-project`、`/add-feature`）内でGit操作を自動的に行うスキルです。

## スキルの目的

- feature branchの作成と管理
- フェーズ完了時の自動commit（ローカルのチェックポイント）
- mainブランチとの同期
- **pushは自動実行しない**（ユーザーが手動で行う）

## 使用タイミング

このスキルは以下のタイミングで呼び出されます:

1. **作業開始時**: Mode 4 (Sync) + Mode 1 (Branch) でブランチ作成
2. **フェーズ完了時**: Mode 2 (Checkpoint) でcommit
3. **全作業完了時**: Mode 3 (Notify) でpush手順を案内（自動pushはしない）

## 🔀 デュアルリポジトリ管理

本プロジェクトは **2つのGitリポジトリ** で管理します:

| リポジトリ | パス | 管理対象 |
|---|---|---|
| **ルート** | `$WORKSPACE_ROOT` | `docs/`, `.steering/`, `CLAUDE.md` 等のプロジェクト管理ファイル |
| **Salesforce** | `$WORKSPACE_ROOT/Salesforce` | Salesforceソースコード（Apex, LWC, メタデータ等） |

### Git操作の基本手順

1. **対象リポジトリのフォルダに移動** してGit操作を実行
2. **操作完了後は必ずルートに戻る**: `cd $WORKSPACE_ROOT`

```bash
# ルートリポジトリの操作例
cd $WORKSPACE_ROOT && git status
# ... git操作 ...

# Salesforceリポジトリの操作例
cd $WORKSPACE_ROOT/Salesforce && git status
# ... git操作 ...
cd $WORKSPACE_ROOT  # 必ずルートに戻る
```

### 変更が両方のリポジトリにまたがる場合

1. 先にSalesforceリポジトリでcommit
2. 次にルートリポジトリでcommit
3. 最後にルートに戻る

---

## 🚨 安全ルール（全モード共通）

**MUST（必須）:**
- commitの前に `git status` と `git diff --stat` で変更内容を確認する
- `git add` は変更ファイルを個別に指定する（`git add -A` は禁止）
- `.env`、`*_auth_url.txt`、`credentials.json` 等の機密ファイルはステージングしない
- コミットメッセージはHEREDOC形式で渡す
- **Git操作完了後は必ず `cd $WORKSPACE_ROOT` でルートに戻る**

**NEVER（禁止）:**
- `git push` を自動実行しない（pushはユーザーが手動で行う）
- `git push --force` は絶対に実行しない
- `main` ブランチに直接commitしない（必ずfeature branchで作業）
- `git reset --hard` を実行しない

---

## モード1: Branch（ブランチ作成）

### 目的
作業用のfeature branchを作成します。

### 手順

**両方のリポジトリで同じブランチ名を作成する。**

1. **Salesforceリポジトリでブランチ作成**
   ```bash
   cd $WORKSPACE_ROOT/Salesforce
   git checkout main
   git checkout -b [ブランチ名]
   ```

2. **ルートリポジトリでブランチ作成**
   ```bash
   cd $WORKSPACE_ROOT
   git checkout main
   git checkout -b [ブランチ名]
   ```

   呼び出し元に応じたブランチ名を使用:
   - `/add-feature` の場合: `feature/[YYYYMMDD]-[機能名]`
   - `/implement-project` の場合: `mvp/[YYYYMMDD]`

3. **ユーザーに報告**
   ```
   「両リポジトリにブランチ `[ブランチ名]` を作成しました。」
   ```

---

## モード2: Checkpoint（commit）

### 目的
フェーズ完了時にローカルcommitを作成します。pushはしません。

### コミットメッセージ規約

```
[phase] scope: description
```

| phase | 使用タイミング |
|---|---|
| `[plan]` | steering files作成時 |
| `[impl]` | 実装フェーズ完了時 |
| `[test]` | テスト通過時 |
| `[deploy]` | Orgデプロイ成功時 |
| `[retro]` | 振り返り記録時 |

**scope**: ステアリングディレクトリ名（例: `implement-mvp`、`add-user-profile`）

**例:**
- `[plan] implement-mvp: steering files作成`
- `[impl] implement-mvp/phase2: Apexバックエンド完了`
- `[test] add-user-profile: 全テスト通過`
- `[retro] add-user-profile: 振り返り記録`

### 手順

**変更があるリポジトリのみcommitする。両方に変更がある場合はSalesforce → ルートの順。**

1. **Salesforceリポジトリの変更を確認・commit**
   ```bash
   cd $WORKSPACE_ROOT/Salesforce
   git status
   git diff --stat
   ```
   変更がある場合:
   ```bash
   git add [ファイルパス1] [ファイルパス2] ...
   git commit -m "$(cat <<'EOF'
   [phase] scope: description

   Co-Authored-By: Claude Opus 4.6 <noreply@anthropic.com>
   EOF
   )"
   ```

2. **ルートリポジトリの変更を確認・commit**
   ```bash
   cd $WORKSPACE_ROOT
   git status
   git diff --stat
   ```
   変更がある場合:
   ```bash
   git add [ファイルパス1] [ファイルパス2] ...
   git commit -m "$(cat <<'EOF'
   [phase] scope: description

   Co-Authored-By: Claude Opus 4.6 <noreply@anthropic.com>
   EOF
   )"
   ```

3. **両方変更がない場合はスキップ**
   - 「変更なし。commitをスキップしました。」と報告

4. **除外ファイル** (ステージングしない):
   - `.env`、`*_auth_url.txt`、`credentials.json`、`*.key`、`*.pem`

5. **ファイル数が多い場合**: ディレクトリ単位で追加してもよい
   ```bash
   git add force-app/main/default/classes/  # Salesforceリポジトリ内
   git add .steering/[ディレクトリ名]/       # ルートリポジトリ内
   ```

6. **ユーザーに報告**
   ```
   「チェックポイント: `[コミットメッセージ]` をcommitしました。」
   ```

---

## モード3: Notify（push手順の案内）

### 目的
全作業完了後に、ユーザーが手動でpush・PR作成できるよう案内します。**自動pushは実行しません。**

### 手順

1. **両リポジトリの未commitの変更を確認**
   ```bash
   cd $WORKSPACE_ROOT/Salesforce && git status
   cd $WORKSPACE_ROOT && git status
   ```
   未commitの変更がある場合は、先にMode 2 (Checkpoint) を実行する。

2. **両リポジトリのcommitログを確認**
   ```bash
   cd $WORKSPACE_ROOT/Salesforce && git log --oneline main..HEAD
   cd $WORKSPACE_ROOT && git log --oneline main..HEAD
   ```

3. **ユーザーにpush手順を案内**
   ```
   「全てのcommitが完了しました。リモートへのpushとPR作成は手動でお願いします。

   【Salesforceリポジトリ】
   [commitログの出力]

   【ルートリポジトリ】
   [commitログの出力]

   ブランチ: [ブランチ名]

   ■ push コマンド:
   cd Salesforce && git push -u origin [ブランチ名]
   cd .. && git push -u origin [ブランチ名]
   」
   ```

---

## モード4: Sync（mainとの同期）

### 目的
mainブランチの最新を取得します。

### 手順

**両方のリポジトリで同期を行う。**

1. **Salesforceリポジトリの同期**
   ```bash
   cd $WORKSPACE_ROOT/Salesforce
   git fetch origin main
   # mainの場合: git pull origin main
   # feature branchの場合: git rebase origin/main
   ```

2. **ルートリポジトリの同期**
   ```bash
   cd $WORKSPACE_ROOT
   git fetch origin main
   # mainの場合: git pull origin main
   # feature branchの場合: git rebase origin/main
   ```

3. **コンフリクトが発生した場合**
   - rebaseを中止する
     ```bash
     git rebase --abort
     ```
   - ユーザーに報告し、手動解決を依頼する
     ```
     「mainとのrebaseでコンフリクトが発生しました。手動で解決してください。
     コンフリクトファイル: [ファイル一覧]」
     ```
   - **自動でコンフリクト解決を試みない**

4. **ルートに戻る**
   ```bash
   cd $WORKSPACE_ROOT
   ```

---

## トラブルシューティング

### commitに失敗した場合
- `git status` で状態を確認
- ステージングされていないファイルがあれば `git add` する
- 空commitの場合は `--allow-empty` を使わず、スキップする

### pushについて
- pushはユーザーが手動で行う。自動実行しない。

## チェックリスト

各モード実行前に確認:

- [ ] 対象のリポジトリフォルダに移動したか？
- [ ] 現在のブランチは正しいか？（`git branch --show-current`）
- [ ] 機密ファイルがステージングされていないか？
- [ ] コミットメッセージは規約に従っているか？
- [ ] pushは自動実行していないか？（pushはユーザーが手動で行う）
- [ ] 操作完了後にルート（`$WORKSPACE_ROOT`）に戻ったか？
