public class BidEngineerAssignmentWrapper {
    @AuraEnabled public Id id;
    @AuraEnabled public String engineerName;
    @AuraEnabled public String engineerFurigana;
    @AuraEnabled public String hasQualification;
    @AuraEnabled public Date qualificationDate;
    @AuraEnabled public String certificateNumber;
    @AuraEnabled public Integer sortOrder;
    @AuraEnabled public List<BidEngineerExperienceWrapper> experiences;
}
