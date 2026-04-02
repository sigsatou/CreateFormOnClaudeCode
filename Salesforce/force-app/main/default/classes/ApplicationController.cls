/**
 * 申請書のCRUD操作を提供するコントローラー
 */
public with sharing class ApplicationController {

    @AuraEnabled(cacheable=true)
    public static List<ApplicationWrapper> getApplications(String statusFilter) {
        try {
            List<Application__c> apps;
            if (String.isBlank(statusFilter)) {
                apps = [
                    SELECT Id, Name, ApplicantName__c, ApplicationDate__c,
                           Status__c, TransportBureau__c
                    FROM Application__c
                    ORDER BY ApplicationDate__c DESC
                    LIMIT 200
                ];
            } else {
                apps = [
                    SELECT Id, Name, ApplicantName__c, ApplicationDate__c,
                           Status__c, TransportBureau__c
                    FROM Application__c
                    WHERE Status__c = :statusFilter
                    ORDER BY ApplicationDate__c DESC
                    LIMIT 200
                ];
            }
            return toApplicationWrappers(apps);
        } catch (Exception e) {
            throw new AuraHandledException('データの取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled(cacheable=true)
    public static ApplicationDetailWrapper getApplicationDetail(Id applicationId) {
        try {
            Application__c app = [
                SELECT Id, Name, ApplicationDate__c, TransportBureau__c, Status__c,
                       ApplicantPostalCode__c, ApplicantAddress__c, ApplicantName__c,
                       ApplicantFurigana__c, RepresentativeName__c, RepresentativeFurigana__c,
                       ContactName__c, ContactFurigana__c, ContactDepartment__c,
                       ContactPhone__c, ContactFax__c, ContactEmail__c,
                       MainOfficeName__c, MainOfficeAddress__c, MainOfficePhone__c,
                       MainOfficeOwnership__c, MainOfficeSameAsApplicant__c,
                       PersonalLiabilityType__c, PersonalLiabilityAmount__c,
                       PropertyLiabilityType__c, PropertyLiabilityAmount__c,
                       TransportTermsType__c,
                       (SELECT Id, RouteNumber__c, Origin__c, Destination__c,
                               Distance__c, RoadManager__c, SortOrder__c
                        FROM Routes__r ORDER BY SortOrder__c ASC NULLS LAST),
                       (SELECT Id, Name, Address__c, Phone__c, Fax__c,
                               Ownership__c, SameAsMainOffice__c, SortOrder__c
                        FROM Offices__r ORDER BY SortOrder__c ASC NULLS LAST),
                       (SELECT Id, Name, RegistrationNumber__c, ChassisNumber__c,
                               CarModel__c, ModelYear__c, PassengerCapacity__c,
                               Length__c, Width__c, Height__c, Weight__c,
                               OwnershipType__c, SortOrder__c
                        FROM Vehicles__r ORDER BY SortOrder__c ASC NULLS LAST)
                FROM Application__c
                WHERE Id = :applicationId
                LIMIT 1
            ];

            // 営業所IDを収集して車庫を一括取得（SOQLサブクエリのネストは1階層までのため）
            Set<Id> officeIds = new Set<Id>();
            for (Office__c o : app.Offices__r) {
                officeIds.add(o.Id);
            }

            Map<Id, List<GarageWrapper>> garagesByOfficeId = new Map<Id, List<GarageWrapper>>();
            if (!officeIds.isEmpty()) {
                List<Garage__c> allGarages = [
                    SELECT Id, Name, Office__c, Address__c, SameAsOffice__c, Capacity__c,
                           DistanceFromOffice__c, AdjacentToOffice__c, Ownership__c,
                           CoverType__c, SortOrder__c
                    FROM Garage__c
                    WHERE Office__c IN :officeIds
                    ORDER BY Office__c, SortOrder__c ASC NULLS LAST
                ];
                for (Garage__c g : allGarages) {
                    if (!garagesByOfficeId.containsKey(g.Office__c)) {
                        garagesByOfficeId.put(g.Office__c, new List<GarageWrapper>());
                    }
                    garagesByOfficeId.get(g.Office__c).add(toGarageWrapper(g));
                }
            }

            // Wrapper変換
            ApplicationDetailWrapper detail = new ApplicationDetailWrapper();
            detail.header = toApplicationWrapper(app);
            detail.applicantPostalCode = app.ApplicantPostalCode__c;
            detail.applicantAddress = app.ApplicantAddress__c;
            detail.applicantFurigana = app.ApplicantFurigana__c;
            detail.representativeName = app.RepresentativeName__c;
            detail.representativeFurigana = app.RepresentativeFurigana__c;
            detail.contactName = app.ContactName__c;
            detail.contactFurigana = app.ContactFurigana__c;
            detail.contactDepartment = app.ContactDepartment__c;
            detail.contactPhone = app.ContactPhone__c;
            detail.contactFax = app.ContactFax__c;
            detail.contactEmail = app.ContactEmail__c;
            detail.mainOfficeName = app.MainOfficeName__c;
            detail.mainOfficeAddress = app.MainOfficeAddress__c;
            detail.mainOfficePhone = app.MainOfficePhone__c;
            detail.mainOfficeOwnership = app.MainOfficeOwnership__c;
            detail.mainOfficeSameAsApplicant = app.MainOfficeSameAsApplicant__c;
            detail.personalLiabilityType = app.PersonalLiabilityType__c;
            detail.personalLiabilityAmount = app.PersonalLiabilityAmount__c;
            detail.propertyLiabilityType = app.PropertyLiabilityType__c;
            detail.propertyLiabilityAmount = app.PropertyLiabilityAmount__c;
            detail.transportTermsType = app.TransportTermsType__c;

            detail.routes = new List<RouteWrapper>();
            for (Route__c r : app.Routes__r) {
                detail.routes.add(toRouteWrapper(r));
            }

            detail.offices = new List<OfficeWrapper>();
            for (Office__c o : app.Offices__r) {
                OfficeWrapper ow = toOfficeWrapper(o);
                ow.garages = garagesByOfficeId.containsKey(o.Id)
                    ? garagesByOfficeId.get(o.Id)
                    : new List<GarageWrapper>();
                detail.offices.add(ow);
            }

            detail.vehicles = new List<VehicleWrapper>();
            for (Vehicle__c v : app.Vehicles__r) {
                detail.vehicles.add(toVehicleWrapper(v));
            }

            return detail;
        } catch (Exception e) {
            throw new AuraHandledException('データの取得に失敗しました: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static Id saveApplication(String requestJson) {
        try {
            ApplicationSaveRequest request = (ApplicationSaveRequest) JSON.deserialize(
                requestJson, ApplicationSaveRequest.class
            );

            // 親レコードの保存
            Application__c app = new Application__c();
            if (request.applicationId != null) {
                app.Id = request.applicationId;
            } else {
                app.Status__c = '作成中';
            }
            app.ApplicationDate__c = request.applicationDate;
            app.TransportBureau__c = request.transportBureau;
            app.ApplicantPostalCode__c = request.applicantPostalCode;
            app.ApplicantAddress__c = request.applicantAddress;
            app.ApplicantName__c = request.applicantName;
            app.ApplicantFurigana__c = request.applicantFurigana;
            app.RepresentativeName__c = request.representativeName;
            app.RepresentativeFurigana__c = request.representativeFurigana;
            app.ContactName__c = request.contactName;
            app.ContactFurigana__c = request.contactFurigana;
            app.ContactDepartment__c = request.contactDepartment;
            app.ContactPhone__c = request.contactPhone;
            app.ContactFax__c = request.contactFax;
            app.ContactEmail__c = request.contactEmail;
            app.MainOfficeName__c = request.mainOfficeName;
            app.MainOfficeAddress__c = request.mainOfficeAddress;
            app.MainOfficePhone__c = request.mainOfficePhone;
            app.MainOfficeOwnership__c = request.mainOfficeOwnership;
            app.MainOfficeSameAsApplicant__c = request.mainOfficeSameAsApplicant == true;
            app.PersonalLiabilityType__c = request.personalLiabilityType;
            app.PersonalLiabilityAmount__c = request.personalLiabilityAmount;
            app.PropertyLiabilityType__c = request.propertyLiabilityType;
            app.PropertyLiabilityAmount__c = request.propertyLiabilityAmount;
            app.TransportTermsType__c = request.transportTermsType;
            upsert app;

            // 削除処理
            if (request.deletedRouteIds != null && !request.deletedRouteIds.isEmpty()) {
                delete [SELECT Id FROM Route__c WHERE Id IN :request.deletedRouteIds];
            }
            if (request.deletedGarageIds != null && !request.deletedGarageIds.isEmpty()) {
                delete [SELECT Id FROM Garage__c WHERE Id IN :request.deletedGarageIds];
            }
            if (request.deletedOfficeIds != null && !request.deletedOfficeIds.isEmpty()) {
                delete [SELECT Id FROM Office__c WHERE Id IN :request.deletedOfficeIds];
            }
            if (request.deletedVehicleIds != null && !request.deletedVehicleIds.isEmpty()) {
                delete [SELECT Id FROM Vehicle__c WHERE Id IN :request.deletedVehicleIds];
            }

            // 路線の保存
            if (request.routes != null) {
                List<Route__c> routesToUpsert = new List<Route__c>();
                for (ApplicationSaveRequest.RouteRequest rr : request.routes) {
                    Route__c r = new Route__c();
                    if (rr.id != null) {
                        r.Id = rr.id;
                    } else {
                        r.Application__c = app.Id;
                    }
                    r.Name = '路線' + rr.routeNumber;
                    r.RouteNumber__c = rr.routeNumber;
                    r.Origin__c = rr.origin;
                    r.Destination__c = rr.destination;
                    r.Distance__c = rr.distance;
                    r.RoadManager__c = rr.roadManager;
                    r.SortOrder__c = rr.sortOrder;
                    routesToUpsert.add(r);
                }
                if (!routesToUpsert.isEmpty()) {
                    upsert routesToUpsert;
                }
            }

            // 営業所の保存
            if (request.offices != null) {
                List<Office__c> officesToUpsert = new List<Office__c>();
                for (ApplicationSaveRequest.OfficeRequest or2 : request.offices) {
                    Office__c o = new Office__c();
                    if (or2.id != null) {
                        o.Id = or2.id;
                    } else {
                        o.Application__c = app.Id;
                    }
                    o.Name = or2.name;
                    o.Address__c = or2.address;
                    o.Phone__c = or2.phone;
                    o.Fax__c = or2.fax;
                    o.Ownership__c = or2.ownership;
                    o.SameAsMainOffice__c = or2.sameAsMainOffice == true;
                    o.SortOrder__c = or2.sortOrder;
                    officesToUpsert.add(o);
                }
                if (!officesToUpsert.isEmpty()) {
                    upsert officesToUpsert;
                }

                // 車庫の保存（営業所upsert後にIDが確定）
                List<Garage__c> garagesToUpsert = new List<Garage__c>();
                for (Integer i = 0; i < request.offices.size(); i++) {
                    ApplicationSaveRequest.OfficeRequest officeReq = request.offices[i];
                    Id officeId = officesToUpsert[i].Id;
                    if (officeReq.garages != null) {
                        for (ApplicationSaveRequest.GarageRequest gr : officeReq.garages) {
                            Garage__c g = new Garage__c();
                            if (gr.id != null) {
                                g.Id = gr.id;
                            } else {
                                g.Office__c = officeId;
                            }
                            g.Name = gr.name;
                            g.Address__c = gr.address;
                            g.SameAsOffice__c = gr.sameAsOffice == true;
                            g.Capacity__c = gr.capacity;
                            g.DistanceFromOffice__c = gr.distanceFromOffice;
                            g.AdjacentToOffice__c = gr.adjacentToOffice == true;
                            g.Ownership__c = gr.ownership;
                            g.CoverType__c = gr.coverType;
                            g.SortOrder__c = gr.sortOrder;
                            garagesToUpsert.add(g);
                        }
                    }
                }
                if (!garagesToUpsert.isEmpty()) {
                    upsert garagesToUpsert;
                }
            }

            // 車両の保存
            if (request.vehicles != null) {
                List<Vehicle__c> vehiclesToUpsert = new List<Vehicle__c>();
                for (ApplicationSaveRequest.VehicleRequest vr : request.vehicles) {
                    Vehicle__c v = new Vehicle__c();
                    if (vr.id != null) {
                        v.Id = vr.id;
                    } else {
                        v.Application__c = app.Id;
                    }
                    v.Name = String.isNotBlank(vr.registrationNumber)
                        ? vr.registrationNumber : vr.chassisNumber;
                    v.RegistrationNumber__c = vr.registrationNumber;
                    v.ChassisNumber__c = vr.chassisNumber;
                    v.CarModel__c = vr.carModel;
                    v.ModelYear__c = vr.modelYear;
                    v.PassengerCapacity__c = vr.passengerCapacity;
                    v.Length__c = vr.length;
                    v.Width__c = vr.width;
                    v.Height__c = vr.height;
                    v.Weight__c = vr.weight;
                    v.OwnershipType__c = vr.ownershipType;
                    v.SortOrder__c = vr.sortOrder;
                    vehiclesToUpsert.add(v);
                }
                if (!vehiclesToUpsert.isEmpty()) {
                    upsert vehiclesToUpsert;
                }
            }

            return app.Id;
        } catch (AuraHandledException e) {
            throw e;
        } catch (DmlException e) {
            AuraHandledException ahe = new AuraHandledException('保存に失敗しました: ' + e.getMessage());
            ahe.setMessage('保存に失敗しました: ' + e.getMessage());
            throw ahe;
        } catch (JSONException e) {
            AuraHandledException ahe = new AuraHandledException('リクエストデータが不正です');
            ahe.setMessage('リクエストデータが不正です');
            throw ahe;
        } catch (Exception e) {
            AuraHandledException ahe = new AuraHandledException('予期しないエラーが発生しました: ' + e.getMessage());
            ahe.setMessage('予期しないエラーが発生しました: ' + e.getMessage());
            throw ahe;
        }
    }

    @AuraEnabled
    public static void deleteApplication(Id applicationId) {
        try {
            // 孫レコード（車庫）を先に削除
            List<Office__c> offices = [SELECT Id FROM Office__c WHERE Application__c = :applicationId];
            if (!offices.isEmpty()) {
                Set<Id> officeIds = new Set<Id>();
                for (Office__c o : offices) {
                    officeIds.add(o.Id);
                }
                List<Garage__c> garages = [SELECT Id FROM Garage__c WHERE Office__c IN :officeIds];
                if (!garages.isEmpty()) {
                    delete garages;
                }
            }
            // 子レコードを削除
            List<Route__c> routes = [SELECT Id FROM Route__c WHERE Application__c = :applicationId];
            if (!routes.isEmpty()) {
                delete routes;
            }
            List<Vehicle__c> vehicles = [SELECT Id FROM Vehicle__c WHERE Application__c = :applicationId];
            if (!vehicles.isEmpty()) {
                delete vehicles;
            }
            if (!offices.isEmpty()) {
                delete offices;
            }
            // 親レコードを削除
            delete [SELECT Id FROM Application__c WHERE Id = :applicationId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('削除に失敗しました: ' + e.getMessage());
        }
    }

    // ヘルパーメソッド
    private static List<ApplicationWrapper> toApplicationWrappers(List<Application__c> apps) {
        List<ApplicationWrapper> wrappers = new List<ApplicationWrapper>();
        for (Application__c app : apps) {
            wrappers.add(toApplicationWrapper(app));
        }
        return wrappers;
    }

    private static ApplicationWrapper toApplicationWrapper(Application__c app) {
        ApplicationWrapper w = new ApplicationWrapper();
        w.id = app.Id;
        w.name = app.Name;
        w.applicantName = app.ApplicantName__c;
        w.applicationDate = app.ApplicationDate__c;
        w.status = app.Status__c;
        w.transportBureau = app.TransportBureau__c;
        return w;
    }

    private static RouteWrapper toRouteWrapper(Route__c r) {
        RouteWrapper w = new RouteWrapper();
        w.id = r.Id;
        w.routeNumber = r.RouteNumber__c != null ? r.RouteNumber__c.intValue() : null;
        w.origin = r.Origin__c;
        w.destination = r.Destination__c;
        w.distance = r.Distance__c;
        w.roadManager = r.RoadManager__c;
        w.sortOrder = r.SortOrder__c != null ? r.SortOrder__c.intValue() : null;
        return w;
    }

    private static OfficeWrapper toOfficeWrapper(Office__c o) {
        OfficeWrapper w = new OfficeWrapper();
        w.id = o.Id;
        w.name = o.Name;
        w.address = o.Address__c;
        w.phone = o.Phone__c;
        w.fax = o.Fax__c;
        w.ownership = o.Ownership__c;
        w.sameAsMainOffice = o.SameAsMainOffice__c;
        w.sortOrder = o.SortOrder__c != null ? o.SortOrder__c.intValue() : null;
        return w;
    }

    private static GarageWrapper toGarageWrapper(Garage__c g) {
        GarageWrapper w = new GarageWrapper();
        w.id = g.Id;
        w.name = g.Name;
        w.address = g.Address__c;
        w.sameAsOffice = g.SameAsOffice__c;
        w.capacity = g.Capacity__c;
        w.distanceFromOffice = g.DistanceFromOffice__c;
        w.adjacentToOffice = g.AdjacentToOffice__c;
        w.ownership = g.Ownership__c;
        w.coverType = g.CoverType__c;
        w.sortOrder = g.SortOrder__c != null ? g.SortOrder__c.intValue() : null;
        return w;
    }

    private static VehicleWrapper toVehicleWrapper(Vehicle__c v) {
        VehicleWrapper w = new VehicleWrapper();
        w.id = v.Id;
        w.name = v.Name;
        w.registrationNumber = v.RegistrationNumber__c;
        w.chassisNumber = v.ChassisNumber__c;
        w.carModel = v.CarModel__c;
        w.modelYear = v.ModelYear__c;
        w.passengerCapacity = v.PassengerCapacity__c != null ? v.PassengerCapacity__c.intValue() : null;
        w.length = v.Length__c;
        w.width = v.Width__c;
        w.height = v.Height__c;
        w.weight = v.Weight__c;
        w.ownershipType = v.OwnershipType__c;
        w.sortOrder = v.SortOrder__c != null ? v.SortOrder__c.intValue() : null;
        return w;
    }
}
