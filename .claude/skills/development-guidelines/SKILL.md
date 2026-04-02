---
name: development-guidelines
description: Salesforceプロジェクトにおけるチーム全体で統一された開発プロセスとコーディング規約を確立するための包括的なガイドとテンプレート。開発ガイドライン作成時、コード実装時に使用する。
allowed-tools: Read, Write, Edit
---

# 開発ガイドラインスキル（Salesforce向け）

Salesforceチーム開発に必要な2つの要素をカバーします:
1. 実装時のコーディング規約 (implementation-guide.md)
2. 開発プロセスの標準化 (process-guide.md)

## 前提条件

開発ガイドライン作成を開始する前に、以下を確認してください:

### 推奨ドキュメント

1. `docs/architecture.md` (アーキテクチャ設計書) - 技術スタックの確認
2. `docs/repository-structure.md` (リポジトリ構造) - ディレクトリ構造の確認

開発ガイドラインは、プロジェクトの技術スタックとディレクトリ構造に
基づいた具体的なコーディング規約と開発プロセスを定義します。

## 既存ドキュメントの優先順位

**重要**: `docs/development-guidelines.md` に既存の開発ガイドラインがある場合、
以下の優先順位に従ってください:

1. **既存の開発ガイドライン (`docs/development-guidelines.md`)** - 最優先
   - プロジェクト固有の規約とプロセスが記載されている
   - このスキルのガイドより優先する

2. **このスキルのガイド** - 参考資料
   - ./guides/implementation.md: Salesforce向けコーディング規約
   - ./guides/process.md: Salesforce向け開発プロセス
   - 既存ガイドラインがない場合、または補足として使用

**新規作成時**: このスキルのガイドとテンプレートを参照
**更新時**: 既存ガイドラインの構造と内容を維持しながら更新

## 出力先

作成した開発ガイドラインは以下に保存してください:

```
docs/development-guidelines.md
```

## クイックリファレンス

### コード実装時
コード実装時のルールと規約: ./guides/implementation.md

含まれる内容:
- Apex コーディング規約（命名規則、クラス設計、SOQL/DML）
- LWC コーディング規約（コンポーネント設計、JavaScript/HTML）
- ガバナ制限対応パターン
- セキュリティ（with sharing、FLS/CRUD）
- エラーハンドリング
- テストコード実装
- コメント規約

### Apex 詳細ルール（Agent Script連携向け）
Invocable Apex、ガバナ制限、セキュリティの詳細ルール: ./guides/apex-rules.md

含まれる内容:
- Invocable Apex パターン（Flow/Agent Script連携）
- Governor Limits 準拠要件
- SOQL 最適化要件
- セキュリティ・アクセス制御要件（User Mode、FLS）
- 禁止プラクティス（hardcoded IDs、@future等）
- 必須デザインパターン（Builder、Factory、DI）
- ユニットテスト要件（75%カバレッジ、@TestSetup）

### Prompt Builder 実装時
ConnectApi.EinsteinLLM、GenAiPromptTemplateメタデータ: ./guides/implementation.md の「Prompt Builder 実装ガイド」セクション

含まれる内容:
- GenAiPromptTemplate XMLスキーマ（正しい構造、よくある間違い）
- ConnectApi.EinsteinLLM でのプロンプト実行パターン
- ConnectApi テスト戦略（モック不可環境での対応）
- AuraHandledException の `setMessage()` 必須パターン
- デプロイ要件（APIバージョン66.0以上）

### 開発プロセスの参照／策定時
Git運用、テスト戦略、コードレビュー: ./guides/process.md

含まれる内容:
- 基本原則（具体例の重要性、理由説明）
- Git運用ルール（ブランチ戦略）
- コミットメッセージとPRプロセス
- テスト戦略（Apexテスト、LWC Jestテスト）
- コードレビュープロセス
- デプロイメントプロセス
- 品質自動化

### テンプレート
開発ガイドライン作成時: ./template.md

## 使用シーン別ガイド

### 新規開発時
1. ./guides/implementation.md でApex/LWCコーディング規約を確認
2. ./guides/process.md でブランチ戦略・PR処理を確認
3. テストクラスを作成（Apexカバレッジ85%以上目標）

### コードレビュー時
- ./guides/process.md の「コードレビュープロセス」を参照
- ./guides/implementation.md で規約違反がないか確認
- ガバナ制限、セキュリティ（with sharing / FLS）を重点チェック

### テスト設計時
- ./guides/process.md の「テスト戦略」（Apexテスト、LWC Jest）
- ./guides/implementation.md の「テストコード」（実装パターン）

### デプロイ準備時
- ./guides/process.md の「デプロイメントプロセス」
- テストカバレッジが75%以上（目標85%以上）であることを確認

## チェックリスト

- [ ] Apexコーディング規約が具体例付きで定義されている
- [ ] LWCコーディング規約が定義されている
- [ ] 命名規則が明確である（Apex / LWC / オブジェクト / 項目）
- [ ] ガバナ制限対応の方針が定義されている
- [ ] セキュリティ方針（with sharing / FLS / CRUD）が定義されている
- [ ] エラーハンドリングの方針が定義されている
- [ ] ブランチ戦略が決まっている
- [ ] コミットメッセージ規約が明確である
- [ ] テストの種類とカバレッジ目標が設定されている（85%以上）
- [ ] コードレビュープロセスが定義されている
- [ ] デプロイメントプロセスが定義されている
