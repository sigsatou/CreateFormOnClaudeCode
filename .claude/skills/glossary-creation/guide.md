# 用語集作成ガイド（Salesforce向け）

## 基本原則

### 1. 明確で一貫した定義

用語の定義は曖昧さを排除し、誰が読んでも同じ理解ができるようにします。

**悪い例**:
```markdown
## 商談
営業の案件のこと
```

**良い例**:
```markdown
## 商談 (Opportunity)
**定義**: 営業プロセスにおける個別の取引案件を管理するSalesforce標準オブジェクト。
取引先に紐づき、フェーズ（ステージ）、金額、完了予定日などの情報を持つ。

**API名**: `Opportunity`

**関連用語**: フェーズ（ステージ）、取引先、商談所有者

**使用例**:
- 「商談を作成する」: 新規の取引案件をSalesforceに登録する
- 「商談のステージを更新する」: 営業プロセスの進捗を反映する
```

### 2. Salesforce標準用語と業務用語を区別する

Salesforceプラットフォームの標準用語と、プロジェクト固有の業務用語を区別して定義します。

**Salesforce標準用語**: プラットフォーム共通の概念（オブジェクト、項目、トリガーなど）
**業務ドメイン用語**: プロジェクト固有のビジネス概念（停滞商談、リマインドなど）

### 3. API名を必ず記載する

Salesforceの用語にはAPI名を併記し、コードとドキュメントの一貫性を確保します。

**例**:
```markdown
## フェーズ / ステージ (StageName)
**定義**: 商談の営業プロセスにおける現在の段階

**API名**: `StageName`（Opportunity標準項目）

**取りうる値**（標準）:
- Prospecting（見込み調査）
- Qualification（選定）
- Needs Analysis（ニーズ分析）
- ...
```

### 4. 関連用語をリンクする

用語同士の関係性を明確にします。

**例**:
```markdown
## 停滞商談 (Stagnant Opportunity)
**定義**: [定義]

**関連用語**:
- [商談](#商談-opportunity): 停滞判定の対象オブジェクト
- [フェーズ](#フェーズ--ステージ-stagename): 停滞判定の基準項目
- [しきい値](#しきい値-threshold): 停滞とみなす日数
- [リマインド](#リマインド-reminder): 停滞時のアクション
```

## 用語の分類方法

### 業務ドメイン用語の定義

**対象**: プロジェクト固有のビジネス概念

**定義すべき項目**:
```markdown
## [用語] ([英語表記])
**定義**: [1-2文での簡潔な定義]

**説明**: [詳細な説明、背景、制約]

**関連用語**: [関連する他の用語]

**使用例**: [具体的な使用シーン]

**Salesforceでの実現方法**: [どのオブジェクト/機能で実現するか]
```

**例**:
```markdown
## 停滞商談 (Stagnant Opportunity)

**定義**: 商談のフェーズ（StageName）が一定期間変更されていないオープン商談

**説明**:
停滞商談は、営業プロセスが進んでいない可能性のある商談を示す。
しきい値はカスタムメタデータ（StagnantAlertSetting__mdt）で管理され、
デフォルトは14日。クローズ済み商談（IsClosed = true）は対象外。

**関連用語**:
- [商談](#商談-opportunity): 停滞判定の対象
- [しきい値](#しきい値-threshold): 停滞判定の基準日数
- [リマインド](#リマインド-reminder): 停滞時に送信するアラート

**使用例**:
- 「停滞商談リストを確認する」: LWCコンポーネントで停滞商談を一覧表示する
- 「停滞商談にリマインドを送る」: 商談所有者にChatterで通知する

**Salesforceでの実現方法**:
- OpportunityFieldHistory から StageName の最終変更日を取得
- 経過日数がしきい値以上のオープン商談を抽出
- LWCコンポーネントでリスト表示
```

### Salesforceプラットフォーム用語の定義

**対象**: Salesforce固有の概念・機能

