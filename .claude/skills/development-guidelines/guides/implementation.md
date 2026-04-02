# 実装ガイド（Salesforce向け）

## Apex コーディング規約

### 命名規則

**クラス名**:
```java
// ✅ 良い例: PascalCase、役割が明確
public class StagnantOpportunityController { }
public class StagnantOpportunityService { }
public class StagnantOpportunityWrapper { }

// テストクラス: 対象クラス名 + Test
@IsTest
private class StagnantOpportunityControllerTest { }

// ❌ 悪い例: 曖昧、略語
public class SOCtrl { }
public class Helper { }
```

**メソッド名**:
```java
// ✅ 良い例: camelCase、動詞で始める
public static List<Opportunity> getStagnantOpportunities() { }
public static void postReminder(Id opportunityId) { }
private static Integer calculateStagnantDays(DateTime lastChange) { }

// ❌ 悪い例: 曖昧、名詞のみ
public static List<Opportunity> opportunities() { }
public static void reminder() { }
```

**変数名**:
```java
// ✅ 良い例: camelCase、意味が明確
Integer thresholdDays = 14;
List<Opportunity> stagnantOpportunities = new List<Opportunity>();
Map<Id, DateTime> lastStageChangeDateMap = new Map<Id, DateTime>();
Boolean isStagnant = true;

// 定数: UPPER_SNAKE_CASE
private static final Integer DEFAULT_THRESHOLD_DAYS = 14;
private static final String STAGE_FIELD_NAME = 'StageName';

// ❌ 悪い例: 略語、曖昧
Integer td = 14;
List<Opportunity> opps = new List<Opportunity>();
Map<Id, DateTime> m = new Map<Id, DateTime>();
```

**カスタムオブジェクト・項目のAPI名**:
```
// ✅ 良い例: 意味が明確、PascalCase + __c
オブジェクト: SalesActivity__c
項目: ActivityType__c, ActivityDate__c, NextAction__c

// カスタムメタデータ: __mdt
StagnantAlertSetting__mdt
ThresholdDays__c

// ❌ 悪い例: 略語、曖昧
SA__c
AT__c, AD__c
```

### クラス設計

**with sharing をデフォルトとする**:
```java
// ✅ 推奨: with sharing
public with sharing class StagnantOpportunityController {
    // ユーザーの共有ルールを尊重
}

// without sharing は必要な場合のみ（理由をコメントに記載）
// システム管理処理のため、共有ルールを無視する必要がある
public without sharing class SystemLogService {
    // 管理者権限でのみ実行される処理
}
```

**コントローラー / サービス / ラッパーの分離**:
```java
// コントローラー: LWCとの接点（薄いレイヤー）
public with sharing class StagnantOpportunityController {
    @AuraEnabled(cacheable=true)
    public static List<StagnantOpportunityWrapper> getStagnantOpportunities(String ownerFilter) {
        return StagnantOpportunityService.getStagnantOpportunities(ownerFilter);
    }
}

// サービス: ビジネスロジック
public with sharing class StagnantOpportunityService {
    public static List<StagnantOpportunityWrapper> getStagnantOpportunities(String ownerFilter) {
        // ビジネスロジック実装
    }
}

// ラッパー: データ転送オブジェクト
public class StagnantOpportunityWrapper {
    @AuraEnabled public Id opportunityId;
    @AuraEnabled public String opportunityName;
    @AuraEnabled public Integer stagnantDays;
}
```

### SOQL / DML 規約

**SOQLのベストプラクティス**:
```java
// ✅ 良い例: バルク取得してMap化
Map<Id, List<OpportunityFieldHistory>> historyMap = new Map<Id, List<OpportunityFieldHistory>>();
for (OpportunityFieldHistory h : [
    SELECT OpportunityId, CreatedDate, OldValue, NewValue
    FROM OpportunityFieldHistory
    WHERE OpportunityId IN :opportunityIds
    AND Field = 'StageName'
    ORDER BY CreatedDate DESC
]) {
    if (!historyMap.containsKey(h.OpportunityId)) {
        historyMap.put(h.OpportunityId, new List<OpportunityFieldHistory>());
    }
    historyMap.get(h.OpportunityId).add(h);
}

// ❌ 悪い例: ループ内SOQL（N+1問題）
for (Opportunity opp : opportunities) {
    List<OpportunityFieldHistory> history =
        [SELECT Id FROM OpportunityFieldHistory WHERE OpportunityId = :opp.Id]; // ❌ ガバナ制限違反
}
```

