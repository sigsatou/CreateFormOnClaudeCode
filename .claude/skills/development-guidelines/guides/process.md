# プロセスガイド（Salesforce向け）

## 基本原則

### 1. 具体例を豊富に含める

抽象的なルールだけでなく、具体的なコード例を提示します。

**悪い例**:
```
変数名は分かりやすくすること
```

**良い例**:
```java
// ✅ 良い例: 役割が明確
Map<Id, DateTime> lastStageChangeDateMap = new Map<Id, DateTime>();
List<Opportunity> stagnantOpportunities = new List<Opportunity>();

// ❌ 悪い例: 曖昧
Map<Id, DateTime> m = new Map<Id, DateTime>();
List<Opportunity> list1 = new List<Opportunity>();
```

### 2. 理由を説明する

「なぜそうするのか」を明確にします。

**例**:
```
## SOQLをループ内で実行しない

理由: Salesforceのガバナ制限により、1トランザクションで実行できるSOQLクエリは
同期処理で100回までです。ループ内でSOQLを実行すると、データ量に比例して
クエリ回数が増加し、容易に制限に達してしまいます。
一括取得してMap化することで、クエリ回数を1回に抑えられます。
```

### 3. 測定可能な基準を設定

曖昧な表現を避け、具体的な数値を示します。

**悪い例**:
```
テストカバレッジは高く保つこと
```

**良い例**:
```
テストカバレッジ目標:
- Apexコード全体: 85%以上（デプロイ最低要件: 75%）
- トリガー: 100%
- コントローラー/サービスクラス: 90%以上
- ラッパークラス: 80%以上
```

## Git運用ルール

### ブランチ戦略

**ブランチ構成**:
```
main (本番環境にデプロイ済み)
└── develop (開発・統合環境)
    ├── feature/* (新機能開発)
    ├── fix/* (バグ修正)
    └── release/* (リリース準備)※必要に応じて
```

**運用ルール**:
- **main**: 本番環境にデプロイ済みのソースコード。タグでバージョン管理
- **develop**: 次期リリースに向けた最新の開発コード
- **feature/\*、fix/\***: developから分岐し、作業完了後にPRでdevelopへマージ
- **直接コミット禁止**: すべてのブランチでPRレビューを必須とする
- **マージ方針**: feature→develop は squash merge、develop→main は merge commit を推奨

**Salesforce固有の考慮**:
- ソースドリブン開発を採用し、メタデータをGitで管理
- Sandbox環境とブランチの対応関係を明確にする（例: develop → Developer Sandbox）
- デプロイ前にローカルでテストを実行してからPR作成

### コミットメッセージの規約

**Conventional Commitsを推奨**:

```
<type>(<scope>): <subject>

<body>

<footer>
```

**Type一覧**:
```
feat: 新機能
fix: バグ修正
docs: ドキュメント
style: フォーマット（コードの動作に影響なし）
refactor: リファクタリング
test: テスト追加・修正
chore: その他（設定変更、デプロイ設定など）
```

**Salesforce向けscope例**:
```
apex: Apexクラスの変更
lwc: LWCコンポーネントの変更
flow: Flowの変更
object: オブジェクト/項目の変更
permission: 権限セット/プロファイルの変更
layout: ページレイアウト/Flexipageの変更
```

**良いコミットメッセージの例**:
```
feat(lwc): 停滞商談リストコンポーネントを追加

商談レコードページに配置可能なLWCコンポーネントを実装しました。

実装内容:
- stagnantOpportunityList LWCコンポーネント
- StagnantOpportunityController Apexクラス
- StagnantAlertSetting__mdt カスタムメタデータ

Closes #15
```

### プルリクエストのテンプレート

**Salesforce向けPRテンプレート**:

