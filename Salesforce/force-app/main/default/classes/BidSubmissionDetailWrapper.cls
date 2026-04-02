public class BidSubmissionDetailWrapper {
    @AuraEnabled public BidSubmissionWrapper header;
    @AuraEnabled public List<BidCompanyExperienceWrapper> companyExperiences;
    @AuraEnabled public List<BidEngineerAssignmentWrapper> engineerAssignments;
}
