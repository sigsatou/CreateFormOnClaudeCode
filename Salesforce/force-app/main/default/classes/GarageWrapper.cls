public class GarageWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public String address;
    @AuraEnabled public Boolean sameAsOffice;
    @AuraEnabled public Decimal capacity;
    @AuraEnabled public Decimal distanceFromOffice;
    @AuraEnabled public Boolean adjacentToOffice;
    @AuraEnabled public String ownership;
    @AuraEnabled public String coverType;
    @AuraEnabled public Integer sortOrder;
}