```markdown
## 変更の種類
- [ ] 新機能 (feat)
- [ ] バグ修正 (fix)
- [ ] リファクタリング (refactor)
- [ ] 設定変更 (chore)

## 変更内容
### 何を変更したか
[簡潔な説明]

### なぜ変更したか
[背景・理由]

### 変更の詳細
- [変更点1]
- [変更点2]

## Salesforce固有の確認事項
- [ ] with sharing が適切に設定されている
- [ ] SOQLがループ外で実行されている
- [ ] DMLが一括実行されている
- [ ] FLS/CRUDチェックが実装されている
- [ ] ガバナ制限を考慮している

## テスト
- [ ] Apexテスト追加/更新
- [ ] テストカバレッジ85%以上
- [ ] 正常系テスト
- [ ] 異常系テスト
- [ ] バルクテスト（200件以上）
- [ ] LWC Jestテスト（該当する場合）

## デプロイ確認
- [ ] Sandbox環境にデプロイ済み
- [ ] テスト実行成功（RunLocalTests）
- [ ] 手動テスト実施

## 関連Issue
Closes #[番号]
```

## テスト戦略

### テストピラミッド（Salesforce向け）

```
         /  E2E  \          ← ブラウザテスト（手動/自動）
        / 統合テスト \        ← 複数クラス連携テスト
       / Apexユニット \       ← 個別クラスのテスト（主力）
      /  LWC Jest テスト \    ← コンポーネント単体テスト
```

### Apexテスト方針

**カバレッジ目標**:

| 対象 | 目標 | 最低要件 |
|------|------|---------|
| Apexコード全体 | 85% | 75% |
| トリガー | 100% | 75% |
| コントローラー/サービス | 90% | 75% |
| ラッパークラス | 80% | 75% |

**テストの種類**:

| テスト種別 | 目的 | 例 |
|-----------|------|-----|
| 正常系 | 期待通りの動作を確認 | 停滞商談が正しく取得される |
| 異常系 | エラー時の動作を確認 | 無効なIDでリマインド投稿 |
| 境界値 | しきい値ギリギリの動作を確認 | 停滞日数ちょうど14日の商談 |
| バルク | 大量データでの動作を確認 | 200件以上の商談で正常動作 |
| セキュリティ | 権限不足時の動作を確認 | 参照権限のないユーザーでの実行 |

**テストデータ作成方針**:
- `@TestSetup` でテストデータを一括作成
- `SeeAllData=false`（デフォルト）を維持、本番データに依存しない
- テスト用ユーザーは `System.runAs()` で権限テストを実施

### LWC Jestテスト方針

```javascript
// テスト対象: コンポーネントのレンダリング、イベント、Apex呼び出し
import { createElement } from 'lwc';
import StagnantOpportunityList from 'c/stagnantOpportunityList';
import getStagnantOpportunities from '@salesforce/apex/StagnantOpportunityController.getStagnantOpportunities';

// Apexメソッドのモック
jest.mock(
    '@salesforce/apex/StagnantOpportunityController.getStagnantOpportunities',
    () => ({ default: jest.fn() }),
    { virtual: true }
);

describe('c-stagnant-opportunity-list', () => {
    afterEach(() => {
        while (document.body.firstChild) {
            document.body.removeChild(document.body.firstChild);
        }
        jest.clearAllMocks();
    });

    it('データ取得後にリストが表示される', async () => {
        // Given
        getStagnantOpportunities.mockResolvedValue(mockData);
        const element = createElement('c-stagnant-opportunity-list', {
            is: StagnantOpportunityList
        });

        // When
        document.body.appendChild(element);
        await Promise.resolve();

        // Then
        const rows = element.shadowRoot.querySelectorAll('lightning-datatable');
        expect(rows).toBeTruthy();
    });
});
```

## コードレビュープロセス

### レビューの目的

1. **品質保証**: バグ・ガバナ制限違反の早期発見
2. **知識共有**: チーム全体でSalesforceのベストプラクティスを共有
3. **セキュリティ確認**: with sharing / FLS / CRUD の適切な使用

### Salesforce固有のレビューポイント

**ガバナ制限**:
- [ ] SOQLがループ外で実行されているか
- [ ] DMLが一括実行されているか
- [ ] CPU時間、ヒープサイズに問題がないか