**定義すべき項目**:
```markdown
## [用語] ([英語表記])
**定義**: [Salesforceにおける定義]

**本プロジェクトでの用途**: [どのように使用しているか]

**関連ドキュメント**: [内部ドキュメントへのリンク]

**参考**: [Salesforce公式ドキュメントURL]
```

**例**:
```markdown
## カスタムメタデータ型 (Custom Metadata Type)

**定義**: アプリケーションの設定データを格納するためのSalesforceメタデータ。
カスタム設定と異なり、デプロイメントパッケージに含めて環境間移行が可能。
SOQLのガバナ制限にカウントされない。

**本プロジェクトでの用途**:
停滞判定のしきい値（日数）とリマインドメッセージテンプレートを
`StagnantAlertSetting__mdt` で管理。

**カスタム設定との違い**:
| 観点 | カスタムメタデータ | カスタム設定 |
|------|------------------|------------|
| デプロイ | メタデータに含まれる | データとして移行 |
| SOQL制限 | カウントされない | カウントされる |
| テスト | @IsTestで参照可能 | @TestSetupで作成 |

**関連ドキュメント**:
- [アーキテクチャ設計書](./architecture.md)

**参考**: https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_custommetadatatypes.htm
```

### 略語・頭字語の定義

**原則**:
- 正式名称を明記
- Salesforce固有の略語は特に丁寧に定義
- 初出時は略語と正式名称を併記

**例**:
```markdown
## FLS
**正式名称**: Field-Level Security（項目レベルセキュリティ）

**意味**: Salesforceの項目単位のアクセス制御。
プロファイルや権限セットで項目ごとに参照・編集の権限を制御する。

**本プロジェクトでの使用**:
Apexクラスで WITH SECURITY_ENFORCED を使用してFLSを尊重。
営業管理者と一般営業担当で参照可能な項目を分離。

**関連用語**:
- [CRUD](#crud): オブジェクトレベルのアクセス制御
- [OWD](#owd): レコードレベルのデフォルト共有設定

## CRUD
**正式名称**: Create, Read, Update, Delete

**意味**: Salesforceのオブジェクトレベルのアクセス制御。
プロファイルや権限セットでオブジェクトごとに作成・参照・更新・削除の権限を制御する。

**本プロジェクトでの使用**:
StagnantAlertSetting__mdt は管理者のみCRUD、営業管理者はRead のみ。

## OWD
**正式名称**: Organization-Wide Defaults（組織のデフォルト共有設定）

**意味**: Salesforceのレコードレベルアクセスのベースライン設定。
全ユーザーに対するデフォルトのレコードアクセスレベルを定義する。

**設定例**:
- Private: 所有者とその上位ロールのみアクセス可能
- Public Read Only: 全ユーザーが参照可能
- Public Read/Write: 全ユーザーが参照・編集可能

## LWC
**正式名称**: Lightning Web Components

**意味**: Salesforceの標準Webコンポーネントフレームワーク。
Web標準（HTML, JavaScript, CSS）をベースとしたUIコンポーネント。

**本プロジェクトでの使用**:
停滞商談リストコンポーネント（stagnantOpportunityList）を
商談レコードページに配置。

**参考**: https://developer.salesforce.com/docs/platform/lwc/guide
```

### アーキテクチャ用語の定義

**例**:
```markdown
## ガバナ制限 (Governor Limits)

**定義**: Salesforceのマルチテナント環境でリソースの公平な利用を保証するために
設けられた実行制限。1トランザクション内で使用できるSOQLクエリ数、DML操作数、
CPU時間、ヒープサイズなどに上限がある。

**主要な制限値**:
| 制限項目 | 同期 | 非同期 |
|---------|------|-------|
| SOQLクエリ数 | 100 | 200 |
| SOQLクエリ行数 | 50,000 | 50,000 |
| DML操作数 | 150 | 150 |
| CPU時間 | 10,000ms | 60,000ms |
| ヒープサイズ | 6MB | 12MB |

**本プロジェクトでの対応**:
- SOQLクエリを2回に抑える設計（Opportunity + OpportunityFieldHistory）
- ループ内SOQLの禁止
- 一括DML処理

**関連ドキュメント**:
- [アーキテクチャ設計書](./architecture.md#ガバナ制限対応設計)
- [開発ガイドライン](./development-guidelines.md#ガバナ制限対応)

**参考**: https://developer.salesforce.com/docs/atlas.en-us.apexcode.meta/apexcode/apex_gov_limits.htm
```

