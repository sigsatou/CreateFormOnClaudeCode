# 要求内容

## 概要

Salesforce Prompt Builderで会社名をテキスト引数として受け取り、LLMから企業情報を取得するFlexプロンプトテンプレートを実装する。

## 背景

営業担当者が商談準備や顧客訪問前に、取引先企業の基本情報を素早く把握したいニーズがある。Prompt Builderを活用することで、LLMに会社名を渡すだけで企業概要・事業内容・業界ポジションなどの情報を自動生成でき、情報収集の効率化が図れる。

## 実装対象の機能

### 1. 企業情報取得プロンプトテンプレート（GenAiPromptTemplate）
- Flexテンプレートタイプを使用
- 会社名をFree Text入力として受け取る
- LLMに企業情報の生成を指示するプロンプトを定義
- Prompt Builder UI上で利用可能

### 2. Apexからのプロンプト呼び出し機能
- ConnectApi.EinsteinLLMを使用してプロンプトテンプレートをApexから実行
- Free Text入力（会社名）をパラメータとして渡す
- 生成結果をString型で返却
- @AuraEnabled対応でLWCから呼び出し可能

## 対象オブジェクト・メタデータ

### 関連するメタデータタイプ
- GenAiPromptTemplate: プロンプトテンプレートの定義
- GenAiPromptTemplateActv: テンプレートの有効化（自動）

### 新規作成するカスタムオブジェクト/メタデータ
- なし（Prompt Builderメタデータのみ）

### 新規作成/変更するカスタムフィールド
- なし

## 受け入れ条件

### 企業情報取得プロンプトテンプレート
- [ ] Prompt Builder UIでテンプレートが表示される
- [ ] 会社名をFree Text入力として入力できる
- [ ] LLMが企業情報（会社概要、事業内容、主要製品・サービス、業界ポジション）を生成する
- [ ] 日本語で結果が返却される

### Apexからのプロンプト呼び出し
- [ ] CompanyInfoControllerからプロンプトテンプレートを実行できる
- [ ] 会社名パラメータを正しく渡せる
- [ ] LLM生成結果をString型で取得できる
- [ ] Apexテストが75%以上のカバレッジを達成する

### 非機能要件
- [ ] Apexテストカバレッジ: 75%以上（Salesforce要件）
- [ ] Orgへのデプロイが成功する

## 成功指標

- Prompt Builder UIで会社名を入力し、企業情報が生成されること
- Apexから同テンプレートを呼び出し、結果を取得できること

## スコープ外

以下はこのフェーズでは実装しません:

- LWCコンポーネント（UIは将来的に別タスクで実装）
- 取引先（Account）レコードとの自動連携
- 生成結果のSalesforceレコードへの保存
- 複数言語対応（日本語のみ）

## 参照ドキュメント

- `docs/product-requirements.md` - プロダクト要求定義書
- `docs/functional-design.md` - 機能設計書
- `docs/architecture.md` - アーキテクチャ設計書
- `docs/development-guidelines.md` - 開発ガイドライン
