# Home_Sales_Advisor

## Overview

注文住宅（ハウスメーカー・工務店）の営業担当者向けに、商談をコーチングするAIエージェントです。展示場来場時の初回接客から、間取り・仕様のプラン提案、そしてクロージングまで、商談の各フェーズに応じた実践的なアドバイスを提供します。利用者は住宅営業担当者であり、エンドユーザー（購入検討者）ではありません。

## Agent Flow

```mermaid
%%{init: {'theme':'neutral'}}%%
graph TD
    A[ユーザーがメッセージを入力] --> B{LLMがトピック判定}
    B -->|初回接客関連| C[Transition to initial_consultation]
    B -->|プラン提案関連| D[Transition to proposal_strategy]
    B -->|クロージング関連| E[Transition to closing_support]
    B -->|判断不可| F[追加質問で段階を特定]
    F --> B
    C --> G[来場客の情報ヒアリング]
    G --> H[接客戦略を提示]
    D --> I[要望・仕様のヒアリング]
    I --> J[提案戦略を提示]
    E --> K[商談状況のヒアリング]
    K --> L[クロージング戦略を提示]
    G -.->|提案の話題| D
    G -.->|契約の話題| E
    I -.->|顧客情報整理| C
    I -.->|契約の話題| E
    K -.->|顧客情報整理| C
    K -.->|提案の話題| D
```

## Key Concepts

- **LLMトピック振り分け**: `start_agent`でユーザー入力をLLMが解析し、3つの専門トピックに自動ルーティング
- **段階的ヒアリング**: 各トピックで一度に全質問をせず、1つずつ質問し深掘りする対話パターン
- **委任パターン（Delegate）**: トピック間で一時的に制御を移し、完了後に元のトピックに復帰
- **住宅営業特化のインストラクション**: 注文住宅特有の課題（土地問題、長期商談、複数決定権者）への対応

## How It Works

### トピック振り分け（start_agent）

ユーザーの入力メッセージをLLMが解析し、キーワードと文脈に基づいて3つのトピックのいずれかに`@utils.transition to`で遷移します。判断が難しい場合は、商談のどの段階にいるかを確認する追加質問を生成します。

### 初回接客トピック（initial_consultation）

展示場・モデルハウスの来場客に対する接客戦略を立てるトピックです。来場状況、家族構成、建築動機、土地の有無、時期、予算、他社検討の7項目を段階的にヒアリングし、接客戦略サマリーを提示します。

### プラン提案トピック（proposal_strategy）

間取り・仕様の提案と資金計画の見せ方をアドバイスするトピックです。顧客の要望整理（must/want）、間取り、仕様・設備、資金計画の5項目をヒアリングし、提案戦略を提示します。

### クロージング支援トピック（closing_support）

契約に向けた反論対応と最後の一押しをアドバイスするトピックです。注文住宅でよくある5つの反論パターン（考えたい、安い、親反対、ローン不安、土地未定）への具体的な切り返しトーク例を提供します。

### トピック間委任

各トピックは他の2トピックへの`delegate`アクションを持ち、会話中に別領域の話題が出た場合に一時的に委任できます。委任先での対話完了後、元のトピックに自動復帰します。

## Key Code Snippets

### start_agent の振り分けアクション

```agentscript
start_agent topic_selector:
   description: "セールスマンの相談内容を分析し、適切なトピックに振り分ける"

   reasoning:
      actions:
         go_initial: @utils.transition to @topic.initial_consultation
            description: "展示場来場客の接客や来場準備に関する相談をルーティング"

         go_proposal: @utils.transition to @topic.proposal_strategy
            description: "間取り提案や見積もりに関する相談をルーティング"

         go_closing: @utils.transition to @topic.closing_support
            description: "クロージングや反論対応に関する相談をルーティング"
```

### 委任パターン（initial_consultation の例）

```agentscript
topic initial_consultation:
   reasoning:
      actions:
         consult_proposal: @topic.proposal_strategy
            description: "間取り提案・見積もりの話題が出た場合に委任"

         consult_closing: @topic.closing_support
            description: "クロージング・反論対応の話題が出た場合に委任"
```

## Try It Out

### Example Interaction

```text
Agent: こんにちは！注文住宅セールスアドバイザーです。展示場の接客やプラン提案、クロージングでお困りのことがあれば、お気軽にご相談ください。

User: 明日モデルハウスに来場予約が入っているお客様の接客準備をしたいです

Agent: いいですね！来場前の準備は成約率を大きく左右しますよ。
まず教えてください。そのお客様は新規の来場ですか？それとも再来場ですか？
もし何か事前情報（紹介経由、Web予約時のアンケート等）があれば、それも教えてください。

User: 新規です。ネットで資料請求した後に来場予約されました。30代のご夫婦で、お子さんが1人いるようです。

Agent: ありがとうございます！ネットで資料請求 → 来場予約の流れは、ある程度本気度が高いお客様ですね。
次に、建築の動機について何か分かっていることはありますか？
例えば、今は賃貸にお住まいか、お子さんの成長に合わせてか、といった情報があれば教えてください。
```

## What's Next

- **Car_Sales_Advisor**: 自動車販売版のセールスコーチエージェント（同じ3トピック構成）
- **Sales_Accounting_Advisor**: 営業・経理の振り分け型エージェント（2トピック構成、委任パターンの基本形）
- **Salesforce連携**: 将来的にSalesforceの商談レコードや顧客情報を参照してアドバイスに反映する拡張

## Testing

### 振り分けテストケース

| 入力例 | 期待されるトピック |
|--------|-------------------|
| 「明日の来場客の準備をしたい」 | initial_consultation |
| 「間取りの提案方法を相談したい」 | proposal_strategy |
| 「お客様が迷っている。クロージングのアドバイスがほしい」 | closing_support |
| 「相談したいことがある」 | 追加質問（どの段階か確認） |

### 委任テストケース

| 現在のトピック | 入力例 | 期待動作 |
|---------------|--------|---------|
| initial_consultation | 「間取りの提案方法も知りたい」 | proposal_strategyに委任 |
| proposal_strategy | 「契約に持ち込むコツは？」 | closing_supportに委任 |
| closing_support | 「顧客情報を整理したい」 | initial_consultationに委任 |