**DMLのベストプラクティス**:
```java
// ✅ 良い例: 一括DML
List<Task> tasksToInsert = new List<Task>();
for (Opportunity opp : stagnantOpps) {
    tasksToInsert.add(new Task(
        Subject = 'フォローアップ: ' + opp.Name,
        WhatId = opp.Id,
        OwnerId = opp.OwnerId
    ));
}
if (!tasksToInsert.isEmpty()) {
    insert tasksToInsert;
}

// ❌ 悪い例: ループ内DML
for (Opportunity opp : stagnantOpps) {
    insert new Task(Subject = 'フォローアップ', WhatId = opp.Id); // ❌ ガバナ制限違反
}
```

### エラーハンドリング

**AuraHandledExceptionパターン**:

> **⚠️ 重要**: `AuraHandledException` のコンストラクタに渡したメッセージは `getMessage()` で取得できない（`"Script-thrown exception"` が返る）。**必ず `setMessage()` を明示的に呼び出すこと。**

```java
// ✅ 良い例: setMessage() を明示的に呼び出す
AuraHandledException e = new AuraHandledException('会社名を入力してください。');
e.setMessage('会社名を入力してください。');
throw e;

// ❌ 悪い例: setMessage() なし → getMessage()が"Script-thrown exception"を返す
throw new AuraHandledException('会社名を入力してください。');
```

```java
// ✅ 良い例: ユーザーフレンドリーなエラーメッセージ
@AuraEnabled
public static void postReminder(Id opportunityId, Integer stagnantDays) {
    try {
        // ビジネスロジック
        ConnectApi.FeedElement feedElement = ConnectApi.ChatterFeeds.postFeedElement(
            null, opportunityId, ConnectApi.FeedElementType.FeedItem, feedInput
        );
    } catch (ConnectApi.ConnectApiException e) {
        AuraHandledException ahe = new AuraHandledException('Chatterへの投稿に失敗しました: ' + e.getMessage());
        ahe.setMessage('Chatterへの投稿に失敗しました: ' + e.getMessage());
        throw ahe;
    } catch (Exception e) {
        AuraHandledException ahe = new AuraHandledException('予期しないエラーが発生しました。管理者に連絡してください。');
        ahe.setMessage('予期しないエラーが発生しました。管理者に連絡してください。');
        throw ahe;
    }
}

// ❌ 悪い例: 生のエラーメッセージをそのまま返す
@AuraEnabled
public static void postReminder(Id opportunityId) {
    // try-catchなし → ユーザーに技術的なエラーメッセージが表示される
    ConnectApi.ChatterFeeds.postFeedElement(...);
}
```

**Nullチェック**:
```java
// ✅ 良い例: Nullチェックとフォールバック
DateTime lastStageChange = historyMap.containsKey(opp.Id)
    ? historyMap.get(opp.Id)[0].CreatedDate
    : opp.CreatedDate; // フォールバック: 項目履歴がない場合はCreatedDateを使用
```

### コメント規約

**ApexDocコメント**:
```java
/**
 * 停滞商談を取得するコントローラークラス
 *
 * 商談のステージが一定期間変更されていないオープン商談を検出し、
 * LWCコンポーネントにデータを提供する。
 */
public with sharing class StagnantOpportunityController {

    /**
     * 停滞商談リストを取得する
     *
     * @param ownerFilter 担当者名フィルタ（部分一致、nullで全件）
     * @return 停滞商談のラッパーリスト（停滞日数降順）
     * @throws AuraHandledException データ取得に失敗した場合
     */
    @AuraEnabled(cacheable=true)
    public static List<StagnantOpportunityWrapper> getStagnantOpportunities(String ownerFilter) {
        // 実装
    }
}
```

**インラインコメント**:
```java
// ✅ 良い例: なぜそうするかを説明
// 項目履歴がない商談はCreatedDateをフォールバックとして使用する
// （項目履歴管理が有効化される前に作成された商談への対応）
DateTime lastChange = opp.CreatedDate;

// ❌ 悪い例: 何をしているかの繰り返し
// 変数に代入する
DateTime lastChange = opp.CreatedDate;
```

