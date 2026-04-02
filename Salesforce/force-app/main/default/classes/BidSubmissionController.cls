public with sharing class BidSubmissionController {

    @AuraEnabled(cacheable=true)
    public static List<BidSubmissionWrapper> getBidSubmissions(String statusFilter) {
        try {
            List<BidSubmission__c> submissions;
            if (String.isBlank(statusFilter)) {
                submissions = [
                    SELECT Id, Name, CompanyName__c, CompanyFurigana__c,
                           ProjectName__c, JvType__c, SubmissionDate__c, Status__c
                    FROM BidSubmission__c
                    ORDER BY CreatedDate DESC
                    LIMIT 200
                ];
            } else {
                submissions = [
                    SELECT Id, Name, CompanyName__c, CompanyFurigana__c,
                           ProjectName__c, JvType__c, SubmissionDate__c, Status__c
                    FROM BidSubmission__c
                    WHERE Status__c = :statusFilter
                    ORDER BY CreatedDate DESC
                    LIMIT 200
                ];
            }
            return toBidSubmissionWrappers(submissions);
        } catch (Exception e) {
            throw new AuraHandledException('データの取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static BidSubmissionDetailWrapper getBidSubmissionDetail(Id bidSubmissionId) {
        try {
            BidSubmission__c sub = [
                SELECT Id, Name, CompanyName__c, CompanyFurigana__c,
                       ProjectName__c, JvType__c, SubmissionDate__c, Status__c,
                       (SELECT Id, ConstructionName__c, OrdererType__c, SortOrder__c
                        FROM BidCompanyExperiences__r
                        ORDER BY SortOrder__c ASC NULLS LAST, Name ASC),
                       (SELECT Id, EngineerName__c, EngineerFurigana__c,
                               HasQualification__c, QualificationDate__c,
                               CertificateNumber__c, SortOrder__c
                        FROM BidEngineerAssignments__r
                        ORDER BY SortOrder__c ASC NULLS LAST, Name ASC)
                FROM BidSubmission__c
                WHERE Id = :bidSubmissionId
                LIMIT 1
            ];

            // 技術者IDを収集して工事経験を一括取得
            Set<Id> assignmentIds = new Set<Id>();
            for (BidEngineerAssignment__c a : sub.BidEngineerAssignments__r) {
                assignmentIds.add(a.Id);
            }

            Map<Id, List<BidEngineerExperienceWrapper>> experiencesByAssignment = new Map<Id, List<BidEngineerExperienceWrapper>>();
            if (!assignmentIds.isEmpty()) {
                List<BidEngineerExperience__c> allExperiences = [
                    SELECT Id, BidEngineerAssignment__c, ConstructionName__c,
                           JobRole__c, OrdererType__c, SortOrder__c
                    FROM BidEngineerExperience__c
                    WHERE BidEngineerAssignment__c IN :assignmentIds
                    ORDER BY SortOrder__c ASC NULLS LAST, Name ASC
                ];
                for (BidEngineerExperience__c exp : allExperiences) {
                    if (!experiencesByAssignment.containsKey(exp.BidEngineerAssignment__c)) {
                        experiencesByAssignment.put(exp.BidEngineerAssignment__c, new List<BidEngineerExperienceWrapper>());
                    }
                    experiencesByAssignment.get(exp.BidEngineerAssignment__c).add(toExperienceWrapper(exp));
                }
            }

            BidSubmissionDetailWrapper detail = new BidSubmissionDetailWrapper();
            detail.header = toBidSubmissionWrapper(sub);
            detail.companyExperiences = new List<BidCompanyExperienceWrapper>();
            for (BidCompanyExperience__c ce : sub.BidCompanyExperiences__r) {
                detail.companyExperiences.add(toCompanyExperienceWrapper(ce));
            }
            detail.engineerAssignments = new List<BidEngineerAssignmentWrapper>();
            for (BidEngineerAssignment__c ea : sub.BidEngineerAssignments__r) {
                BidEngineerAssignmentWrapper aw = toEngineerAssignmentWrapper(ea);
                aw.experiences = experiencesByAssignment.containsKey(ea.Id)
                    ? experiencesByAssignment.get(ea.Id)
                    : new List<BidEngineerExperienceWrapper>();
                detail.engineerAssignments.add(aw);
            }
            return detail;
        } catch (Exception e) {
            throw new AuraHandledException('データの取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Id saveBidSubmission(String requestJson) {
        try {
            BidSubmissionSaveRequest request = (BidSubmissionSaveRequest) JSON.deserialize(
                requestJson, BidSubmissionSaveRequest.class
            );

            if (String.isBlank(request.companyName)) {
                throw new AuraHandledException('提出者（会社名）を入力してください');
            }
            if (String.isBlank(request.projectName)) {
                throw new AuraHandledException('案件名を入力してください');
            }

            // 親レコードの保存
            BidSubmission__c sub;
            if (request.bidSubmissionId != null) {
                sub = [SELECT Id, Status__c FROM BidSubmission__c WHERE Id = :request.bidSubmissionId LIMIT 1];
                sub.CompanyName__c = request.companyName;
                sub.CompanyFurigana__c = request.companyFurigana;
                sub.ProjectName__c = request.projectName;
                sub.JvType__c = request.jvType;
                sub.SubmissionDate__c = request.submissionDate;
                update sub;
            } else {
                sub = new BidSubmission__c(
                    CompanyName__c = request.companyName,
                    CompanyFurigana__c = request.companyFurigana,
                    ProjectName__c = request.projectName,
                    JvType__c = request.jvType,
                    SubmissionDate__c = request.submissionDate,
                    Status__c = '作成中'
                );
                insert sub;
            }

            // 会社施工実績の保存
            if (request.companyExperiences != null) {
                List<BidCompanyExperience__c> ceToUpsert = new List<BidCompanyExperience__c>();
                for (BidSubmissionSaveRequest.CompanyExperienceRequest ceReq : request.companyExperiences) {
                    BidCompanyExperience__c ce = new BidCompanyExperience__c();
                    if (ceReq.id != null) {
                        ce.Id = ceReq.id;
                    } else {
                        ce.BidSubmission__c = sub.Id;
                    }
                    ce.ConstructionName__c = ceReq.constructionName;
                    ce.OrdererType__c = ceReq.ordererType;
                    ce.SortOrder__c = ceReq.sortOrder;
                    ceToUpsert.add(ce);
                }
                if (!ceToUpsert.isEmpty()) {
                    upsert ceToUpsert;
                }
            }

            // 配置予定技術者の保存
            if (request.engineerAssignments != null) {
                List<BidEngineerAssignment__c> eaToUpsert = new List<BidEngineerAssignment__c>();
                for (BidSubmissionSaveRequest.EngineerAssignmentRequest eaReq : request.engineerAssignments) {
                    BidEngineerAssignment__c ea = new BidEngineerAssignment__c();
                    if (eaReq.id != null) {
                        ea.Id = eaReq.id;
                    } else {
                        ea.BidSubmission__c = sub.Id;
                    }
                    ea.EngineerName__c = eaReq.engineerName;
                    ea.EngineerFurigana__c = eaReq.engineerFurigana;
                    ea.HasQualification__c = eaReq.hasQualification;
                    ea.QualificationDate__c = eaReq.qualificationDate;
                    ea.CertificateNumber__c = eaReq.certificateNumber;
                    ea.SortOrder__c = eaReq.sortOrder;
                    eaToUpsert.add(ea);
                }
                if (!eaToUpsert.isEmpty()) {
                    upsert eaToUpsert;
                }

                // 技術者工事経験の保存
                List<BidEngineerExperience__c> eeToUpsert = new List<BidEngineerExperience__c>();
                for (Integer i = 0; i < request.engineerAssignments.size(); i++) {
                    BidSubmissionSaveRequest.EngineerAssignmentRequest eaReq = request.engineerAssignments[i];
                    Id assignmentId = eaToUpsert[i].Id;
                    if (eaReq.experiences != null) {
                        for (BidSubmissionSaveRequest.EngineerExperienceRequest eeReq : eaReq.experiences) {
                            BidEngineerExperience__c ee = new BidEngineerExperience__c();
                            if (eeReq.id != null) {
                                ee.Id = eeReq.id;
                            } else {
                                ee.BidEngineerAssignment__c = assignmentId;
                            }
                            ee.ConstructionName__c = eeReq.constructionName;
                            ee.JobRole__c = eeReq.jobRole;
                            ee.OrdererType__c = eeReq.ordererType;
                            ee.SortOrder__c = eeReq.sortOrder;
                            eeToUpsert.add(ee);
                        }
                    }
                }
                if (!eeToUpsert.isEmpty()) {
                    upsert eeToUpsert;
                }
            }

            return sub.Id;
        } catch (AuraHandledException e) {
            throw e;
        } catch (Exception e) {
            throw new AuraHandledException('データの保存に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void deleteBidSubmission(Id bidSubmissionId) {
        try {
            delete [SELECT Id FROM BidSubmission__c WHERE Id = :bidSubmissionId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('削除に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void deleteCompanyExperience(Id experienceId) {
        try {
            delete [SELECT Id FROM BidCompanyExperience__c WHERE Id = :experienceId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('削除に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void deleteEngineerAssignment(Id assignmentId) {
        try {
            delete [SELECT Id FROM BidEngineerAssignment__c WHERE Id = :assignmentId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('削除に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void deleteEngineerExperience(Id experienceId) {
        try {
            delete [SELECT Id FROM BidEngineerExperience__c WHERE Id = :experienceId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('削除に失敗しました: ' + e.getMessage());
        }
    }

    // ヘルパーメソッド
    private static List<BidSubmissionWrapper> toBidSubmissionWrappers(List<BidSubmission__c> submissions) {
        List<BidSubmissionWrapper> wrappers = new List<BidSubmissionWrapper>();
        for (BidSubmission__c sub : submissions) {
            wrappers.add(toBidSubmissionWrapper(sub));
        }
        return wrappers;
    }

    private static BidSubmissionWrapper toBidSubmissionWrapper(BidSubmission__c sub) {
        BidSubmissionWrapper w = new BidSubmissionWrapper();
        w.id = sub.Id;
        w.name = sub.Name;
        w.companyName = sub.CompanyName__c;
        w.companyFurigana = sub.CompanyFurigana__c;
        w.projectName = sub.ProjectName__c;
        w.jvType = sub.JvType__c;
        w.submissionDate = sub.SubmissionDate__c;
        w.status = sub.Status__c;
        return w;
    }

    private static BidCompanyExperienceWrapper toCompanyExperienceWrapper(BidCompanyExperience__c ce) {
        BidCompanyExperienceWrapper w = new BidCompanyExperienceWrapper();
        w.id = ce.Id;
        w.constructionName = ce.ConstructionName__c;
        w.ordererType = ce.OrdererType__c;
        w.sortOrder = ce.SortOrder__c != null ? ce.SortOrder__c.intValue() : null;
        return w;
    }

    private static BidEngineerAssignmentWrapper toEngineerAssignmentWrapper(BidEngineerAssignment__c ea) {
        BidEngineerAssignmentWrapper w = new BidEngineerAssignmentWrapper();
        w.id = ea.Id;
        w.engineerName = ea.EngineerName__c;
        w.engineerFurigana = ea.EngineerFurigana__c;
        w.hasQualification = ea.HasQualification__c;
        w.qualificationDate = ea.QualificationDate__c;
        w.certificateNumber = ea.CertificateNumber__c;
        w.sortOrder = ea.SortOrder__c != null ? ea.SortOrder__c.intValue() : null;
        return w;
    }

    private static BidEngineerExperienceWrapper toExperienceWrapper(BidEngineerExperience__c exp) {
        BidEngineerExperienceWrapper w = new BidEngineerExperienceWrapper();
        w.id = exp.Id;
        w.constructionName = exp.ConstructionName__c;
        w.jobRole = exp.JobRole__c;
        w.ordererType = exp.OrdererType__c;
        w.sortOrder = exp.SortOrder__c != null ? exp.SortOrder__c.intValue() : null;
        return w;
    }
}
