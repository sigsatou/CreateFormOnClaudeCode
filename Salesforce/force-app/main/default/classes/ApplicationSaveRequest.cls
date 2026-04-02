public class ApplicationSaveRequest {
    @AuraEnabled public Id applicationId;
    @AuraEnabled public Date applicationDate;
    @AuraEnabled public String transportBureau;
    @AuraEnabled public String applicantPostalCode;
    @AuraEnabled public String applicantAddress;
    @AuraEnabled public String applicantName;
    @AuraEnabled public String applicantFurigana;
    @AuraEnabled public String representativeName;
    @AuraEnabled public String representativeFurigana;
    @AuraEnabled public String contactName;
    @AuraEnabled public String contactFurigana;
    @AuraEnabled public String contactDepartment;
    @AuraEnabled public String contactPhone;
    @AuraEnabled public String contactFax;
    @AuraEnabled public String contactEmail;
    @AuraEnabled public String mainOfficeName;
    @AuraEnabled public String mainOfficeAddress;
    @AuraEnabled public String mainOfficePhone;
    @AuraEnabled public String mainOfficeOwnership;
    @AuraEnabled public Boolean mainOfficeSameAsApplicant;
    @AuraEnabled public String personalLiabilityType;
    @AuraEnabled public Decimal personalLiabilityAmount;
    @AuraEnabled public String propertyLiabilityType;
    @AuraEnabled public Decimal propertyLiabilityAmount;
    @AuraEnabled public String transportTermsType;
    @AuraEnabled public List<RouteRequest> routes;
    @AuraEnabled public List<OfficeRequest> offices;
    @AuraEnabled public List<VehicleRequest> vehicles;
    @AuraEnabled public List<Id> deletedRouteIds;
    @AuraEnabled public List<Id> deletedOfficeIds;
    @AuraEnabled public List<Id> deletedVehicleIds;
    @AuraEnabled public List<Id> deletedGarageIds;

    public class RouteRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public Integer routeNumber;
        @AuraEnabled public String origin;
        @AuraEnabled public String destination;
        @AuraEnabled public Decimal distance;
        @AuraEnabled public String roadManager;
        @AuraEnabled public Integer sortOrder;
    }

    public class OfficeRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String address;
        @AuraEnabled public String phone;
        @AuraEnabled public String fax;
        @AuraEnabled public String ownership;
        @AuraEnabled public Boolean sameAsMainOffice;
        @AuraEnabled public Integer sortOrder;
        @AuraEnabled public List<GarageRequest> garages;
    }

    public class GarageRequest {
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

    public class VehicleRequest {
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
}