## LWC コーディング規約

### コンポーネント命名

```
// ✅ 良い例: camelCase、意味が明確
stagnantOpportunityList/
├── stagnantOpportunityList.html
├── stagnantOpportunityList.js
├── stagnantOpportunityList.css
└── stagnantOpportunityList.js-meta.xml

// ❌ 悪い例: 略語、曖昧
stagOppList/
myComponent/
```

### JavaScript規約

**プロパティ**:
```javascript
// ✅ 良い例: @api / @track / リアクティブプロパティの使い分け
import { LightningElement, api, wire } from 'lwc';

export default class StagnantOpportunityList extends LightningElement {
    // 公開プロパティ（親から受け取る値）
    @api recordId;

    // リアクティブプロパティ（変更時にUIが再レンダリング）
    ownerFilter = '';
    isLoading = false;
    error;

    // プライベートプロパティ（UIに直接影響しない内部状態）
    _stagnantOpportunities = [];
}
```

**Apex呼び出し**:
```javascript
// ✅ 良い例: @wire（読み取り専用データ）
import getStagnantOpportunities from '@salesforce/apex/StagnantOpportunityController.getStagnantOpportunities';

@wire(getStagnantOpportunities, { ownerFilter: '$ownerFilter' })
wiredResult({ error, data }) {
    if (data) {
        this._stagnantOpportunities = data;
        this.error = undefined;
    } else if (error) {
        this.error = error;
        this._stagnantOpportunities = [];
    }
}

// ✅ 良い例: imperative（更新系操作）
import postReminder from '@salesforce/apex/StagnantOpportunityController.postReminder';

async handleRemindClick(event) {
    const oppId = event.target.dataset.id;
    try {
        await postReminder({ opportunityId: oppId, stagnantDays: this.stagnantDays });
        this.showToast('成功', 'リマインドを送信しました', 'success');
    } catch (error) {
        this.showToast('エラー', error.body.message, 'error');
    }
}
```

**`cacheable=true` の使い分けルール**:

`@AuraEnabled(cacheable=true)` は命令的呼び出し（imperative call）でもフレームワークがキャッシュを使用する。同じ引数で再度呼び出すと、サーバーに行かずキャッシュから古いデータが返される。

```java
// ✅ cacheable=true にしてよい: @wireで呼び出す参照系（一覧取得等）
@AuraEnabled(cacheable=true)
public static List<OrderWrapper> getOrders(String statusFilter) { }

// ❌ cacheable=true にしてはいけない: 保存後のリロードや命令的呼び出しで最新データが必要な場合
// @AuraEnabled(cacheable=true) ← 2回目の呼び出しでキャッシュが返り、UIが古いデータに巻き戻る
@AuraEnabled
public static OrderDetailWrapper getOrderDetail(Id orderId) { }
```

**判定基準**:

| パターン | cacheable | 理由 |
|---------|:-:|------|
| `@wire`で呼び出す参照系 | `true` | LDSキャッシュ活用、`refreshApex()`で無効化可能 |
| 命令的呼び出しで最新データが必要 | なし | キャッシュを制御する手段がない |
| 保存・更新操作の後に呼び出す | なし | 古いキャッシュが返り、UIが巻き戻る |

**注意**: `refreshApex()`は`@wire`の結果にのみ使用可能。命令的呼び出しのキャッシュは`refreshApex()`で無効化**できない**。同じメソッドを`@wire`と命令的呼び出しの両方で使う場合は、メソッドを分離すること。

**トースト通知のパターン**:
```javascript
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

showToast(title, message, variant) {
    this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
}
```

**LWCの実装基本原則（SPAとしての制約）**:

LWCコンポーネントは**Single Page Application (SPA)**として設計し、以下の原則を厳守する:

1. **ゼロ・リロード**: ブラウザのフルリロードや標準のページ遷移（NavigationMixin）を一切行わず、単一のコンポーネント内で、あるいはLightning Message Service (LMS)を用いたコンポーネント間のリアクティブな切り替えのみでユーザー体験を完結させる。

2. **リアクティブな状態管理**: JSのプロパティ（@track含む）を用いてアプリの状態（表示モード、編集フラグ、選択データ等）を管理し、状態の変化に応じてUIが動的に切り替わるようにする。

