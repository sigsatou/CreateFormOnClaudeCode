# タスクリスト: 注文住宅セールスアドバイザー (Home_Sales_Advisor)

## Phase 1: Agent Script実装

- [x] Home_Sales_Advisor.agentファイルの作成（config, variables, system, start_agent, 3 topics）
- [x] Home_Sales_Advisor.bundle-meta.xmlの作成
- [x] Agent Script構文バリデーション（Validation Checklist手動チェック）

## Phase 2: ドキュメント作成

- [x] Agent Script README（README.md）の作成
- [x] Mermaidフロー図の作成

## Phase 3: デプロイ検証

- [x] sf agent validate authoring-bundleによるCLIバリデーション
- [x] sf agent publish authoring-bundleによるOrgデプロイ
- [x] sf agent activateによるエージェント有効化

## 振り返り

### 実装完了日
2026-03-11

### 計画と実績の差分
- 計画通り全8タスクを完了。特に問題なし。
- Dry Run時にBot/GenAiPlannerBundleのデプロイエラーが出たが、これは`sf agent publish`で管理するメタデータのため`sf project deploy`では想定外。既知の問題。

### 学んだこと
- Car_Sales_Advisorと同じ3トピック+コーチング形式のパターンは再利用性が高い。トピック名とinstructionsの内容を変えるだけで別業界のエージェントが作成可能。
- 注文住宅営業は自動車販売と比較して、土地問題・長期商談・複数決定権者の要素が加わるため、instructionsにこれらの特有事項を明示することが重要。
- `sf agent publish`が全エージェントの自動生成メタデータ（bots/, genAiPlannerBundles/）をローカルにretrieveするため、Salesforceサブモジュール内のgit管理に注意が必要。

### 次回への改善提案
- コーチング型Agent Scriptのテンプレートを作成すると、さらに効率的に新業界向けエージェントを量産できる。
- 変数（deal_phase, customer_profile, hearing_step）を`@utils.setVariables`で活用するロジックの追加を検討。
- Agent Builder UIでの対話テスト実施を推奨。