## 状態遷移の定義

**例**:
```markdown
## 商談フェーズ (Opportunity Stage)

**定義**: 商談の営業プロセスにおける現在の段階を示す選択リスト項目

**API名**: `StageName`

**取りうる値**:

| フェーズ | 意味 | 確度 | 次のフェーズ |
|---------|------|------|------------|
| Prospecting | 見込み調査 | 10% | Qualification |
| Qualification | 選定 | 25% | Needs Analysis |
| Needs Analysis | ニーズ分析 | 50% | Proposal/Price Quote |
| Proposal/Price Quote | 提案/見積 | 60% | Negotiation/Review |
| Negotiation/Review | 交渉/レビュー | 75% | Closed Won / Closed Lost |
| Closed Won | 受注 | 100% | - |
| Closed Lost | 失注 | 0% | - |

**状態遷移図**:
```mermaid
stateDiagram-v2
    [*] --> Prospecting: 商談作成
    Prospecting --> Qualification
    Qualification --> NeedsAnalysis
    NeedsAnalysis --> Proposal
    Proposal --> Negotiation
    Negotiation --> ClosedWon: 受注
    Negotiation --> ClosedLost: 失注
    ClosedWon --> [*]
    ClosedLost --> [*]
```

**停滞判定との関係**:
フェーズの変更がない場合、その商談は「停滞」とみなされる。
停滞日数はOpportunityFieldHistoryのStageName変更履歴から算出する。
```

## エラー・例外の定義

**例**:
```markdown
## AuraHandledException

**定義**: LWCに対してユーザーフレンドリーなエラーメッセージを返すためのApex例外クラス

**発生条件**:
Apexコントローラーのメソッド内でキャッチした例外を、
ユーザーが理解可能なメッセージに変換して再スローする場合。

**使用パターン**:
```java
try {
    // ビジネスロジック
} catch (ConnectApi.ConnectApiException e) {
    throw new AuraHandledException('Chatterへの投稿に失敗しました');
} catch (Exception e) {
    throw new AuraHandledException('予期しないエラーが発生しました');
}
```

**LWC側での処理**:
```javascript
try {
    await apexMethod({ params });
} catch (error) {
    // error.body.message にAuraHandledExceptionのメッセージが入る
    this.showToast('エラー', error.body.message, 'error');
}
```
```

## 用語の保守・更新

### 用語追加のタイミング

**追加すべき時**:
- 新しいカスタムオブジェクトやカスタム項目が追加された
- 新しいビジネス概念が導入された
- チームメンバーからSalesforce用語について質問があった
- 外部システムとの連携が追加された

**追加不要な時**:
- Salesforce公式ドキュメントで十分に定義されている一般的なプラットフォーム用語
- 一度しか使わない一時的な用語

### 更新のワークフロー

1. **用語の追加・変更**: 適切なカテゴリに追加、API名を必ず記載
2. **レビュー**: チームメンバーに共有、定義の妥当性を確認
3. **影響範囲の確認**: 用語を使用している他のドキュメントを確認・更新

## チェックリスト

- [ ] 全ての用語が明確に定義されている
- [ ] Salesforce用語にAPI名が記載されている
- [ ] 業務ドメイン用語とプラットフォーム用語が区別されている
- [ ] 具体例が含まれている
- [ ] 関連用語がリンクされている
- [ ] カテゴリが適切に分類されている
- [ ] 略語にSalesforce固有の略語（FLS, CRUD, OWD, LWC等）が含まれている
- [ ] 状態遷移が図解されている
- [ ] エラーにApex/LWCでの処理パターンが記載されている
- [ ] 索引が整理されている