3. **データ取得の最適化**:
   - 参照系はwireサービスを優先し、LDS（Lightning Data Service）のキャッシュを最大限活用する
   - 更新・複雑なロジックのみ命令的Apex（Imperative Apex）を使用する

4. **UIコンポーネントの動的制御**: `if:true`や`lwc:if`を活用し、単一画面内での「一覧 → 詳細 → 編集」といったビューの切り替えをスムーズに実装する。

**SPAパターンの実装例**:

```javascript
// ✅ 良い例: 状態管理によるビュー切り替え
import { LightningElement, api, wire } from 'lwc';
import getOrders from '@salesforce/apex/OrderController.getOrders';
import getOrderDetail from '@salesforce/apex/OrderController.getOrderDetail';

export default class OrderManagement extends LightningElement {
    // 表示モード管理
    currentView = 'list'; // 'list' | 'detail' | 'edit'
    selectedOrderId;
    selectedOrder;

    // リアクティブプロパティ
    orderList = [];
    isLoading = false;
    error;

    // Getter: ビュー表示制御
    get isListView() { return this.currentView === 'list'; }
    get isDetailView() { return this.currentView === 'detail'; }
    get isEditView() { return this.currentView === 'edit'; }

    // wireサービスでデータ取得（LDSキャッシュ活用）
    @wire(getOrders)
    wiredOrders({ error, data }) {
        if (data) {
            this.orderList = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.orderList = [];
        }
    }

    // 詳細ビューへ切り替え
    handleViewDetail(event) {
        this.selectedOrderId = event.detail.orderId;
        this.loadOrderDetail();
        this.currentView = 'detail'; // 状態変更でUIが自動更新
    }

    // 編集ビューへ切り替え
    handleEdit() {
        this.currentView = 'edit';
    }

    // 一覧ビューへ戻る
    handleBackToList() {
        this.currentView = 'list';
        this.selectedOrderId = null;
        this.selectedOrder = null;
    }

    // 命令的Apexでデータ取得
    async loadOrderDetail() {
        this.isLoading = true;
        try {
            this.selectedOrder = await getOrderDetail({ orderId: this.selectedOrderId });
        } catch (error) {
            this.error = error;
        } finally {
            this.isLoading = false;
        }
    }
}
```

**HTMLテンプレートでのビュー切り替え**:

```html
<template>
    <lightning-card title="受注管理">
        <!-- ローディング表示 -->
        <template lwc:if={isLoading}>
            <lightning-spinner alternative-text="読み込み中"></lightning-spinner>
        </template>

        <!-- 一覧ビュー -->
        <template lwc:if={isListView}>
            <lightning-datatable
                key-field="Id"
                data={orderList}
                columns={columns}
                onrowaction={handleViewDetail}>
            </lightning-datatable>
        </template>

        <!-- 詳細ビュー -->
        <template lwc:if={isDetailView}>
            <div class="slds-p-around_medium">
                <lightning-record-view-form
                    record-id={selectedOrderId}
                    object-api-name="Order__c">
                    <lightning-output-field field-name="Name"></lightning-output-field>
                    <lightning-output-field field-name="Amount__c"></lightning-output-field>
                </lightning-record-view-form>
                <div class="slds-m-top_medium">
                    <lightning-button label="編集" onclick={handleEdit}></lightning-button>
                    <lightning-button label="戻る" onclick={handleBackToList}></lightning-button>
                </div>
            </div>
        </template>

        <!-- 編集ビュー -->
        <template lwc:if={isEditView}>
            <lightning-record-edit-form
                record-id={selectedOrderId}
                object-api-name="Order__c"
                onsuccess={handleBackToList}>
                <lightning-input-field field-name="Name"></lightning-input-field>
                <lightning-input-field field-name="Amount__c"></lightning-input-field>
                <lightning-button type="submit" label="保存"></lightning-button>
                <lightning-button label="キャンセル" onclick={handleBackToList}></lightning-button>
            </lightning-record-edit-form>
        </template>

        <!-- エラー表示 -->
        <template lwc:if={error}>
            <p class="slds-text-color_error">{error.body.message}</p>
        </template>
    </lightning-card>
</template>
```

**❌ 禁止パターン: NavigationMixinによるページ遷移**:

