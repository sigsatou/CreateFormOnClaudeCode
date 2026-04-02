public class OfficeWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public String address;
    @AuraEnabled public String phone;
    @AuraEnabled public String fax;
    @AuraEnabled public String ownership;
    @AuraEnabled public Boolean sameAsMainOffice;
    @AuraEnabled public Integer sortOrder;
    @AuraEnabled public List<GarageWrapper> garages;
}
