public class BidSubmissionSaveRequest {
    @AuraEnabled public Id bidSubmissionId;
    @AuraEnabled public String companyName;
    @AuraEnabled public String companyFurigana;
    @AuraEnabled public String projectName;
    @AuraEnabled public String jvType;
    @AuraEnabled public Date submissionDate;
    @AuraEnabled public List<CompanyExperienceRequest> companyExperiences;
    @AuraEnabled public List<EngineerAssignmentRequest> engineerAssignments;

    public class CompanyExperienceRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public String constructionName;
        @AuraEnabled public String ordererType;
        @AuraEnabled public Integer sortOrder;
    }

    public class EngineerAssignmentRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public String engineerName;
        @AuraEnabled public String engineerFurigana;
        @AuraEnabled public String hasQualification;
        @AuraEnabled public Date qualificationDate;
        @AuraEnabled public String certificateNumber;
        @AuraEnabled public Integer sortOrder;
        @AuraEnabled public List<EngineerExperienceRequest> experiences;
    }

    public class EngineerExperienceRequest {
        @AuraEnabled public Id id;
        @AuraEnabled public String constructionName;
        @AuraEnabled public String jobRole;
        @AuraEnabled public String ordererType;
        @AuraEnabled public Integer sortOrder;
    }
}