**セキュリティ**:
- [ ] with sharing が適切に設定されているか
- [ ] FLS/CRUDチェックが実装されているか（SECURITY_ENFORCED / stripInaccessible）
- [ ] SOQLインジェクション対策がされているか（バインド変数使用）

**設計**:
- [ ] 宣言的カスタマイズが優先されているか
- [ ] コントローラー/サービスの責務分離が適切か
- [ ] LWCとApex間のデータ受け渡しが効率的か

**テスト**:
- [ ] カバレッジが85%以上か
- [ ] バルクテスト（200件以上）が含まれているか
- [ ] 正常系・異常系・境界値がカバーされているか

### レビューコメントの書き方

**優先度の明示**:
```markdown
[必須] ガバナ制限: ループ内SOQLを修正してください
[必須] セキュリティ: with sharing が設定されていません
[推奨] パフォーマンス: Map化でO(n)に改善できます
[提案] 可読性: 変数名をより明確にできませんか？
[質問] この処理の意図を教えてください
```

## デプロイメントプロセス

### デプロイフロー

```
1. 開発 (Developer Sandbox)
   ↓ PR → develop ブランチ
2. テスト (Partial Copy Sandbox)
   ↓ デプロイ + テスト実行
3. UAT (Partial Copy / Full Copy Sandbox)
   ↓ ユーザー受入テスト
4. 本番 (Production)
   ↓ sf project deploy start --test-level RunLocalTests
5. 確認 (Post-deploy)
   - 動作確認
   - 設定確認（カスタムメタデータ、権限セット割り当て等）
```

### デプロイ前チェックリスト

- [ ] すべてのApexテストがパスしている
- [ ] テストカバレッジが75%以上（目標85%以上）
- [ ] Sandbox環境にデプロイ済みで動作確認完了
- [ ] 静的コード解析（PMD / Salesforce Code Analyzer）でエラーなし
- [ ] PRレビューが承認済み
- [ ] カスタムメタデータのデフォルト値が正しい
- [ ] 権限セットの設定が完了している

### デプロイコマンド

```bash
# Sandboxへのデプロイ（テスト実行あり）
sf project deploy start --source-dir force-app --target-org sandbox --test-level RunLocalTests

# 本番へのデプロイ
sf project deploy start --source-dir force-app --target-org production --test-level RunLocalTests

# デプロイ状況の確認
sf project deploy report --target-org production
```

## 自動化の推進（該当する場合）

### 品質チェックの自動化

**1. Salesforce Code Analyzer (sfdx-scanner)**
```bash
# Apexコードの静的解析
sf scanner run --target force-app --format table

# PMDルールによる解析
sf scanner run --target force-app --pmdconfig config/pmd-ruleset.xml
```

**2. CI/CD (GitHub Actions)**
```yaml
# .github/workflows/ci.yml
name: Salesforce CI
on: [push, pull_request]
jobs:
  validate:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - uses: actions/setup-node@v4
        with:
          node-version: '20'
      - name: Install Salesforce CLI
        run: npm install -g @salesforce/cli
      - name: Authenticate
        run: sf org login sfdx-url --sfdx-url-file auth-url.txt --alias ci-org
      - name: Deploy (Validate Only)
        run: sf project deploy start --source-dir force-app --target-org ci-org --dry-run --test-level RunLocalTests
      - name: Run Code Analyzer
        run: sf scanner run --target force-app --format table --severity-threshold 2
```

**3. LWC Jestテスト**
```bash
# LWC Jestテスト実行
npm run test:unit

# カバレッジ付き
npm run test:unit -- --coverage
```

## チェックリスト

- [ ] ブランチ戦略が決まっている
- [ ] コミットメッセージ規約が明確である（Conventional Commits + Salesforce scope）
- [ ] PRテンプレートが用意されている（Salesforce固有の確認項目を含む）
- [ ] テストの種類とカバレッジ目標が設定されている（85%以上）
- [ ] コードレビュープロセスが定義されている（ガバナ制限・セキュリティ重視）
- [ ] デプロイメントプロセスが定義されている
- [ ] 静的コード解析が導入されている
