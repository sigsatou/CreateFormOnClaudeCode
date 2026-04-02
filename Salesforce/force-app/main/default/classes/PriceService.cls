public with sharing class PriceService {

    public static Decimal findUnitPrice(Id productId, Integer quantity) {
        Date today = Date.today();
        List<PriceTable__c> priceTables = [
            SELECT UnitPrice__c
            FROM PriceTable__c
            WHERE Product__c = :productId
            AND MinQuantity__c <= :quantity
            AND MaxQuantity__c >= :quantity
            AND (EffectiveFrom__c = null OR EffectiveFrom__c <= :today)
            AND (EffectiveTo__c = null OR EffectiveTo__c >= :today)
            LIMIT 1
        ];
        if (priceTables.isEmpty()) {
            return null;
        }
        return priceTables[0].UnitPrice__c;
    }
}