```javascript
// ❌ 悪い例: ページ遷移（ブラウザリロードが発生）
import { NavigationMixin } from 'lightning/navigation';

export default class OrderList extends NavigationMixin(LightningElement) {
    handleViewDetail(event) {
        // ❌ 標準ページ遷移は禁止（SPAではない）
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: event.detail.orderId,
                objectApiName: 'Order__c',
                actionName: 'view'
            }
        });
    }
}
```

**マスタデータ参照の実装ルール（lightning-record-picker）**:

マスタデータ（商品、取引先等）の選択UIには、`lightning-combobox`（ドロップダウン）ではなく**`lightning-record-picker`**を使用する。これにより、Apexのデータ取得メソッドやWrapperクラスが不要になり、UI APIの検索・キャッシュ機能を直接活用できる。

```html
<!-- ✅ 良い例: lightning-record-picker（マスタデータ参照） -->
<lightning-record-picker
    label="商品"
    object-api-name="Product__c"
    value={item.productId}
    onchange={handleProductChange}
    variant="label-hidden"
    placeholder="商品を検索..."
    filter={productFilter}
></lightning-record-picker>
```

```html
<!-- ❌ 悪い例: lightning-combobox + Apex取得 -->
<lightning-combobox
    value={item.productId}
    options={productOptions}
    onchange={handleProductChange}
></lightning-combobox>
<!-- ↑ getActiveProducts Apexメソッド + ProductWrapper が別途必要になる -->
```

**lightning-record-picker 実装時の必須チェックリスト**:

1. **`label`属性は必ず指定する**（`variant="label-hidden"`でも省略不可）
   - 省略するとERR_RP009ブロッキングエラー「設定に問題があるため、この項目は読み込めません」が発生
2. **イベントは`event.detail.recordId`で値を取得**（comboboxの`event.detail.value`とは異なる）
3. **フィルタのCheckbox型は`eq`/`ne`のみ対応**、値はJSプリミティブ（`true`/`false`）

**カスタムオブジェクトで必要なメタデータ設定**（標準オブジェクトは不要）:

| 設定項目 | 場所 | 内容 |
|---------|------|------|
| 検索有効化 | object-meta.xml | `<enableSearch>true</enableSearch>` |
| 検索レイアウト | object-meta.xml | `<searchLayouts>`セクション |
| タブ | tab-meta.xml | `CustomTab`の定義 |
| オブジェクト権限 | permissionset-meta.xml | `allowRead=true` |
| タブ可視性 | permissionset-meta.xml | `visibility=Visible` |

```xml
<!-- object-meta.xml に searchLayouts を追加 -->
<searchLayouts>
    <searchResultsAdditionalFields>ProductCode__c</searchResultsAdditionalFields>
    <lookupDialogsAdditionalFields>ProductCode__c</lookupDialogsAdditionalFields>
</searchLayouts>
```

**注意**: 必須フィールド（`required=true`）は`fieldPermissions`に含められない（デプロイエラー）。必須フィールドはオブジェクトレベルのアクセス権で自動的にアクセス可能。

**LWCからApexへのデータ受け渡しルール（ネストされたオブジェクトの制約）**:

LWCからApexメソッドにデータを渡す際、**ネストされたオブジェクト（オブジェクト内にリストやオブジェクトを含む構造）は正しくデシリアライズされない**。これはSalesforceプラットフォームの既知の制約である。

- **フラットなオブジェクト**: Wrapper直接渡しで問題なし（例: `Id`, `String`, `Date`, `Decimal` のみのクラス）
- **ネストされたオブジェクト**: LWC側で `JSON.stringify()` → Apex側で `String` 受け取り → `JSON.deserialize()` を必ず使用

```javascript
// ✅ 良い例: JSON文字列化して送信
const request = { orderId: this.orderId, items: this.orderItems.map(item => ({
    itemId: item.id, productId: item.productId, quantity: item.quantity
}))};
const result = await saveOrder({ requestJson: JSON.stringify(request) });
```

```javascript
// ❌ 悪い例: ネストされたオブジェクトを直接渡す（デシリアライズ失敗）
const result = await saveOrder({ request });
```

```java
// ✅ Apex側: Stringで受け取りJSON.deserializeする
@AuraEnabled
public static Id saveOrder(String requestJson) {
    OrderSaveRequest request = (OrderSaveRequest) JSON.deserialize(requestJson, OrderSaveRequest.class);
    // ...
}
```

