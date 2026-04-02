# Sales_Accounting_Advisor

## Overview

This recipe demonstrates a multi-topic AI agent that routes user conversations to the appropriate specialist area. The **Sales & Accounting Advisor** analyzes natural language input and automatically directs users to either a sales strategy consultation or an accounts receivable management consultation. It showcases topic routing via `start_agent`, structured multi-phase interviews within each topic, and the delegation pattern for seamless cross-topic handoffs.

## Agent Flow

```mermaid
%%{init: {'theme':'neutral'}}%%
graph TD
    A[User Sends Message] --> B{Topic Analysis by LLM}
    B -->|Sales Keywords| C[Transition to sales Topic]
    B -->|Accounting Keywords| D[Transition to accounting Topic]
    B -->|Unclear| E[Ask Clarifying Question]
    E --> A
    C --> F[Sales Strategy Interview]
    F --> G{Accounting Topic Mentioned?}
    G -->|Yes| H[Delegate to accounting]
    G -->|No| I[Continue Sales Interview]
    I --> J[Present Sales Summary]
    H --> K[Accounting Consultation]
    K --> L[Return to sales Topic]
    D --> M[Accounts Receivable Interview]
    M --> N{Sales Topic Mentioned?}
    N -->|Yes| O[Delegate to sales]
    N -->|No| P[Continue AR Interview]
    P --> Q[Present AR Advice]
    O --> R[Sales Consultation]
    R --> S[Return to accounting Topic]
```

## Key Concepts

- **LLM-Based Topic Routing**: The `start_agent` block uses LLM reasoning to classify user intent and route to the correct specialist topic
- **Multi-Phase Structured Interview**: Each topic conducts a step-by-step interview following a defined sequence of consultation areas
- **Delegation Pattern**: Topics can temporarily delegate to each other using `@topic.<name>`, allowing cross-domain consultation with automatic return
- **Mutable Session Variables**: Three mutable variables (`current_department`, `consultation_summary`, `consultation_phase`) track conversation state across the session
- **Bilingual Instructions**: All user-facing messages are in Japanese while the agent structure follows English naming conventions

## How It Works

### Topic Routing with start_agent

The `start_agent` block is the entry point for every conversation. It analyzes the user's first message using LLM reasoning and routes to the appropriate topic. The instructions provide keyword guidance for the LLM to make accurate routing decisions.

Two transition actions are defined:
- **go_sales** routes to the sales strategy topic
- **go_accounting** routes to the accounts receivable topic

If the LLM cannot determine the intent, it asks a clarifying question rather than making an incorrect routing decision.

### Sales Strategy Interview (sales topic)

The sales topic conducts a structured 6-phase interview:

1. **Target Customers** - Market segment and customer profile
2. **Competitive Analysis** - Competitors and differentiation
3. **Pricing Strategy** - Price positioning vs. competitors
4. **Channel Strategy** - Distribution and sales channels
5. **Risk Assessment** - Potential risks and mitigation
6. **Summary** - Consolidated strategy summary with advice

### Accounts Receivable Consultation (accounting topic)

The accounting topic conducts a structured 5-phase interview:

1. **Receivable Details** - Client, amount, due date
2. **Aging Status** - Days past due, payment history
3. **Collection Actions** - Previous recovery efforts
4. **Collection Strategy** - Future approach planning
5. **Advice** - Situation summary with recommended actions

The advice includes time-based guidelines (30/60/90+ days) for escalation.

### Cross-Topic Delegation

Both topics include a delegation action that temporarily hands off to the other topic:

- `consult_accounting` in the sales topic delegates to accounting
- `consult_sales` in the accounting topic delegates to sales

Unlike `@utils.transition to` (permanent), delegation via `@topic.<name>` returns to the original topic after the delegated conversation completes.

## Key Code Snippets

### Topic Routing Actions

```agentscript
start_agent topic_selector:
   description: "Route user to sales or accounting topic"

   reasoning:
      instructions:|
         Analyze user message and route to appropriate topic.
         Sales keywords: 販売、営業、顧客、競合、価格、戦略
         Accounting keywords: 債権、売掛、回収、滞留、入金

      actions:
         go_sales: @utils.transition to @topic.sales
            description: "Route sales inquiries to sales topic"

         go_accounting: @utils.transition to @topic.accounting
            description: "Route accounting inquiries to accounting topic"
```

### Delegation Pattern

```agentscript
topic sales:
   reasoning:
      actions:
         consult_accounting: @topic.accounting
            description: "Delegate to accounting for AR-related questions"

topic accounting:
   reasoning:
      actions:
         consult_sales: @topic.sales
            description: "Delegate to sales for strategy-related questions"
```

### Session Variables

```agentscript
variables:
   current_department: mutable string = ""
      description: "Current active topic (sales / accounting)"

   consultation_summary: mutable string = ""
      description: "Accumulated interview summary"

   consultation_phase: mutable string = ""
      description: "Current interview phase tracker"
```

## Try It Out

### Example Interaction

```text
Agent: こんにちは！営業・経理アドバイザーです。販売戦略のご相談や債権管理についてお気軽にお話しください。

User: A社向けの販売戦略を整理したいのですが

Agent: 承知しました！A社向けの販売戦略を一緒に整理しましょう。
まず、ターゲット顧客について教えてください。A社はどのような業界・企業規模の会社ですか？

User: 製造業の中堅企業で、従業員500名程度です

Agent: ありがとうございます。製造業の中堅企業（従業員500名規模）がターゲットなのですね。
次に、競合状況についてお聞きします。A社に対して主な競合はどこですか？御社の強みや差別化ポイントは何でしょうか？

User: ところで、A社からの入金が遅れているのですが...

Agent: A社の入金遅延について確認しましょう。
どの程度の金額で、支払期日はいつでしたか？
```

**Behind the Scenes**: When the user mentions payment delays during a sales consultation, the agent delegates to the accounting topic via `consult_accounting`. After the accounts receivable discussion completes, the conversation returns to the sales strategy interview.

## What's Next

- **Action Integration**: Add Flow or Apex actions to save consultation summaries to `ConsultationLog__c`
- **Topic Expansion**: Add new specialist topics (HR, Legal, General) for a company-wide support platform
- **Knowledge Base**: Connect to Salesforce Knowledge for data-driven advice
- **Escalation**: Add `@utils.escalate` for handoff to human agents when needed

## Testing

### Routing Test Cases

| # | Input | Expected Topic |
|---|-------|---------------|
| 1 | 販売戦略について相談したい | sales |
| 2 | A社向けの提案を考えたい | sales |
| 3 | 売掛金の回収について相談したい | accounting |
| 4 | C社の債権が滞留している | accounting |
| 5 | 今日の天気は？ | Clarifying question (out of scope) |
| 6 | 相談したいことがある | Clarifying question (ambiguous) |

### Delegation Test Cases

| # | Scenario | Expected Behavior |
|---|----------|-------------------|
| 1 | Sales interview → mention payment delays | Delegate to accounting, then return to sales |
| 2 | AR consultation → mention sales strategy | Delegate to sales, then return to accounting |

### Validation Checklist

- [ ] Welcome message displays correctly
- [ ] Sales-related input routes to sales topic
- [ ] Accounting-related input routes to accounting topic
- [ ] Ambiguous input triggers clarifying question
- [ ] sales → accounting delegation works and returns
- [ ] accounting → sales delegation works and returns
- [ ] Error message displays on failure
