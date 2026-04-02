public class RouteWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public Integer routeNumber;
    @AuraEnabled public String origin;
    @AuraEnabled public String destination;
    @AuraEnabled public Decimal distance;
    @AuraEnabled public String roadManager;
    @AuraEnabled public Integer sortOrder;
}