```java
// ❌ Apex側: ネストされたWrapperを直接引数にしない
@AuraEnabled
public static Id saveOrder(OrderSaveRequest request) { // items内のデータが消失する
    // ...
}
```

**判定基準**: `@AuraEnabled` メソッドの引数に使うWrapperクラスが、内部に `List<別のクラス>` や別のWrapperクラスへの参照を持つ場合は、必ずJSON方式を採用する。

**重要な注意点**:
- **NavigationMixinは使用禁止**: ページ遷移ではなく、状態管理によるビュー切り替えを実装する
- **LMSの活用**: 複数コンポーネント間の通信が必要な場合はLightning Message Serviceを使用する
- **LDSキャッシュの活用**: `lightning-record-view-form`、`lightning-record-edit-form`、`@wire(getRecord)`などのLDSコンポーネントを優先し、Apexの負荷を軽減する
- カスタムコンポーネントをRecordPageで使用する場合は、`js-meta.xml`に`<target>lightning__RecordPage</target>`を追加する

### HTML規約

```html
<!-- ✅ 良い例: SLDSクラスの活用、条件分岐 -->
<template>
    <lightning-card title="停滞商談アラート">
        <!-- ローディング表示 -->
        <template lwc:if={isLoading}>
            <lightning-spinner alternative-text="読み込み中"></lightning-spinner>
        </template>

        <!-- データ表示 -->
        <template lwc:if={hasData}>
            <lightning-datatable
                key-field="opportunityId"
                data={stagnantOpportunities}
                columns={columns}>
            </lightning-datatable>
        </template>

        <!-- 空状態 -->
        <template lwc:if={isEmpty}>
            <div class="slds-align_absolute-center slds-p-around_medium">
                <p>停滞している商談はありません</p>
            </div>
        </template>

        <!-- エラー表示 -->
        <template lwc:if={error}>
            <p class="slds-text-color_error">{errorMessage}</p>
        </template>
    </lightning-card>
</template>
```

## セキュリティ規約

### CRUD/FLSチェック

```java
// ✅ 推奨: SOQL WITH SECURITY_ENFORCED
List<Opportunity> opps = [
    SELECT Id, Name, OwnerId, Amount, StageName
    FROM Opportunity
    WHERE IsClosed = false
    WITH SECURITY_ENFORCED
];

// ✅ 代替: stripInaccessible
List<Opportunity> opps = [SELECT Id, Name, Amount FROM Opportunity];
SObjectAccessDecision decision = Security.stripInaccessible(AccessType.READABLE, opps);
List<Opportunity> sanitizedOpps = decision.getRecords();
```

### SOQLインジェクション防止

```java
// ✅ 良い例: バインド変数を使用
String ownerFilter = '%' + String.escapeSingleQuotes(filterInput) + '%';
List<Opportunity> opps = [
    SELECT Id, Name FROM Opportunity
    WHERE Owner.Name LIKE :ownerFilter
];

// ❌ 悪い例: 動的SOQL（文字列連結）
String query = 'SELECT Id FROM Opportunity WHERE Owner.Name LIKE \'%' + filterInput + '%\''; // ❌ インジェクション脆弱性
```

## テストコード規約

### テストクラスの構造

```java
@IsTest
private class StagnantOpportunityControllerTest {

    @TestSetup
    static void setup() {
        // テストデータ作成（全テストメソッドで共有）
        List<Opportunity> testOpps = new List<Opportunity>();
        for (Integer i = 0; i < 200; i++) {
            testOpps.add(new Opportunity(
                Name = 'Test Opp ' + i,
                StageName = 'Prospecting',
                CloseDate = Date.today().addDays(30)
            ));
        }
        insert testOpps;
    }

    @IsTest
    static void getStagnantOpportunities_withStagnant_returnsResults() {
        // Given: テストデータは@TestSetupで作成済み

        // When
        Test.startTest();
        List<StagnantOpportunityWrapper> results =
            StagnantOpportunityController.getStagnantOpportunities(null);
        Test.stopTest();

        // Then
        Assert.areNotEqual(0, results.size(), '停滞商談が検出されること');
    }

    @IsTest
    static void getStagnantOpportunities_noStagnant_returnsEmpty() {
        // Given: ステージを変更して停滞状態を解消
        List<Opportunity> opps = [SELECT Id FROM Opportunity LIMIT 10];
        for (Opportunity opp : opps) {
            opp.StageName = 'Qualification';
        }
        update opps;

        // When
        Test.startTest();
        List<StagnantOpportunityWrapper> results =
            StagnantOpportunityController.getStagnantOpportunities(null);
        Test.stopTest();

        // Then: 直近変更した商談は停滞リストに含まれない
        // （しきい値による判定の検証）
    }
}
```

