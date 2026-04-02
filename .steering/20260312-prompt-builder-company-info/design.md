# 設計書

## アーキテクチャ概要

Prompt BuilderのFlexテンプレートを中心としたシンプルなアーキテクチャ。
テンプレートはUI経由またはApex経由で実行可能。

```
[Prompt Builder UI] ─────────────────→ [GenAiPromptTemplate]
                                           │
[Apex Controller] ──→ [ConnectApi] ────→ [Prompt Template Engine]
  @AuraEnabled                              │
                                           ↓
                                      [Einstein LLM]
                                           │
                                           ↓
                                      [企業情報テキスト]
```

## GenAiPromptTemplate設計

### テンプレート基本情報

| 項目 | 値 |
|------|-----|
| Developer Name | Get_Company_Info |
| Master Label | 企業情報取得 |
| Template Type | einstein_gpt__flex |
| Primary Model | sfdc_ai__DefaultGPT4Omni |
| Visibility | Global |
| Status | Published |

### 入力パラメータ

| API Name | Label | Type | Required | 説明 |
|----------|-------|------|----------|------|
| companyName | 会社名 | FREE_TEXT | Yes | 企業情報を取得する対象の会社名 |

### プロンプト内容

```
あなたは企業調査のエキスパートです。
以下の会社について、公開されている一般的な情報に基づいて企業情報を提供してください。

会社名: {!Input:companyName}

以下の項目について情報を提供してください:

1. 会社概要
   - 正式名称
   - 設立年（わかる場合）
   - 本社所在地
   - 従業員数（概算）
   - 上場区分（東証プライム/スタンダード/グロース、非上場等）

2. 事業内容
   - 主要事業領域
   - 事業セグメント

3. 主要製品・サービス
   - 代表的な製品やサービス名
   - 市場での特徴

4. 業界でのポジション
   - 業界内での位置づけ
   - 主な競合企業

5. 特記事項
   - 最近の注目すべき動向
   - 強みや特徴

情報が不明な場合は「情報なし」と明記してください。
推測や不確実な情報には「※推定」を付記してください。
回答は日本語で、箇条書き形式で簡潔にまとめてください。
```

## Apexクラス設計

### 1. CompanyInfoController

**種別**: Controller（Apex呼び出し層）
**ファイル**: `force-app/main/default/classes/CompanyInfoController.cls`

**責務**:
- プロンプトテンプレートをConnectApi経由で実行する
- 会社名パラメータを受け取り、LLM生成結果を返す

**主要メソッド**:
```apex
@AuraEnabled
public static String getCompanyInfo(String companyName) {
    // ConnectApi.EinsteinLLM.generateMessagesForPromptTemplateを使用
    // Input:companyName にcompanyNameを渡す
    // 生成結果のテキストを返却
}
```

### 2. CompanyInfoControllerTest

**種別**: Test（テストクラス）
**ファイル**: `force-app/main/default/classes/CompanyInfoControllerTest.cls`

**責務**:
- CompanyInfoControllerのテスト
- ConnectApiはテスト環境で実行不可のため、例外ハンドリングのテストを中心に実施

**テストケース**:
- 正常系: 会社名パラメータが正しく渡されることの確認
- 異常系: null/空文字の会社名でのエラーハンドリング確認

## データフロー

### Prompt Builder UIからの実行
```
1. ユーザーがPrompt Builder UIで「企業情報取得」テンプレートを選択
2. 会社名をFree Textフィールドに入力
3. Prompt Builderが入力をテンプレートに埋め込み、LLMに送信
4. LLMが企業情報テキストを生成
5. Prompt Builder UIに結果を表示
```

### Apexからの実行
```
1. Apexコード（または将来のLWC）がCompanyInfoController.getCompanyInfo()を呼び出し
2. Controllerが ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate() を実行
3. Prompt Templateエンジンが入力をテンプレートに埋め込み、LLMに送信
4. LLMが企業情報テキストを生成
5. Controller が生成テキストをString型で返却
```

## エラーハンドリング戦略

### Apex側
- `AuraHandledException`: 会社名が空の場合のバリデーションエラー
- `try-catch`: ConnectApi呼び出しのエラーをキャッチし、AuraHandledExceptionに変換

## テスト戦略

### Apexユニットテスト

| テストクラス | テスト対象 | 主要テストケース |
|------------|----------|----------------|
| CompanyInfoControllerTest | CompanyInfoController | null入力時のエラー、空文字入力時のエラー |

**テスト方針**:
- ConnectApiのモックは使用不可（Salesforce制約）
- バリデーションロジックのテストを中心に実施
- ConnectApi呼び出し部分はtry-catch経由でカバレッジ確保

## ディレクトリ構造（追加・変更されるファイル）

```
force-app/main/default/
├── genAiPromptTemplates/
│   └── Get_Company_Info.genAiPromptTemplate-meta.xml
├── classes/
│   ├── CompanyInfoController.cls
│   ├── CompanyInfoController.cls-meta.xml
│   ├── CompanyInfoControllerTest.cls
│   └── CompanyInfoControllerTest.cls-meta.xml
└── permissionsets/
    └── Prompt_Builder_Access.permissionset-meta.xml（必要に応じて）
```

## 実装の順序

1. GenAiPromptTemplateメタデータの作成（プロンプトテンプレート定義）
2. Orgへデプロイしてプロンプトテンプレートが認識されるか確認
3. Apex Controllerクラスの実装（ConnectApi呼び出し）
4. Apexテストクラスの実装
5. Orgへデプロイしてテスト実行

## セキュリティ考慮事項

- Controllerは`with sharing`で宣言
- LLM生成結果はユーザーに直接表示するテキストのため、XSSリスクは低い
- ConnectApi呼び出しにはEinstein関連の権限が必要

## 将来の拡張性

- LWCコンポーネントを作成し、取引先レコードページに配置
- 取引先レコードのName値を自動で渡す機能
- 生成結果を取引先レコードのカスタムフィールドに保存する機能
- 複数言語対応（英語プロンプトの追加）
