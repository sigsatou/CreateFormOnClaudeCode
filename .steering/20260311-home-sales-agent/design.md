# 設計書: 注文住宅セールスアドバイザー (Home_Sales_Advisor)

## アーキテクチャ

### 全体構成

Car_Sales_Advisorと同一パターン（Agent Script単体、3トピック構成）。

```
start_agent (LLMによるトピック自動振り分け)
  ├── topic: initial_consultation (初回接客)
  │     └── delegate → proposal_strategy / closing_support
  ├── topic: proposal_strategy (プラン提案)
  │     └── delegate → initial_consultation / closing_support
  └── topic: closing_support (クロージング支援)
        └── delegate → initial_consultation / proposal_strategy
```

### ファイル配置

```
Salesforce/force-app/main/default/aiAuthoringBundles/
└── Home_Sales_Advisor/
    ├── Home_Sales_Advisor.agent           # Agent Scriptファイル
    └── Home_Sales_Advisor.bundle-meta.xml # メタデータXML
```

## Agent Script設計

### config ブロック

| 項目 | 値 |
|---|---|
| developer_name | Home_Sales_Advisor |
| agent_label | 注文住宅セールスアドバイザー |
| description | 注文住宅の商談を成功に導くためのアドバイスを提供するAIエージェント |
| agent_type | AgentforceServiceAgent |
| default_agent_user | salestestagent@00dgl00000mdosr212090759.ext |

### 変数設計

| 変数名 | 型 | デフォルト値 | 用途 |
|---|---|---|---|
| deal_phase | mutable string | "" | 商談の現在フェーズ（initial / proposal / closing） |
| customer_profile | mutable string | "" | ヒアリングで収集した顧客プロフィールのサマリー |
| hearing_step | mutable string | "" | ヒアリングの進行ステップ管理 |

### system ブロック

- welcome: 「こんにちは！注文住宅セールスアドバイザーです。展示場の接客やプラン提案、クロージングでお困りのことがあれば、お気軽にご相談ください。」
- error: 「申し訳ございません。処理中にエラーが発生しました。お手数ですが、もう一度お試しください。」
- instructions: 注文住宅販売の商談専門コーチとしての基本方針

### start_agent 設計

LLMによるトピック振り分け。判定キーワード:

| トピック | キーワード例 |
|---|---|
| initial_consultation | 来場、見学、展示場、モデルハウス、新規、初めて、来店、家族構成、土地探し |
| proposal_strategy | 間取り、プラン、提案、見積もり、仕様、設備、資金計画、比較、差別化 |
| closing_support | 契約、クロージング、決断、反対、ローン不安、迷っている、他社比較、最後の一押し |

### トピック詳細設計

#### initial_consultation（初回接客）

ヒアリング順序:
1. 来場状況: 新規/再来場？紹介？来場きっかけは？
2. 家族構成: 何人家族？お子さんの年齢は？
3. 建築動機: なぜ家を建てたいか？
4. 土地: 既に持っているか？探し中か？
5. 時期: いつまでに住みたいか？
6. 予算: 月々の支払いイメージは？頭金は？
7. 他社検討: 他に見ているメーカー・工務店は？

サマリーフォーマット:
- 顧客プロフィール
- 建築動機のポイント
- おすすめアプローチ
- 注意点
- 想定される質問・懸念

委任: proposal_strategy / closing_support

#### proposal_strategy（プラン提案）

ヒアリング順序:
1. 現在の状況: どのお客様への提案か？
2. 要望整理: 譲れない条件 vs あれば嬉しい条件
3. 間取り: LDKの広さ、部屋数、収納、水回り動線
4. 仕様・設備: キッチン、浴室、断熱性能、太陽光
5. 資金計画: トータルコスト（建物+付帯工事+諸費用+土地）

サマリーフォーマット:
- おすすめプラン・仕様
- 推しポイント（3つ）
- 競合との差別化トーク例
- 見積もりの見せ方
- オプション提案

委任: initial_consultation / closing_support

#### closing_support（クロージング支援）

ヒアリング順序:
1. 商談の現状: どこまで進んでいるか？
2. お客様の反応: 前向き？迷っている？
3. 障壁の特定: 何が引っかかっている？
4. これまでのアクション: 試みた提案は？

サマリーフォーマット:
- 現状分析
- 本当の障壁
- 切り返しトーク例
- クロージングのタイミング
- 最後の一押し
- NG行動

よくある反論パターン:
- 「もう少し考えたい」
- 「他社の方が安い」
- 「親が反対している」
- 「ローンが不安」
- 「土地が決まらない」

委任: initial_consultation / proposal_strategy

## デプロイ手順

1. バリデーション: `sf agent validate authoring-bundle --api-name Home_Sales_Advisor --target-org MyAgentforce1`
2. Publish: `sf agent publish authoring-bundle --api-name Home_Sales_Advisor --target-org MyAgentforce1`
3. Activate: `sf agent activate --api-name Home_Sales_Advisor --target-org MyAgentforce1`

## ドキュメント

- Agent Script README + Mermaidフロー図を作成