### テスト命名規則

**パターン**: `メソッド名_条件_期待結果`

```java
// ✅ 良い例
@IsTest static void getStagnantOpportunities_withStagnant_returnsResults() { }
@IsTest static void getStagnantOpportunities_noStagnant_returnsEmpty() { }
@IsTest static void getStagnantOpportunities_withOwnerFilter_returnsFiltered() { }
@IsTest static void postReminder_validOpportunity_postsChatterFeed() { }
@IsTest static void postReminder_invalidId_throwsException() { }

// ❌ 悪い例
@IsTest static void test1() { }
@IsTest static void testMethod() { }
```

### テストのベストプラクティス

```java
// ✅ Test.startTest() / Test.stopTest() でガバナ制限をリセット
@IsTest
static void bulkTest() {
    // Given: 大量データ作成
    // (TestSetupのデータを使用)

    Test.startTest(); // ガバナ制限リセット
    // When: テスト対象のメソッド実行
    List<StagnantOpportunityWrapper> results =
        StagnantOpportunityController.getStagnantOpportunities(null);
    Test.stopTest();

    // Then: アサーション
    Assert.isTrue(results.size() > 0, '結果が返ること');
}

// ✅ SeeAllData=false（デフォルト）を維持
// テストデータは@TestSetupまたはテストメソッド内で作成する
// 本番データに依存しない

// ✅ Assert クラスを使用（System.assert は非推奨）
Assert.areEqual(expected, actual, 'エラーメッセージ');
Assert.isTrue(condition, 'エラーメッセージ');
Assert.isNotNull(value, 'エラーメッセージ');
```

## Prompt Builder 実装ガイド

### GenAiPromptTemplate メタデータ

Prompt Builderテンプレートの作成時は、公式ドキュメントが不十分なため**Orgからサンプルをretrieveしてスキーマを確認する**のが最も確実。

```bash
# Orgからテンプレートを取得してスキーマを確認
sf project retrieve start --metadata GenAiPromptTemplate --target-org <OrgAlias>
```

**XMLスキーマの正しい構造**:
```xml
<?xml version="1.0" encoding="UTF-8"?>
<GenAiPromptTemplate xmlns="http://soap.sforce.com/2006/04/metadata">
    <developerName>Template_Api_Name</developerName>
    <masterLabel>テンプレート表示名</masterLabel>
    <!-- overridable: Orgが自動付与 -->
    <templateVersions>
        <content>プロンプト本文。変数参照は {!$Input:変数名} 形式</content>
        <inputs>
            <apiName>変数名</apiName>
            <definition>primitive://String</definition>  <!-- JSON形式ではない -->
            <masterLabel>表示ラベル</masterLabel>
            <referenceName>Input:変数名</referenceName>  <!-- Input:プレフィックス必須 -->
            <required>true</required>
        </inputs>
        <primaryModel>sfdc_ai__DefaultOpenAIGPT4OmniMini</primaryModel>
        <status>Published</status>
        <!-- versionIdentifier: Orgが自動生成するハッシュ値 -->
    </templateVersions>
    <type>einstein_gpt__flex</type>      <!-- トップレベルに配置 -->
    <visibility>Global</visibility>       <!-- トップレベルに配置 -->
</GenAiPromptTemplate>
```

**よくある間違い**:

| 間違い | 正しい形式 |
|--------|-----------|
| `<type>` を `templateVersions` 内に配置 | トップレベルに配置 |
| `<templateType>` を使う | `<type>` が正しい要素名 |
| `definition` に `{"type":"string"}` | `primitive://String` |
| `referenceName` に `companyName` | `Input:companyName` |
| プロンプト内変数を `{!Input:var}` | `{!$Input:var}`（`$`が必要） |

