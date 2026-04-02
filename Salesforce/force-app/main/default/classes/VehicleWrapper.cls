public class VehicleWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String name;
    @AuraEnabled public String registrationNumber;
    @AuraEnabled public String chassisNumber;
    @AuraEnabled public String carModel;
    @AuraEnabled public String modelYear;
    @AuraEnabled public Integer passengerCapacity;
    @AuraEnabled public Decimal length;
    @AuraEnabled public Decimal width;
    @AuraEnabled public Decimal height;
    @AuraEnabled public Decimal weight;
    @AuraEnabled public String ownershipType;
    @AuraEnabled public Integer sortOrder;
}