**デプロイ**:
- `sf project deploy start` で通常メタデータとしてデプロイ可能（Agent Scriptの `sf agent publish` とは異なる）
- **APIバージョン66.0以上が必要**（65.0では `outputLanguageMode` エラー）
- `activeVersionIdentifier` / `versionIdentifier` はデプロイ時に不要（Orgが自動付与）

### ConnectApi.EinsteinLLM でのプロンプト実行

```java
// ✅ 良い例: Prompt Builderテンプレートの実行パターン
public with sharing class CompanyInfoController {
    private static final String TEMPLATE_NAME = 'Get_Company_Info';

    @AuraEnabled
    public static String getCompanyInfo(String companyName) {
        if (String.isBlank(companyName)) {
            AuraHandledException e = new AuraHandledException('会社名を入力してください。');
            e.setMessage('会社名を入力してください。');
            throw e;
        }

        try {
            // 入力パラメータのキー形式: "Input:apiName"
            Map<String, ConnectApi.WrappedValue> inputParams = new Map<String, ConnectApi.WrappedValue>();
            ConnectApi.WrappedValue companyNameValue = new ConnectApi.WrappedValue();
            companyNameValue.value = companyName;
            inputParams.put('Input:companyName', companyNameValue);

            ConnectApi.EinsteinPromptTemplateGenerationsInput templateInput =
                new ConnectApi.EinsteinPromptTemplateGenerationsInput();
            templateInput.additionalConfig = new ConnectApi.EinsteinLlmAdditionalConfigInput();
            templateInput.additionalConfig.applicationName = 'PromptBuilderPreview';
            templateInput.isPreview = false;
            templateInput.inputParams = inputParams;

            ConnectApi.EinsteinPromptTemplateGenerationsRepresentation result =
                ConnectApi.EinsteinLLM.generateMessagesForPromptTemplate(
                    TEMPLATE_NAME,
                    templateInput
                );

            return result.generations[0].text;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException('企業情報の取得に失敗しました: ' + e.getMessage());
            ahe.setMessage('企業情報の取得に失敗しました: ' + e.getMessage());
            throw ahe;
        }
    }
}
```

### ConnectApi のテスト戦略

テスト環境ではConnectApiが利用不可（モック不可）のため、**try-catchパターンでカバレッジを確保**する:

```java
@IsTest
static void testConnectApiCall() {
    Test.startTest();
    try {
        CompanyInfoController.getCompanyInfo('株式会社テスト');
    } catch (AuraHandledException e) {
        // ConnectApiがテスト環境で利用不可のため例外が発生する
        // 例外ハンドリングのカバレッジを確保
        Assert.isTrue(e.getMessage().contains('企業情報の取得に失敗しました'),
            'Expected ConnectApi error to be wrapped: ' + e.getMessage());
    }
    Test.stopTest();
}
```

> **ポイント**: 入力バリデーション（null/空文字/空白）テスト + ConnectApi例外テストの組み合わせで85%カバレッジを達成可能。

## チェックリスト

実装完了前に確認:

### Apex コード品質
- [ ] クラス名・メソッド名・変数名が命名規則に従っている
- [ ] with sharing が適切に設定されている
- [ ] SOQLがループ外で実行されている（N+1問題なし）
- [ ] DMLが一括実行されている
- [ ] ガバナ制限を考慮した設計になっている

### セキュリティ
- [ ] SOQL に WITH SECURITY_ENFORCED または stripInaccessible を使用
- [ ] 動的SOQLでバインド変数を使用（インジェクション防止）
- [ ] 機密情報がハードコードされていない

### エラーハンドリング
- [ ] @AuraEnabled メソッドに try-catch がある
- [ ] AuraHandledException でユーザーフレンドリーなメッセージを返している
- [ ] Null チェックが適切に実装されている

### LWC
- [ ] コンポーネント名が camelCase になっている
- [ ] @wire は読み取り専用、imperative は更新系に使い分けている
- [ ] エラー時にトースト通知またはエラーパネルを表示している
- [ ] SLDS クラスを活用している

### テスト
- [ ] テストカバレッジが85%以上（最低75%）
- [ ] 正常系・異常系・境界値・バルクテストがある
- [ ] @TestSetup でテストデータを作成している
- [ ] Test.startTest() / Test.stopTest() を使用している
- [ ] Assert クラスでアサーションしている
